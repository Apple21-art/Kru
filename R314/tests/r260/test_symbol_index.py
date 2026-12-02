#!/usr/bin/env python3
"""R260: real assembly-native large-module symbol-index and limit regression.

No scripts in Kru's production compiler: Python only orchestrates executable
and malicious-source tests. Tests do not assume hash uniqueness.
"""
from pathlib import Path
import hashlib
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
NATIVE = ROOT/'kru-wide180'
PUBLIC = ROOT/'kru'
TESTS=0

def check(ok, what):
    global TESTS
    if not ok:
        raise AssertionError(what)
    TESTS += 1

def cmd(*args, timeout=35):
    return subprocess.run([str(v) for v in args], cwd=ROOT,
                          capture_output=True, input=b'', timeout=timeout)

def source(n, *, late=False, target=None):
    if target is None: target = f'unit{n-1}'
    main = f'fn main()->i32 {{ret {target}();}}\n'
    helpers = ''.join(f'fn unit{i}()->i32 {{ret {i%100};}}\n' for i in range(n))
    return helpers + main if late else main + helpers

def build_and_run(d, name, src, expected, *, baseline=False, public=False):
    filename = d/f'{name}.kru'
    filename.write_text(src)
    dest=d/f'{name}.elf'
    dest.unlink(missing_ok=True)
    if public:
        command=[PUBLIC,'ssa-wide-native',filename,dest]
    else:
        command=[NATIVE,filename,dest,'--wide-native']
    if baseline: command.append('--baseline')
    result=cmd(*command)
    check(result.returncode==0 and dest.exists(),
          ('compile',name,result.returncode,result.stderr[-250:]))
    run=cmd(dest)
    check(run.returncode==expected%256 and run.stdout==b'' and run.stderr==b'',
          ('execute',name,run.returncode,run.stdout[-100:],run.stderr[-100:]))
    return hashlib.sha256(dest.read_bytes()).hexdigest()

def reject(d,name,src,*,public=False):
    filename=d/f'{name}.kru'
    filename.write_text(src)
    dest=d/f'{name}.elf'
    dest.unlink(missing_ok=True)
    command=[PUBLIC,'ssa-wide-native',filename,dest] if public else [NATIVE,filename,dest,'--wide-native']
    res=cmd(*command)
    check(res.returncode!=0 and not dest.exists(),
          ('bad source accepted or executable published',name,res.returncode,res.stderr[-200:]))

def fnv(name, mask):
    h=2166136261
    for b in name.encode('ascii'):
        h=((h^b)*16777619)&0xffffffff
    return h&mask

def collisions(count, mask):
    found=[];wanted=None
    for k in range(800000):
        name=f'cluster_{k:06d}'
        key=fnv(name,mask)
        if wanted is None: wanted=key
        if key==wanted:
            found.append(name)
            if len(found)==count: break
    check(len(found)==count,'Unable to synthesize independent FNV bucket collisions')
    return found

def main():
    global TESTS
    check(NATIVE.is_file() and PUBLIC.is_file(),'Release compiler binaries missing')
    with tempfile.TemporaryDirectory(prefix='kru-r260-index-') as td:
        d=Path(td)
        # Keep the <=63-function no-allocation path exercised. At and after
        # 64 entries verify both early-main and late-main construction.
        for n in (1,8,32,62,63,64,65,66,127,255,500,1000,2000,4095):
            for late in (False, True):
                s=source(n,late=late)
                got=build_and_run(d,f'limit{n}-{late}',s,(n-1)%100)
                # The same source must produce exactly identical ELF bytes;
                # separate output paths must not affect code or layout.
                if n in (1,63,64,65,500,2000,4095):
                    again=build_and_run(d,f'repeat{n}-{late}',s,(n-1)%100)
                    check(got==again,('nondeterministic native ELF',n,late))
                if n in (63,64,65,500,2000,4095):
                    build_and_run(d,f'baseline{n}-{late}',s,(n-1)%100,baseline=True)
        # Separate public CLI, including strict SSA frontend and no fallback.
        for n in (2,64,500,2000):
            build_and_run(d,f'public{n}',source(n,late=True),(n-1)%100,public=True)

        # Hash collisions must compare full names, not just 32-bit hash/bucket.
        names=collisions(20,8191)  # release --functions 4096 -> 8192 slots
        s=''.join(f'fn {name}()->i32 {{ret {i+10};}}\n' for i,name in enumerate(names))
        s+=''.join(f'fn filler{i}()->i32 {{ret 0;}}\n' for i in range(96))
        for i in (0,1,2,4,7,11,15,19):
            build_and_run(d,f'collision{i}',s+f'fn main()->i32 {{ret {names[i]}();}}\n',i+10)
        # Probe chains must also detect exact duplicates and reject ambiguity.
        reject(d,'duplicate',s+f'fn {names[7]}()->i32 {{ret 89;}}\nfn main()->i32 {{ret 1;}}\n')
        reject(d,'duplicate-main',source(100,late=True)+'fn main()->i32 {ret 1;}\n')
        reject(d,'missing-main',''.join(f'fn f{i}()->i32 {{ret {i};}}\n' for i in range(80)))
        reject(d,'undefined-call',source(96,late=True,target='unregistered'))
        reject(d,'too-many-functions',source(4096,late=True))
        reject(d,'too-long-symbol',('fn '+'x'*128+'()->i32 {ret 1;}\nfn main()->i32 {ret 0;}\n'))
        reject(d,'nul-symbol','fn zero\x00fake()->i32 {ret 0;} fn main()->i32 {ret zero();}')
        reject(d,'source-malformed','fn main()->i32 {ret 12;')
        # Input lengths are explicit, including the 127-byte identifier edge.
        longname='v'+'k'*126
        build_and_run(d,'max-name',f'fn {longname}()->i32 {{ret 71;}}\nfn main()->i32 {{ret {longname}();}}\n',71)
        # R266 supports internal flat aggregate parameters, but by-value
        # aggregate returns still require a complete return ABI.
        nominal=('struct P{x:i32,y:i32}\n'
                 'fn make()->P{let p:=P{x:17,y:21};ret p;}\n'
                 'fn main()->i32{let p:=make();ret p.x+p.y;}')
        reject(d,'strict-aggregate-return-still-blocked',nominal,public=True)
    print(f'R260 NATIVE SYMBOL INDEX PASS: {TESTS} assertions; '
          'late main, collision chains, 4096-function bound, public CLI, baseline, malformed source')

if __name__=='__main__':
    main()
