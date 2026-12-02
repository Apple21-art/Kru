#!/usr/bin/env python3
"""R46 development differential checks, using immutable R45 as an independent native oracle.

GCC/Python are ONLY test dependencies. All compiler stages used by normal
`./kru build` are R0/R2-frozen freestanding x86-64 images.
"""
from pathlib import Path
import argparse, hashlib, random, subprocess, tempfile, time, json, struct, sys
R=Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser()
parser.add_argument('--baseline',required=True,help='Independent unmodified R45 machine37 ELF')
parser.add_argument('--cases',type=int,default=300)
args=parser.parse_args()
old=Path(args.baseline).resolve()
new=R/'build/bootstrap/kru-machine37.elf'
assert old.is_file() and new.is_file()
assert hashlib.sha256(old.read_bytes()).hexdigest()!=hashlib.sha256(new.read_bytes()).hexdigest(), 'baseline must differ'
source=R/'build/bootstrap/kru-source37.elf'
ssa=R/'build/bootstrap/kru-ssa37.elf'
assert source.exists() and ssa.exists()
rand=random.Random(460046)
fast_count=0
start=time.monotonic()

def pipe(exe, blob):
    p=subprocess.run([str(exe)],input=blob,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    if p.returncode:
        raise AssertionError(f'compiler {exe} failed rc={p.returncode}: {p.stderr[:120]!r}')
    return p.stdout

def compile_ir(txt):
    hir=pipe(source,txt.encode())
    mir=pipe(ssa,hir)
    return pipe(ssa,mir)

def full_i32_output(exe):
    # Test-only instrumentation of the fixed freestanding _start exit stub.
    # Replace the exit path AFTER the call to main with write(1,&eax,4).
    # This validates all 32 result bits; Linux process exit status alone
    # exposes only the low eight bits. No compiler/runtime code is modified.
    by=bytearray(exe.read_bytes())
    assert by[0x200:0x209] == bytes.fromhex('48 8b 3c 24 e8')+by[0x205:0x209]
    assert by[0x209:0x212] == bytes.fromhex('89 c7 b8 3c 00 00 00 0f 05')
    replacement=bytes.fromhex('48 83 ec 08 89 04 24 b8 01 00 00 00 bf 01 00 00 00 48 89 e6 ba 04 00 00 00 0f 05 b8 3c 00 00 00 31 ff 0f 05')
    assert len(replacement)<=0x255-0x209
    by[0x209:0x209+len(replacement)]=replacement
    exe.write_bytes(by)
    exe.chmod(0o700)
    proc=subprocess.run([str(exe)],capture_output=True,timeout=4)
    assert proc.returncode==0 and len(proc.stdout)==4,(proc.returncode,proc.stdout,proc.stderr)
    return struct.unpack('<I',proc.stdout)[0]

def periodic_expected(init,k,mul,b,n):
    x=init&0xffffffff
    for _ in range(n):
        x=((x+k) if (x&1) else (x*mul+b))&0xffffffff
    return x

def nested_expected(mul,add,tail,n):
    x=1
    for _ in range(n): x=((x*mul+add)+tail)&0xffffffff
    return x

def execute(exe):
    p=subprocess.run([str(exe)],stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=4)
    return (p.returncode,p.stdout,p.stderr)

with tempfile.TemporaryDirectory(prefix='kru-r46-') as d:
    d=Path(d)
    # Positive, negative, and malformed-parity constants all occur. Most
    # eligible tests vary the affine coefficients and the iteration count.
    for i in range(args.cases):
        init=rand.randrange(1,200) if i%4!=0 else rand.randrange(-99,0)
        k=rand.randrange(1,40)
        mul=rand.randrange(1,15)
        b=rand.randrange(1,40)
        n=rand.choice((2,4,6,8,30,100,1000,10000,101,0,1,3,7,99,130))
        if i%6==0: init=rand.randrange(0,100)*2
        if i%3==0: k=rand.randrange(0,15)*2
        if i%5==0: mul=rand.randrange(1,8)*2
        if i%8==0: b=rand.randrange(0,17)*2
        prog=(f'pub fn main()->i32{{var x:={init};var i:=0;while i<{n}{{'
              f'if (x & 1) == 1{{x=x+{k};}}else{{x=x*{mul}+{b};}}i=i+1;}}ret x;}}\n')
        kmach=compile_ir(prog)
        expected=pipe(old,kmach)
        actual=pipe(new,kmach)
        op=d/'old.elf'; np=d/'new.elf'
        op.write_bytes(expected); np.write_bytes(actual)
        op.chmod(0o700);np.chmod(0o700)
        got=execute(np);want=execute(op)
        if got!=want:
            raise AssertionError(f'case {i}: {prog}: {got} != {want}')
        full=full_i32_output(np)
        assert full==periodic_expected(init,k,mul,b,n),(i,hex(full),hex(periodic_expected(init,k,mul,b,n)))
        if len(actual)<len(expected)-30:
            fast_count+=1
    # Force a broad set of *eligible* affine parity recurrences as well,
    # including coefficients that cannot use the LEA strength reduction.
    for i in range(60):
        init=2*rand.randrange(0,999)+1
        k=2*rand.randrange(0,31)+1
        mul=2*rand.randrange(0,21)+1
        b=2*rand.randrange(0,31)+1
        n=2*rand.randrange(1,5000)
        prog=(f'pub fn main()->i32{{var x:={init};var i:=0;while i<{n}{{'
              f'if (x & 1) == 1{{x=x+{k};}}else{{x=x*{mul}+{b};}}i=i+1;}}ret x;}}\n')
        kmach=compile_ir(prog)
        before=pipe(old,kmach);after=pipe(new,kmach)
        op=d/'old.elf';np=d/'new.elf'
        op.write_bytes(before);np.write_bytes(after)
        op.chmod(0o700);np.chmod(0o700)
        if execute(op)!=execute(np): raise AssertionError(f'eligible parity case {i}: {prog}')
        full=full_i32_output(np)
        assert full==periodic_expected(init,k,mul,b,n),(i,hex(full),hex(periodic_expected(init,k,mul,b,n)))
        if len(after)<len(before)-30: fast_count+=1
        else: raise AssertionError(f'eligible pattern did not optimize: {i}: {prog}')
    assert fast_count>=60, ('optimized path untested',fast_count)
    print(f'R46 parity-loop differential: {args.cases+60} source programs PASS; {fast_count} optimized, others fallback',flush=True)
    # Nested-call patterns, varied affine constants: leaf fast-path and mixed
    # side-effect/free outer bodies. Full R45 bytecode is the execution oracle.
    call_cases=0
    for i in range(120):
        mul=rand.choice((1,2,3,4,5,7,9,13,17,33,255))
        add=rand.randrange(1,256)
        tail=rand.randrange(1,256)
        n=rand.choice((0,1,2,3,100,1000,20000))
        txt=(f'fn mid(x:i32)->i32{{ret x*{mul}+{add};}}'
             f'fn mix(x:i32)->i32{{ret mid(x)+{tail};}}'
             f'pub fn main()->i32{{var x:=1;var i:=0;while i<{n}{{x=mix(x);i=i+1;}}ret x;}}\n')
        kmach=compile_ir(txt)
        o=pipe(old,kmach); nn=pipe(new,kmach)
        op=d/'old.elf';np=d/'new.elf'
        op.write_bytes(o);np.write_bytes(nn)
        op.chmod(0o700);np.chmod(0o700)
        got=execute(np);want=execute(op)
        if got!=want: raise AssertionError(f'nested case {i}, {txt}: {got} != {want}')
        full=full_i32_output(np)
        assert full==nested_expected(mul,add,tail,n),(i,hex(full),hex(nested_expected(mul,add,tail,n)))
        call_cases+=1
    print(f'R46 nested call differential: {call_cases} source programs PASS',flush=True)
print(f'R46 total {args.cases+60+call_cases} differential programs; {time.monotonic()-start:.2f}s')
