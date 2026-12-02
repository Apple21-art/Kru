#!/usr/bin/env python3
"""R293 stop-ship: first-party native CLI composes vetted backend paths.

This is a host-side differential oracle, not a production runtime dependency.
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import os
import random
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT/'.kru-current/kru'
OLD = ROOT/'.kru-releases'  # older native generations are kept intact
rng=random.Random(293)
nassert=0

def check(flag, msg):
    global nassert
    nassert += 1
    if not flag: raise AssertionError(msg)

def run(args, stdin=b'', timeout=15):
    return subprocess.run([str(x) for x in args],input=stdin,capture_output=True,timeout=timeout)

def compile_case(d, name, code, modes, expected, stdin=b''):
    src=d/(name+'.kru');src.write_text(code)
    outputs={}
    for mode in modes:
        elf=d/(name+'-'+mode+'.elf')
        cp=run([CLI,mode,src,elf]);check(cp.returncode==0,(name,mode,'compile',cp.stderr[-500:]))
        check(elf.is_file() and elf.stat().st_size>0,(name,mode,'missing ELF'))
        got=run([elf], stdin)
        check((got.returncode,got.stdout)==(expected if isinstance(expected,tuple) else (expected,b'')),(name,mode,'execution',got.returncode,got.stdout,expected))
        outputs[mode]=elf.read_bytes()
        if mode=='unified-build' and 'wide-native' in modes:
            check(b'wide-native IR32 source route selected' in cp.stderr,(name,'IR32 provenance missing',cp.stderr))
        if mode=='unified-build' and 'wide-native' not in modes:
            check(b'IR32 source route selected' not in cp.stderr,(name,'unexpected IR32 fallback'))
    if 'wide-native' in outputs and 'unified-build' in outputs:
        check(outputs['wide-native']==outputs['unified-build'],(name,'selected different ELF'))
    return src

def main():
    t0=time.monotonic()
    with tempfile.TemporaryDirectory(prefix='kru-r293-native-') as tmp:
        d=Path(tmp)
        P='struct P{x:i32,y:i32}\n'
        # Canonical return/PHI, real loop calls, recursion, and 64-bit register width.
        sample=P+'fn f(n:i32)->P{ret P{x:n+1,y:n+2};}\nfn main()->i32{let p:=f(7);ret p.x+p.y;}\n'
        compile_case(d,'basic_pair',sample,['unified-build','wide-native'],17)
        for i in range(60):
            n=rng.randrange(0,14); add=rng.randrange(1,20); off=rng.randrange(0,10)
            # loop-carried values, independent multi-result call, nominal struct.
            source=P+f'fn g(x:i32)->P{{ret P{{x:x+{add},y:x+{off}}};}}\n'+\
                   f'fn f(n:i32)->P{{var acc:i32=1;for i in 0..n{{let q:=g(i);acc=acc+q.x+q.y;}}ret P{{x:acc,y:4}};}}\n'+\
                   f'fn main()->i32{{let q:=f({n});ret q.x+q.y;}}\n'
            expected=(5+n*(add+off)+n*(n-1))%256
            compile_case(d,f'pair_loop_{i}',source,['unified-build','wide-native'],(expected,b''))
        recursive=P+'fn f(n:i32)->P{if n==0{ret P{x:11,y:13};}ret f(n-1);}\n'+\
                  'fn main()->i32{let p:=f(5);ret p.x+p.y;}\n'
        compile_case(d,'recursive',recursive,['unified-build','wide-native'],(24,b''))
        fp='struct P{x:f64,y:i32}\nfn f()->P{ret P{x:float64(12),y:9};}\n'+\
           'fn main()->i32{let p:=f();if(p.x>float64(11)){ret p.y;}ret 0;}\n'
        compile_case(d,'fp_primary',fp,['unified-build','wide-native'],(9,b''))
        hi='struct P{x:u64,y:i32}\nfn f()->P{ret P{x:18446744073709551615,y:33};}\n'+\
           'fn main()->i32{let p:=f();if(p.x>0){ret p.y;}ret 0;}\n'
        compile_case(d,'u64_primary',hi,['unified-build','wide-native'],(33,b''))
        owner='fn make(n:i32)->own buffer{own b:buffer=buf(n);b[0]=73;ret moveown(b);}\n'+\
              'fn main()->i32{own v:buffer=make(1024);ret v[0];}\n'
        compile_case(d,'owned_transfer',owner,['build','unified-build'],(73,b''))
        sqrt=(ROOT/'tests/r218/sqrt_exact.kru').read_text()
        compile_case(d,'floating_intrinsics',sqrt,['build','unified-build'],(87,b''))
        sysc='fn main()->i32{let n:i64=linux_syscall(39);if n>0{ret 9;}ret 0;}\n'
        compile_case(d,'linux_abi',sysc,['build','unified-build'],(9,b''))
        # Entrypoint compatibility: standard `build` still rejects pair source.
        src=d/'basic_pair.kru';out=d/'not_default.elf';r=run([CLI,'build',src,out]);
        check(r.returncode!=0 and not out.exists(),'changed standard build unexpectedly')
        r=run([CLI,'unified-check',src]);check(r.returncode==0,('unified-check pair',r.stderr))
        # Misparsed and invalid source must never publish a candidate.
        for i,bad in enumerate((
           'fn main()->i32{ret missing_identifier;}\n',
           P+'fn main()->i32{let p:=P{x:1,y:2};ret p.z;}\n',
           P+'fn f()->P{ret P{x:1,y:2};}\nfn main()->i32{let p:=f();ret p.z;}\n',
           'fn main()->i32{own b:buffer=buf(4);own c:buffer=moveown(b);own d:buffer=moveown(b);ret 0;}\n',
        )):
            bad_src=d/f'invalid_{i}.kru';bad_src.write_text(bad)
            elf=d/f'invalid_{i}.elf';cp=run([CLI,'unified-build',bad_src,elf]);
            check(cp.returncode!=0 and not elf.exists(),('invalid published',i,cp.returncode))
        # The public CLI must never clobber pre-existing files or symlinks.
        protected=d/'protected.elf';protected.write_bytes(b'KEEP THIS EXACT DATA')
        digest=hashlib.sha256(protected.read_bytes()).digest()
        for mode in ('build','unified-build'):
            res=run([CLI,mode,d/'owned_transfer.kru',protected]);
            check(res.returncode!=0 and hashlib.sha256(protected.read_bytes()).digest()==digest,
                  (mode,'overwrote existing file'))
        symlink=d/'protected_link.elf';symlink.symlink_to(protected)
        res=run([CLI,'unified-build',d/'basic_pair.kru',symlink]);
        check(res.returncode!=0 and symlink.is_symlink() and protected.read_bytes()==b'KEEP THIS EXACT DATA',
              'overwrote a destination symlink')
        # Simultaneous processes publishing the same artifact: exactly one
        # success, no success-after-success overwrite or stale private files.
        target=d/'race.elf'
        with ThreadPoolExecutor(max_workers=12) as pool:
            runs=list(pool.map(lambda _:run([CLI,'unified-build',d/'basic_pair.kru',target]),range(12)))
        check(sum(p.returncode==0 for p in runs)==1, ('racing publishers',[(p.returncode,p.stderr[-100:]) for p in runs]))
        check(target.is_file() and run([target]).returncode==17,'race publication corrupt')
        check(not any(d.glob('*.kru-wide-*')),'private fallback output leaked')
        print(f'R293 native full-route/ABI/transaction gate: {nassert} assertions passed; {time.monotonic()-t0:.2f}s')
if __name__=='__main__':main()
