#!/usr/bin/env python3
"""R72 differential oracle (developer-only Python, not in production builds).

Checks the first-party SSA stage versus frozen R71 on full-width compiled code.
No exit-status truncation; long-bound fold checked without executing R71's loop.
"""
from pathlib import Path
import ctypes as C
import hashlib, json, mmap, random, statistics, struct, subprocess, time
ROOT=Path(__file__).resolve().parents[2]
BASE=ROOT/'tests/r72/r71-ssa37.elf'
NEW=ROOT/'build/bootstrap/kru-ssa37.elf'
SRC=ROOT/'build/bootstrap/kru-source37.elf'
MACH=ROOT/'build/bootstrap/kru-machine37.elf'
assert BASE.exists() and NEW.exists() and BASE.read_bytes()!=NEW.read_bytes()
assert hashlib.sha256(BASE.read_bytes()).hexdigest()=='97b64b11d287bf2f677d1fddfe4a0f18fe2572d46b88d3e2daee8c8d23c81305'

def run_stage(exe,data,args=()):
    p=subprocess.run([str(exe),*args],input=data,capture_output=True)
    if p.returncode:raise RuntimeError(f'{exe}: {p.stderr[:300]!r}')
    return p.stdout

def compile_pair(src):
    hir=run_stage(SRC,src.encode(),('--typed',))
    return [(ssa,run_stage(MACH,run_stage(stage,ssa)))
            for stage in (BASE,NEW) for ssa in [run_stage(stage,hir)]]

