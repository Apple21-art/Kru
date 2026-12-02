#!/usr/bin/env python3
"""R69: signed/unsigned LT64 -> BRZ fusion, independent R68 machine oracle.
Development-only ctypes and Python: not used for production compiler stages.
"""
from pathlib import Path
import ctypes as C
import mmap, random, struct, subprocess, time, statistics, json, tempfile
ROOT=Path(__file__).resolve().parents[2]
OLD=(ROOT/'tests/r69/fixtures/r68-machine37.elf')
NEW=ROOT/'build/bootstrap/kru-machine37.elf'
SRC=ROOT/'build/bootstrap/kru-source37.elf'
SSA=ROOT/'build/bootstrap/kru-ssa37.elf'
MASK=(1<<64)-1

def run(path, content, args=[]):
    p=subprocess.run([str(path),*args],input=content,capture_output=True)
    if p.returncode:raise RuntimeError(f'{path}: {p.returncode} {p.stderr[:300]!r}')
    return p.stdout

def compile_case(source):
    hir=run(SRC,source.encode(),['--typed'])
    ssa=run(SSA,hir)
    mach=run(SSA,ssa)
    return run(OLD,mach),run(NEW,mach)

def entry_function(image, signed):
    # ELF builder's fixed startup header: entry at 0x200, near CALL rel32 at 0x204.
    assert image[0x204]==0xe8
    pos=0x209+struct.unpack_from('<i',image,0x205)[0]
    mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mem.write(image)
    addr=C.addressof(C.c_char.from_buffer(mem))+pos
    fn=C.CFUNCTYPE(C.c_int64 if signed else C.c_uint64,C.c_int64 if signed else C.c_uint64)(addr)
    return mem,fn

rng=random.Random(69069)
cases={
 'nested_unsigned':('fn f(a:u64,b:u64)->u64 {var x:=a;var j:=0u64;while j<3u64 {x+=b;j+=1u64} ret x*2u64}\npub fn main(n:u64)->u64 {var i:=0u64;var sum:=0u64;while i<n {sum=sum+f(i,7u64);i=i+1u64} ret sum}', False, lambda n: (n*(n-1)+42*n)&MASK,[0,1,2,3,10,31,1000,10001]),
 'nested_signed':('fn f(a:i64,b:i64)->i64 {var x:=a;var j:=0i64;while j<3i64 {x+=b;j+=1i64} ret x*2i64}\npub fn main(n:i64)->i64 {var i:=0i64;var sum:=0i64;while i<n {sum=sum+f(i,7i64);i=i+1i64} ret sum}', True, lambda n:n*(n-1)+42*n,[0,1,2,3,10,31,1000,10001]),
 'unsigned_boundary':('pub fn main(n:u64)->u64 {if n<0x7fffffffffffffffu64 {ret 11u64}ret 97u64}',False, lambda n:11 if n<0x7fffffffffffffff else 97,[0,1,2,0x7ffffffffffffffe,0x7fffffffffffffff,0x8000000000000000,0xffffffffffffffff]),
 'signed_boundary':('pub fn main(n:i64)->i64 {if n<0i64 {ret 11i64}ret 97i64}',True, lambda n:11 if n<0 else 97,[-(1<<63),-100,-1,0,1,100,(1<<63)-1]),
 'signed_loop':('pub fn main(n:i64)->i64 {var j:=0i64;var x:=0i64;while j<n {x+=3i64;j+=1i64} ret x}',True,lambda n: max(n,0)*3,[-100,-1,0,1,2,10,1000]),
 'unsigned_loop':('pub fn main(n:u64)->u64 {var j:=0u64;var x:=0u64;while j<n {x+=3u64;j+=1u64} ret x}',False,lambda n:n*3,[0,1,2,10,1000]),
}
report={'baseline':'R68 machine stage, frozen test fixture','candidate':'R69 machine stage','cases':{},'sampling':'19 interleaved, in-process warmed calls, 1,000,000 outer iterations, no process spawn per iteration'}
for name,(src,signed,oracle,inputs) in cases.items():
    imgs=compile_case(src)
    funcs=[entry_function(im,signed) for im in imgs]
    trials=set(inputs)
    if name.endswith('boundary'):
        if signed: trials.update(rng.randrange(-1000000,1000000) for _ in range(400))
        else: trials.update(rng.getrandbits(64) for _ in range(400))
    else:trials.update(rng.randrange(0,1000) for _ in range(200))
    for v in trials:
        expected=oracle(v)
        for m,fn in funcs:
            got=fn(v)
            assert got==expected,(name,v,got,expected)
    record={'input_checks':len(trials),'old_bytes':len(imgs[0]),'new_bytes':len(imgs[1]),'old_equal_new':imgs[0]==imgs[1]}
    if name=='nested_unsigned':
        for m,fn in funcs:assert fn(1000000)==oracle(1000000)
        samples=[[],[]]
        for trial in range(19):
            order=[0,1];rng.shuffle(order)
            for idx in order:
                start=time.perf_counter_ns();actual=funcs[idx][1](1000000)
                assert actual==oracle(1000000)
                samples[idx].append((time.perf_counter_ns()-start)/1000000)
        before,after=[statistics.median(v) for v in samples]
        record.update(old_median_ms=before,new_median_ms=after,speedup=before/after,old_samples_ms=samples[0],new_samples_ms=samples[1])
    report['cases'][name]=record
    print(name,record['input_checks'],'inputs, ELF',record['old_bytes'],'->',record['new_bytes'],f"speed {record.get('speedup','--')}",flush=True)
report_path=ROOT/'docs/verification/r69/loop-branch-results.json';report_path.write_text(json.dumps(report,indent=2)+'\n')
print('PASS, report:',report_path)
