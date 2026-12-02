#!/usr/bin/env python3
"""R71 typed-HIR multi-invariant loop motion vs pinned R70 native SSA.
Development-only Python/ctypes oracle; production is unchanged freestanding R0/R2.
"""
from pathlib import Path
import ctypes as C
import hashlib, json, mmap, random, statistics, struct, subprocess, time
ROOT=Path(__file__).resolve().parents[2]
BASE=ROOT/'tests/r71/r70-ssa37.elf'
NEW=ROOT/'build/bootstrap/kru-ssa37.elf'
SRC=ROOT/'build/bootstrap/kru-source37.elf'
MACHINE=ROOT/'build/bootstrap/kru-machine37.elf'
assert hashlib.sha256(BASE.read_bytes()).hexdigest()=='02a6307f458d9eafeff624079e686b6ace609071c0595e5f2138e8d02ebf9d9c'
assert BASE.read_bytes()!=NEW.read_bytes()

def stage(exe,data,args=()):
    cp=subprocess.run([str(exe),*args],input=data,capture_output=True)
    if cp.returncode:raise AssertionError(f'{exe} failed: {cp.stderr[:200]!r}')
    return cp.stdout

def compile_pair(source):
    hir=stage(SRC,source.encode(),('--typed',))
    result=[]
    for compiler in (BASE,NEW):
        ssa=stage(compiler,hir)
        mir=stage(compiler,ssa)
        elf=stage(MACHINE,mir)
        result.append((ssa,elf))
    return result

def entry(elf,kind):
    # Workhorse full-width ABI entry, independent of ELF process exit status.
    assert elf[0x204]==0xe8
    pos=0x209+struct.unpack_from('<i',elf,0x205)[0]
    mem=mmap.mmap(-1,len(elf),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mem.write(elf)
    ty={'i32':C.c_int32,'u32':C.c_uint32,'i64':C.c_int64,'u64':C.c_uint64}[kind]
    fn=C.CFUNCTYPE(ty,ty)(C.addressof(C.c_char.from_buffer(mem))+pos)
    return mem,fn

def norm(v,kind):
    bits=32 if kind.endswith('32') else 64
    v&=(1<<bits)-1
    if kind.startswith('i') and v>>(bits-1):v-=1<<bits
    return v

def program(kind,variant):
    if variant=='independent':
        p,q,r='a*b','b+c','c-a'
    elif variant=='dependent':
        p,q,r='a*b','p+c','q-b'
    elif variant=='dynamic':
        p,q,r='a*b','p+i','q-b'
    else:raise ValueError(variant)
    src=(f'fn work(a:{kind},b:{kind},c:{kind},n:{kind})->{kind} {{\n'
         f' var sum:=0{kind}\n var i:=0{kind}\n while i<n {{\n'
         f'  let p:={p}\n  let q:={q}\n  let r:={r}\n'
         f'  sum+=p\n  sum+=q\n  sum+=r\n  i+=1{kind}\n }}\n ret sum\n}}\n'
         f'pub fn main(n:{kind})->{kind} {{ ret work(7{kind},9{kind},11{kind},n) }}')
    return src

rng=random.Random(710071)
results={'revision':'R71','baseline':'frozen R70 first-party x86-64 native SSA stage',
         'method':'independent full-width executable calls in-process', 'cases':{}}
checks=0
for kind in ('i32','u32','i64','u64'):
    for variant in ('independent','dependent','dynamic'):
        ssaelf=compile_pair(program(kind,variant))
        changed=ssaelf[0][0]!=ssaelf[1][0]
        assert changed,(kind,variant,'expected new LICM transformation')
        pairs=[entry(elf,kind) for ssa,elf in ssaelf]
        inputs=[0,1,2,3,5,10,17,41,199,299]+[rng.randrange(0,400) for _ in range(100)]
        if kind.startswith('i'):inputs += [-1,-10,-300]
        for n in inputs:
            n=norm(n,kind)
            expected=0
            for i in range(max(n,0)):
                p=norm(7*9,kind)
                q=norm(9+11 if variant=='independent' else p+(11 if variant=='dependent' else i),kind)
                r=norm(11-7 if variant=='independent' else q-9,kind)
                expected=norm(expected+p+q+r,kind)
            for _,fn in pairs:
                got=fn(n)
                assert got==expected,(kind,variant,n,expected,got)
                checks+=1
        results['cases'][f'{kind}_{variant}']={'calls':len(inputs)*2,
            'old_image_bytes':len(ssaelf[0][1]),'new_image_bytes':len(ssaelf[1][1]),'ssa_changed':changed}
        print(f'PASS {kind} {variant} {len(inputs)*2} full-width calls',flush=True)

# Additional exact behavior test: the earlier R70 recognized counted loop must
# stay folded, not turn into a million-iteration loop after the extended pass.
counted=('fn work(a:u64,b:u64,n:u64)->u64 { var sum:=0u64; var i:=0u64; '
         'while i<n { let p:=a*b; sum+=p; i+=1u64 } ret sum } '
         'pub fn main(n:u64)->u64 { ret work(7u64,9u64,n) }')
count_images=compile_pair(counted)
assert count_images[0][0]==count_images[1][0], 'R70 proven counted fold must remain identical'
for ssa,elf in count_images:
    mem,fn=entry(elf,'u64')
    for n in (0,1,10,10000,1000000000):
        assert fn(n)==(63*n)&((1<<64)-1)
        checks+=1
print('PASS unchanged R70 counted-loop reduction (incl. billion bound)',flush=True)
# Runtime measurement: multiple independent invariants are recomputed by R70.
bench=compile_pair(program('u64','independent'))
funcs=[entry(elf,'u64') for ssa,elf in bench]
for _,fn in funcs:
    for i in range(5):assert fn(1800)==(63+20+4)*1800
trials=[[],[]]
for it in range(21):
    for idx in ((0,1) if it%2 else (1,0)):
        fn=funcs[idx][1]
        st=time.perf_counter_ns()
        out=0
        for j in range(180):out^=fn(1800)
        dt=(time.perf_counter_ns()-st)/1e6
        assert out==0
        trials[idx].append(dt)
median=list(map(statistics.median,trials))
results['paired_ms']={'r70':trials[0],'r71':trials[1],'r70_median':median[0],
                       'r71_median':median[1],'speedup':median[0]/median[1],
                       'workload':'180 native calls, each 1800 loop iterations, 21 interleaved in-process trials'}
results['totals']={'programs':12,'full_width_calls':checks,'r70_counted_fold_preserved':True}
out=ROOT/'docs/verification/r71/development-chain-licm.json'
out.parent.mkdir(parents=True,exist_ok=True)
out.write_text(json.dumps(results,indent=2)+'\n')
print('R71 PASS',results['totals'],'speedup:',round(median[0]/median[1],3),flush=True)
