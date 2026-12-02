#!/usr/bin/env python3
"""Independent I/O/fail-closed review for R163 pinned module fast path."""
from pathlib import Path
import hashlib,json,os,shutil,struct,subprocess,tempfile
R=Path(__file__).resolve().parents[4];BASE=R.parent/'Kru-R162-Baseline';OUT=Path(__file__).resolve().parent;BUILD=R/'build/r163-review-compiler';BUILD.mkdir(exist_ok=True,parents=True)
HELPER=R/'compiler/prebuilt/kru-modules163.elf';RUNNER='root=$1; source "$2"; kru_resolve_source "$3" "$4"'
def sh_resolve(root,main,out):
    p=subprocess.run(['bash','-c',RUNNER,'review',str(root),str(R/'tools/modules/resolve.sh'),str(main),str(out)],capture_output=True,timeout=10)
    return p.returncode,out.read_bytes() if out.exists() else None,p.stderr

def direct(file,kind='library',ns='pkg',**kw):
    return subprocess.run([str(HELPER),str(file),kind,ns],capture_output=True,timeout=10,**kw)
# Independently reproduce the exact sectionless loadable ELF.
subprocess.run(['as','--64','-o',str(BUILD/'review-copy.o'),str(R/'compiler/modules163/copy.S')],check=True)
exe=BUILD/'review-copy.elf'
subprocess.run(['ld','-s','--build-id=none','-z','noexecstack','-T',str(R/'compiler/modules163/layout.ld'),'-o',str(exe),str(BUILD/'review-copy.o')],check=True)
b=bytearray(exe.read_bytes());phoff=struct.unpack_from('<Q',b,32)[0];end=struct.unpack_from('<Q',b,phoff+32)[0];b=b[:end];b[40:48]=bytes(8);b[58:64]=bytes(6);exe.write_bytes(b);exe.chmod(0o755)
assert b==HELPER.read_bytes(),'native helper does not reproduce source'
io=[];security=[]
with tempfile.TemporaryDirectory(prefix='review-r163-io-') as temp:
    T=Path(temp);good=T/'good.kru';payload=b'//'+b'p'*1600+b'\nfn pkg::f(){ret 2;}\n';good.write_bytes(payload)
    for kind in ('library','standard','legacy'):
        p=direct(good,kind);assert p.returncode==0 and p.stdout==payload,(kind,p.returncode,p.stdout);io.append(kind+' exact bytes')
    p=direct(good,'root');assert p.returncode==2 and not p.stdout;io.append('root directly ineligible')
    for name,tail in [('late-self',b'// self::x\n'),('late-use',b'use bad;\n'),('late-dot',b'pkg.f()\n'),('late-forbidden',b'fn foreign::f(){ret 1;}\n'),('late-NUL',b'\0')]:
        bad=T/(name+'.kru');bad.write_bytes(payload*10+tail);p=direct(bad);assert p.returncode==2 and not p.stdout,(name,p.returncode,len(p.stdout));io.append(name+' no bytes before fallback')
    over=T/'over.kru';over.write_bytes(b'/'*16777217);p=direct(over);assert p.returncode==2 and not p.stdout;io.append('16MiB+1 no bytes before fallback')
    fifo=T/'fifo';os.mkfifo(fifo);link=T/'link';link.symlink_to(good)
    for name,file in [('missing',T/'absent'),('symlink',link),('FIFO',fifo),('directory',T)]:
        p=direct(file);assert p.returncode==3 and not p.stdout,(name,p.returncode);io.append(name+' fatal3')
    with open('/dev/full','wb') as f:
        p=subprocess.run([str(HELPER),str(good),'library','pkg'],stdout=f,stderr=subprocess.PIPE,timeout=10)
        assert p.returncode==3;io.append('/dev/full write fatal3')
    p=subprocess.Popen([str(HELPER),str(good),'library','pkg'],stdout=subprocess.PIPE,stderr=subprocess.PIPE);p.stdout.close();assert p.wait(timeout=10)==3;io.append('closed stdout pipe fatal3 (SIGPIPE handled)')
    clone=T/'root';target=clone/'compiler/prebuilt/kru-modules163.elf';target.parent.mkdir(parents=True);pins=clone/'compiler/modules163/pins.sh';pins.parent.mkdir(parents=True)
    project=T/'project';(project/'libs').mkdir(parents=True);leaf=project/'libs/pkg.kru';leaf.write_bytes(payload);main=project/'main.kru';main.write_bytes(b'use pkg;\nfn main(){ret pkg.f();}\n');out=project/'out'
    def restore():
        if target.exists() or target.is_symlink():target.unlink()
        if pins.exists() or pins.is_symlink():pins.unlink()
        shutil.copy2(HELPER,target);shutil.copy2(R/'compiler/modules163/pins.sh',pins)
    restore();healthy=sh_resolve(clone,main,out);assert healthy[0]==0
    for mode in ('absent','corrupt','symlink','not-executable','missing-pin','symlink-pin'):
        restore()
        if mode=='absent':target.unlink()
        elif mode=='corrupt':target.write_bytes(b'bad'+target.read_bytes()[3:])
        elif mode=='symlink':target.unlink();target.symlink_to(HELPER)
        elif mode=='not-executable':target.chmod(0o644)
        elif mode=='missing-pin':pins.unlink()
        elif mode=='symlink-pin':pins.unlink();pins.symlink_to(R/'compiler/modules163/pins.sh')
        got=sh_resolve(clone,main,out)
        if mode=='absent':assert got[:2]==healthy[:2],(mode,got)
        else:assert got[0]==3 and got[1] is None,(mode,got)
        security.append(mode)
    # Large root and tiny imported module must never select a corrupt helper.
    restore();target.write_bytes(b'bad');leaf.write_bytes(b'fn f(){ret 2;}\n');main.write_bytes(b'use pkg;\n'+b'//'+b'p'*2000+b'\nfn main(){ret pkg.f();}\n')
    got=sh_resolve(clone,main,out);assert got[0]==0;security.append('large root never selects helper; tiny import bypasses corrupt helper')
    # Selected helper that starts output then fails makes entire resolver fatal.
    leaf.write_bytes(payload);marker=T/'started'
    restore();target.write_text('#!/bin/bash\nprintf partial\nprintf started > '+str(marker)+'\nexit 3\n');target.chmod(0o755);pins.write_text('modules163_digest='+hashlib.sha256(target.read_bytes()).hexdigest()+'\n')
    got=sh_resolve(clone,main,out);assert marker.exists() and got[0]==3 and got[1] is None,got;security.append('selected helper partial write followed by fatal3 deletes entire output')
report={'helper_sha256':hashlib.sha256(HELPER.read_bytes()).hexdigest(),'helper_bytes':len(b),'source_reproduced':True,'direct_io_checks':io,'resolver_security_checks':security}
(OUT/'module-io-results.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,sort_keys=True))
