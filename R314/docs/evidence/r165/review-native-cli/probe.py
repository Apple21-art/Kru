#!/usr/bin/env python3
"""Independent R165 CLI observer adversaries. Developer test only."""
from pathlib import Path
import hashlib, importlib.util, json, os, shutil, struct, subprocess, tempfile

ROOT=Path(__file__).resolve().parents[4]
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location('exec_watch',ROOT/'tests/r165/exec_watch.py')
watch=importlib.util.module_from_spec(spec);spec.loader.exec_module(watch)
ROWS=[]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def observed(name,argv,root,env=None,expected=None):
    e=dict(os.environ,PATH='/nonexistent',TMPDIR=str(root));e.update(env or {})
    p,j=watch.run(argv,HERE/(name+'.exec.json'),roots=(ROOT,root),env=e,timeout=40)
    row={'name':name,'status':p.returncode,'stdout':p.stdout.decode(errors='replace'),'stderr':p.stderr.decode(errors='replace'),'observer_events':j.get('events'),'observer_denied':j.get('denied'),'all_exec_native':all(x['elf'] and x['allowed'] for x in j.get('execs',[]))}
    if expected is not None:row['expected_status']=expected;row['expected_status_matched']=p.returncode==expected
    ROWS.append(row)
    return p

def main():
    cli=ROOT/'kru'
    with tempfile.TemporaryDirectory(prefix='r165-cli-review-') as raw:
        d=Path(raw);out=d/'output';base=b'fn main()->i32{ret 0}\n'
        def source_case(name,content,expected=None,command='fast-build',extra=None):
            src=d/(name+'.kru');src.write_bytes(content);out.write_bytes(b'preserved\n')
            p=observed(name,[cli,command,src,out],d,extra,expected)
            ROWS[-1]['output_preserved']=out.read_bytes()==b'preserved\n'
            return p
        for name,data in [('nul-leading',b'\0'+base),('nul-trailing',base+b'\0hidden'),('nul-body',b'fn main()->i32{ret 0\0}\n'),('nul-comment',b'# hidden\0byte\n'+base)]:
            source_case(name,data,1)
        (d/'libs').mkdir();(d/'libs/pair.kru').write_bytes(b'fn v()->i32{ret 0}\n')
        tail=b'use pair as q;\nfn main()->i32{ret q::v()}\n'
        source_case('nul-import-root',tail+b'\0hidden',2)
        (d/'libs/pair.kru').write_bytes(b'fn v()->i32{ret 0}\n\0hidden')
        source_case('nul-import-module',tail,2)
        (d/'libs/pair.kru').write_bytes(b'fn v()->i32{ret 0}\n')
        for n in (8189,8190,8191,8192,16382):source_case('scanner-seam-'+str(n),b'\n'*n+tail,0)
        for n,w in enumerate((b'\v',b'\f',b'\r',b'\t',b' \v\f\r\t')):source_case('scanner-space-'+str(n),w+b'use'+w+b'pair as q;\nfn main()->i32{ret q::v()}\n',0)
        source_case('unfused-plain-nul',base+b'\0hidden',1,extra={'KRU_FUSED':'0'})
        source_case('source-over-limit',base+b'\n'*(16777217-len(base)),3)
        strange=d/'source space\n;$(never-run).kru';strange.write_bytes(base)
        strangeout=d/'output space\n;$(never-run)'
        observed('literal-paths',[cli,'build',strange,strangeout],d,expected=0)
        ROWS[-1]['output_is_elf']=strangeout.read_bytes().startswith(b'\x7fELF')
        for name,command,data in [('truncated-hir','hir-ssa',b'KRUHIR'),('truncated-ssa','ssa-machine',b'KRUSSA'),('truncated-machine','machine-build',b'KRUMACH'),('truncated-object','link',b'\x7fELF'+bytes(60))]:
            src=d/(name+'.ir');src.write_bytes(data);out.write_bytes(b'preserved\n')
            args=[cli,command,out,src] if command=='link' else [cli,command,src,out]
            observed(name,args,d);ROWS[-1]['output_preserved']=out.read_bytes()==b'preserved\n'
        # This ELF wrapper closes selected standard FDs before the CLI exec;
        # the observer sees both the wrapper and every production descendant.
        helper=d/'close-std';source=d/'close-std.c'
        source.write_text('#include <unistd.h>\n#include <stdlib.h>\nint main(int argc,char **argv){if(argc<4)return 2;int mask=atoi(argv[1]);for(int fd=0;fd<3;fd++)if(mask&(1<<fd))close(fd);execv(argv[2],argv+2);return 127;}\n')
        subprocess.run(['cc','-O2','-o',helper,source],check=True)
        src=d/'main.kru';src.write_bytes(base)
        for mask in (1,2,3,4,7):
            observed('closed-std-'+str(mask),[helper,str(mask),cli,'build',src,out],d,expected=0)
        observed('support-invalid-closed-stderr',[helper,'4',cli,'runtime','invalid'],d,expected=2)
        numeric=d/'numbers.i32';numeric.write_bytes(struct.pack('<4i',1,2,3,4))
        observed('numeric-base',[cli,'numeric','i32-sum',numeric,out],d,expected=0)
        ROWS[-1]['sum_correct']=out.read_bytes()==struct.pack('<i',10)
        # strlen must not overwrite getrandom's nonce before hex formatting.
        # A same-length stale basename must not deterministically block output.
        length=len(str(out).encode())+len('.kru-tmp-0000000000000000')
        suffix=''.join('0123456789abcdef'[(length>>(i*4))&15] for i in range(16))
        collision=Path(str(out)+'.kru-tmp-'+suffix);collision.write_bytes(b'unrelated preexisting file')
        observed('numeric-predicted-collision',[cli,'numeric','i32-sum',numeric,out],d,expected=0)
        ROWS[-1]['preexisting_file_preserved']=collision.read_bytes()==b'unrelated preexisting file'
        collision.unlink()
        # Clone exact shipped support bytes and self-proof data, so adversarial
        # metadata cannot mutate the reviewed installation.
        kit=d/'kit space\nname';kit.mkdir()
        manifest=json.loads((ROOT/'compiler/native_driver/support165.json').read_text())
        for row in manifest['files']:
            target=kit/row['path'];target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(ROOT/row['path'],target)
        shutil.copy2(cli,kit/'kru');nd=kit/'compiler/native_driver'
        for p in (ROOT/'compiler/native_driver').glob('driver75.part*.hex'):shutil.copy2(p,nd/p.name)
        shutil.copy2(ROOT/'compiler/native_driver/native165.pins',nd/'native165.pins')
        metadata=nd/'native165.pins';original=metadata.read_bytes()
        observed('bootstrap-literal-root',[kit/'kru','bootstrap'],d,expected=0)
        for name,data in [('metadata-nul-tail',original+b'\0not-data\n'),('metadata-truncated-hash',original[:-3]),('metadata-shell',original+b'$(touch SHOULD-NOT-EXIST)\n')]:
            metadata.write_bytes(data);observed(name,[kit/'kru','bootstrap'],d,expected=78)
        metadata.write_bytes(original)
        for mask in (1,2,3,7):observed('bootstrap-closed-std-'+str(mask),[helper,str(mask),kit/'kru','bootstrap'],d,expected=0 if mask==1 else 78)
        # Compile-time image-only profile must run from images without source
        # witnesses, and fail closed for a missing required image.
        image=ROOT/'compiler/prebuilt/kru-image-only141.elf'
        profile=d/'image only';profile.mkdir();shutil.copy2(image,profile/'kru')
        for row in manifest['files']:
            if row['mode']==0o755:
                target=profile/row['path'];target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(ROOT/row['path'],target)
        observed('image-only-present',[profile/'kru','fast-build',src,out],d,expected=0)
        (profile/'compiler/prebuilt/kru-fused74.elf').unlink()
        out.write_bytes(b'preserved\n')
        observed('image-only-missing',[profile/'kru','fast-build',src,out],d,expected=78);ROWS[-1]['output_preserved']=out.read_bytes()==b'preserved\n'
        leftovers=list(d.rglob('*.kru-tmp-*'))+list(d.rglob('.kru-native-*'))+list(d.glob('kru-run-*'))
    passed=all(r.get('expected_status_matched',True) and r['all_exec_native'] and r['observer_denied']==0 for r in ROWS) and not leftovers
    passed=passed and all(r.get('sum_correct',True) and r.get('output_is_elf',True) and r.get('preexisting_file_preserved',True) and (r.get('output_preserved',True) if r['status']!=0 else True) for r in ROWS)
    report={'status':'PASS' if passed else 'FAIL','driver_sha256':sha(cli),'driver_bytes':cli.stat().st_size,'rows':ROWS,'commands':len(ROWS),'exec_events':sum(r['observer_events'] for r in ROWS),'observer_denied':sum(r['observer_denied'] for r in ROWS),'all_exec_native':all(r['all_exec_native'] for r in ROWS),'leftovers':list(map(str,leftovers))}
    (HERE/'results.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report,indent=2))
if __name__=='__main__':main()