def native(elf,kind):
    assert elf[0x204]==0xe8
    entry=0x209+struct.unpack_from('<i',elf,0x205)[0]
    mem=mmap.mmap(-1,len(elf),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mem.write(elf)
    cty={'i32':C.c_int32,'u32':C.c_uint32,'i64':C.c_int64,'u64':C.c_uint64}[kind]
    return mem,C.CFUNCTYPE(cty,cty)(C.addressof(C.c_char.from_buffer(mem))+entry)

def norm(v,kind):
    bits=int(kind[-2:]);v &= (1<<bits)-1
    if kind[0]=='i' and v >= (1<<(bits-1)):v-=(1<<bits)
    return v

def values(kind,n_terms,variant,i):
    p=63
    q=(p+11 if variant=='dependent' else 16 if variant=='independent' else p+i)
    r=(q-9 if variant=='dependent' else 4 if variant=='independent' else q-9)
    return [p,q,r][:n_terms]

def program(kind,n_terms,variant):
    p='a*b'
    q=('p+c' if variant=='dependent' else 'a+b' if variant=='independent' else 'p+i')
    r=('q-b' if variant!='independent' else 'c-a')
    expr=['let p:='+p,'let q:='+q]
    if n_terms==3:expr.append('let r:='+r)
    expr += ['sum+=p','sum+=q']+(['sum+=r'] if n_terms==3 else [])+['i+=1'+kind]
    src=(f'fn work(a:{kind},b:{kind},c:{kind},n:{kind})->{kind} {{\n'
         f'var sum:=0{kind}\nvar i:=0{kind}\nwhile i<n {{'+ ';'.join(expr)+'}\nret sum\n}\n'
         f'pub fn main(n:{kind})->{kind} {{ret work(7{kind},9{kind},11{kind},n)}}')
    return src

rng=random.Random(720072)
result={'revision':'R72','method':'full-width independently executed native entry versus frozen R71 first-party compiler','cases':{}}
programs=0;calls=0;folded=0
for kind in ('u64','i64','u32','i32'):
    for n_terms in (2,3):
        for variant in ('independent','dependent','dynamic'):
            name=f'{kind}_{n_terms}_{variant}'
            images=compile_pair(program(kind,n_terms,variant))
            changed=images[0][0]!=images[1][0]
            should_change=variant!='dynamic'
            assert changed==should_change,(name,'expected fold=',should_change,'changed=',changed)
            compiled=[native(img,kind) for _,img in images]
            inputs=[0,1,2,3,10,29,99,255,300]+[rng.randrange(0,400) for _ in range(90)]
            if kind[0]=='i':inputs.extend([-100,-1,-2])
            for n in inputs:
                n=norm(n,kind)
                expected=norm(sum(sum(values(kind,n_terms,variant,i)) for i in range(max(n,0))),kind)
                for mem,fn in compiled:
                    actual=fn(n)
                    assert actual==expected,(name,n,expected,actual)
                    calls+=1
            if should_change:
                # R71 would execute literally billions of iterations: only
                # invoke the newly proved O(1) native program at these bounds.
                bits=int(kind[-2:]);largest=(1<<(bits-1))-1 if kind[0]=='i' else (1<<bits)-1
                term=sum(values(kind,n_terms,variant,0))
                expected=norm(largest*term,kind)
                assert compiled[1][1](largest)==expected,(name,'large bound',expected)
                calls+=1;folded+=1
            result['cases'][name]={'folded':changed,'old_elf_bytes':len(images[0][1]),'new_elf_bytes':len(images[1][1]),'samples':len(inputs)}
            programs+=1
            for mem,fn in compiled:mem.close()
            print('PASS',name,'FOLDED' if changed else 'FALLBACK',flush=True)
# Compare R71's known one-term counted-fold generated SSA byte-for-byte.
src=('fn work(a:u64,b:u64,n:u64)->u64{var sum:=0u64;var i:=0u64;'
     'while i<n{let p:=a*b;sum+=p;i+=1u64}ret sum}'
     'pub fn main(n:u64)->u64{ret work(7u64,9u64,n)}')
a,b=compile_pair(src)
assert a[0]==b[0] and a[1]==b[1],'R70/R71 single-term code must remain identical'
print('PASS R70 single-term fastpath byte-for-byte',flush=True)
# Conservative rejection of potentially trapping work on the zero-iteration path.
trap=('fn work(a:u64,b:u64,n:u64)->u64{var sum:=0u64;var i:=0u64;'
      'while i<n{let p:=a/b;let q:=a+b;sum+=p;sum+=q;i+=1u64}ret sum}'
      'pub fn main(n:u64)->u64{ret work(9u64,0u64,n)}')
a,b=compile_pair(trap)
assert a[0]==b[0], 'division in loop must remain, even when loop skips'
for ssa,elf in (a,b):
    mem,fn=native(elf,'u64');assert fn(0)==0;mem.close()
print('PASS zero-iteration division remains non-speculative',flush=True)
# In-process timing: JIT overhead is excluded; one invocation of a huge loop
# on baseline would be prohibitively slow, so use small repeated loop calls.
old,new=compile_pair(program('u64',3,'dependent'))
fs=[native(elf,'u64') for ssa,elf in (old,new)]
for _,f in fs:assert f(1000)==202000
samples=[[],[]]
for t in range(15):
    for j in ((0,1) if t%2 else (1,0)):
        fn=fs[j][1]
        start=time.perf_counter_ns();sink=0
        for i in range(80):sink^=fn(1000)
        assert sink==0
        samples[j].append((time.perf_counter_ns()-start)/1e6)
med=[statistics.median(a) for a in samples]
for mem,fn in fs:mem.close()
result['summary']={'programs':programs,'full_width_calls':calls,'folds':folded,'fallbacks':programs-folded}
result['paired_ms']={'r71':samples[0],'r72':samples[1],'r71_median':med[0],'r72_median':med[1],
                     'speedup':med[0]/med[1], 'workload':'80 native invocations each 1000 iterations, 15 interleaved trials'}
p=ROOT/'docs/verification/r72/development-multiterm.json'
p.write_text(json.dumps(result,indent=2)+'\n')
print('R72 PASS',result['summary'],'microbenchmark speedup',round(med[0]/med[1],2),flush=True)
