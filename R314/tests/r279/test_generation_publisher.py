#!/usr/bin/env python3
"""R279 CFG/PHI generation switching, failure points, source pin preservation.
Host-side test harness. Does not make power-loss durability claims.
"""
from pathlib import Path
import subprocess, hashlib, os, tempfile, shutil, fcntl
ROOT=Path(__file__).resolve().parents[2]
BUILDER=ROOT/'tools/development/rebuild_r279.sh'
PAIRED='''struct P{x:i32,y:i32}
fn f(n:i32)->P{ret P{x:n+1,y:n+2};}
fn main()->i32{let p:=f(7);ret p.x+p.y;}
'''
COUNT=0

def check(cond, msg):
    global COUNT
    assert cond,msg
    COUNT+=1

def run(*args,env=None,cwd=ROOT,timeout=60):
    return subprocess.run([str(x) for x in args],env=env,cwd=cwd,capture_output=True,timeout=timeout)

def files_digest(root=ROOT):
    # Before migration, root files are immutable images. After migration,
    # these are stable launcher links: bytes change legitimately when the
    # atomic generation pointer switches, but the links must not be replaced.
    result=[]
    for path in ('kru','kru-wide180','compiler/machine/wide180.sha256'):
        p=root/path
        result.append('link:'+str(p.readlink()) if p.is_symlink()
                      else hashlib.sha256(p.read_bytes()).hexdigest())
    return tuple(result)

def target(root=ROOT):
    return (root/'.kru-current').readlink()

def pair(root,cli):
    with tempfile.TemporaryDirectory(prefix='kru-r279-pair-') as td:
        td=Path(td)
        src=td/'pair.kru';out=td/'pair.elf';src.write_text(PAIRED)
        p=run(cli,'ssa-pair-native',src,out,cwd=root)
        check(p.returncode==0,('compile',p.returncode,p.stderr[-250:]))
        check(out.is_file(),'no ELF')
        p=run(out,cwd=root)
        check(p.returncode==17,('run',p.returncode,p.stderr[-250:]))

def main():
    pre=files_digest();orig=target()
    old=ROOT/orig/'kru'
    pair(ROOT,old)
    check((ROOT/orig/'kru-phi-copies').is_file(), 'original generation missing PHI scheduler')
    env=dict(os.environ, KRU_R279_FAIL_BEFORE_POINTER='1')
    p=run('sh',BUILDER,env=env)
    check(p.returncode==77,('before-pointer status',p.returncode,p.stderr[-300:]))
    check(target()==orig,'pointer changed after failed candidate staging')
    check(files_digest()==pre,'installed root image or pin changed')
    with (ROOT/'.kru-build.lock').open('a+b') as lock:
        fcntl.flock(lock.fileno(),fcntl.LOCK_EX|fcntl.LOCK_NB)
        p=run('sh',BUILDER)
        check(p.returncode==75,('writer contention',p.returncode,p.stderr[-300:]))
    p=run('sh',BUILDER,'--functions','512')
    check(p.returncode==0,('profile switch',p.returncode,p.stderr[-300:]))
    updated=target()
    check(updated!=orig,('identical generation despite profile change',updated))
    pair(ROOT,ROOT/'.kru-current/kru')
    fixture=(ROOT/'tests/r279/fixtures/swap.in').read_bytes()
    expected=(ROOT/'tests/r279/fixtures/swap.out').read_bytes()
    p=subprocess.run([str(ROOT/'.kru-current/kru-phi-copies')],input=fixture,capture_output=True,timeout=10)
    check(p.returncode==0 and p.stdout==expected, 'versioned PHI scheduler mismatch')
    pair(ROOT,old)  # retained old CLI can select old pinned backend
    check(files_digest()==pre,'atomic publication modified root images or pin')
    env=dict(os.environ,KRU_R279_FAIL_AFTER_POINTER='1')
    p=run('sh',BUILDER,'--functions','4096',env=env)
    check(p.returncode==78,('post-pointer status',p.returncode,p.stderr[-250:]))
    check(target()==orig,'post-pointer generation was not fully switched')
    pair(ROOT,ROOT/'.kru-current/kru')
    check(files_digest()==pre,'post-pointer exit modified root images or pin')
    # Verify a migrated-generation clone without mutating the source tree.
    # A clean R279 archive already has stable root symlinks: this does not
    # retest the one-time pre-R274 migration from regular files.
    with tempfile.TemporaryDirectory(prefix='kru-r279-migrate-') as td:
        copy=Path(td)/'kit'
        shutil.copytree(ROOT,copy,symlinks=True,ignore=shutil.ignore_patterns('.r279-rebuild.*','.kru-next.*','__pycache__'))
        p=run('sh',copy/'tools/development/rebuild_r279.sh','--migrate-root',cwd=copy)
        check(p.returncode==0,('migration',p.returncode,p.stderr[-350:]))
        check((copy/'kru').is_symlink() and (copy/'kru-wide180').is_symlink(),'root migration did not create both stable links')
        pair(copy,copy/'kru')
        before_links=((copy/'kru').readlink(),(copy/'kru-wide180').readlink())
        p=run('sh',copy/'tools/development/rebuild_r273.sh',cwd=copy)
        check(p.returncode==75,('unsafe legacy publisher not rejected',p.returncode))
        p=run('sh',copy/'tools/development/rebuild_r272.sh',cwd=copy)
        check(p.returncode==75,('unsafe old publisher not rejected',p.returncode))
        p=run('sh',copy/'tools/development/rebuild_r279.sh','--functions','512',cwd=copy)
        check(p.returncode==0,('rebuild migrated tree',p.returncode,p.stderr[-250:]))
        check((copy/'kru').readlink()==before_links[0] and (copy/'kru-wide180').readlink()==before_links[1],'stable root links were rewritten')
        pair(copy,copy/'kru')
    print('R279 generation publication:',COUNT,'checks passed; root stayed unchanged until explicit offline clone migration')
if __name__=='__main__':main()
