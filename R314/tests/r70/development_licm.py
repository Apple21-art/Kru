#!/usr/bin/env python3
"""R70 invariant-scalar loop hoisting differential oracle.
Developer-only Python/ctypes/mmap; production Kru still uses native R0/R2 stages.
"""
from pathlib import Path
import ctypes as C
import hashlib, json, mmap, random, statistics, struct, subprocess, time

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT/'tests/r70/r69-ssa37.elf'
NEW = ROOT/'build/bootstrap/kru-ssa37.elf'
SRC = ROOT/'build/bootstrap/kru-source37.elf'
MACHINE = ROOT/'build/bootstrap/kru-machine37.elf'
MASK = (1<<64)-1
assert hashlib.sha256(BASE.read_bytes()).hexdigest()=='5e2cfa921d1157b1003bd83138e8e8a17730e353644a1ae76e4b18d38234604b'

def stage(exe, data, flags=()):
    cp=subprocess.run([str(exe),*flags],input=data,capture_output=True)
    if cp.returncode:raise RuntimeError(f'{exe}: {cp.stderr[:350]!r}')
    return cp.stdout

def images(src):
    hir=stage(SRC,src.encode(),('--typed',))
    out=[]
    for ssaexe in (BASE,NEW):
        ssa=stage(ssaexe,hir)
        mach=stage(ssaexe,ssa)
        elf=stage(MACHINE,mach)
        out.append((ssa,elf))
    return out

def entry(image, type_name):
    # Same independently checked PIE entry routine as R69 developer oracle.
    assert image[0x204]==0xe8
    pos=0x209+struct.unpack_from('<i',image,0x205)[0]
    mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mem.write(image)
    ctype={'i32':C.c_int32,'u32':C.c_uint32,'i64':C.c_int64,'u64':C.c_uint64}[type_name]
    fn=C.CFUNCTYPE(ctype,ctype)(C.addressof(C.c_char.from_buffer(mem))+pos)
    return mem,fn

def normalized(v,type_name):
    bits=32 if type_name.endswith('32') else 64
    v&=(1<<bits)-1
    if type_name[0]=='i' and v&(1<<(bits-1)):v-=1<<bits
    return v

rng=random.Random(700070)
report={'baseline':'R69 frozen first-party SSA compiler','candidate':'R70 first-party bounded LICM compiler','method':'in-process independently invoked PIE native entry, no process start in runtime timing','cases':{}}
programs=0
calls=0
moved=0
boundary_checks=0
for type_name in ('u64','i64','u32','i32'):
    for op in ('*','+','-'):
        for variant in ('invariant','dynamic'):
            expr=f'a{op}b' if variant=='invariant' else f'a{op}i'
            src=(f'fn work(a:{type_name},b:{type_name},n:{type_name})->{type_name} {{\n'
                 f' var sum:=0{type_name}\n var i:=0{type_name}\n'
                 f' while i<n {{\n  let p:={expr}\n  sum+=p\n  i+=1{type_name}\n }}\n ret sum\n}}\n'
                 f'pub fn main(n:{type_name})->{type_name} {{ ret work(7{type_name},9{type_name},n) }}')
            pair=images(src)
            # Arithmetic in a first-body record is invariant iff it uses only
            # immutable formal args, and hoist shape matches.
            changed=pair[0][0]!=pair[1][0]
            assert changed==(variant=='invariant'),(type_name,op,variant,'unexpected inlining/hoist')
            fs=[entry(elf,type_name) for ssa,elf in pair]
            inputs=[0,1,2,3,5,10,37,77,300,999]+[rng.randrange(0,400) for _ in range(80)]
            if type_name.startswith('i'):inputs += [-100,-1]
            aa,bb=7,9
            for n in inputs:
                nn=normalized(n,type_name)
                expected=0
                for i in range(max(nn,0)):
                    if op=='*': result=aa*(bb if variant=='invariant' else i)
                    elif op=='+': result=aa+(bb if variant=='invariant' else i)
                    else: result=aa-(bb if variant=='invariant' else i)
                    expected=normalized(expected+result,type_name)
                for _,fn in fs:
                    actual=fn(nn)
                    assert actual==expected,(type_name,op,variant,nn,actual,expected)
                    calls+=1
            if variant=='invariant':
                # The R69 loop would take centuries for these values. R70's
                # equivalence follows from modular accumulation, but validate
                # its native large-integer lowering independently as well.
                bits=32 if type_name.endswith('32') else 64
                maxbound=((1<<(bits-1))-1 if type_name[0]=='i' else (1<<bits)-1)
                invariant={'*':aa*bb,'+':aa+bb,'-':aa-bb}[op]
                expected=normalized(invariant*maxbound,type_name)
                assert fs[1][1](maxbound)==expected,(type_name,op,'large bound')
                boundary_checks+=1
            programs+=1
            moved+=int(changed)
            label=f'{type_name}_{op}_{variant}'
            report['cases'][label]={'checks':len(inputs),'hoisted':changed,'old_bytes':len(pair[0][1]),'new_bytes':len(pair[1][1])}
            if type_name=='u64' and op=='*' and variant=='invariant':
                # Warmed, interleaved direct native calls, 1 million loop rounds.
                for _,fn in fs: assert fn(1000000)==63000000
                samples=[[],[]]
                for _ in range(19):
                    order=[0,1];rng.shuffle(order)
                    for j in order:
                        t0=time.perf_counter_ns();value=fs[j][1](1000000)
                        assert value==63000000
                        samples[j].append((time.perf_counter_ns()-t0)/1e6)
                before,after=[statistics.median(s) for s in samples]
                report['performance']={'workload':'one million u64 multiply-accumulate iterations','r69_median_ms':before,'r70_median_ms':after,'speedup':before/after,'r69_samples_ms':samples[0],'r70_samples_ms':samples[1]}
            for mem,fn in fs:mem.close()
            print('PASS',label,'HOIST' if changed else 'FALLBACK',len(inputs),flush=True)
report['summary']={'programs':programs,'native_calls':calls,'hoisted_programs':moved,'fallback_programs':programs-moved,'extra_r70_only_large_bound_checks':boundary_checks}
path=ROOT/'docs/verification/r70/paired-licm.json'
path.write_text(json.dumps(report,indent=2)+'\n')
print('R70 PASS:',report['summary'],'speedup:',report['performance']['speedup'],flush=True)
