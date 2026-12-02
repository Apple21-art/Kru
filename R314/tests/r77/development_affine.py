#!/usr/bin/env python3
"""Developer-only R76/R77 native differential oracle. Production Kru never runs Python.

The R76 SSA compiler is retained as a frozen independent previous-stage oracle.
The x86-64 native machine emitter is common to both versions. All comparisons
use full-width native return values, not 8-bit exit statuses.
"""
from pathlib import Path
import subprocess, ctypes as C, mmap, struct, random, json, hashlib
ROOT=Path(__file__).resolve().parents[2]
FRONT=ROOT/'compiler/prebuilt/kru-source37.elf'
OLD=ROOT/'tests/r77/r76-ssa37.elf'
NEW=ROOT/'compiler/prebuilt/kru-ssa37.elf'
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
RNG=random.Random(770077)
assert OLD.read_bytes()!=NEW.read_bytes()

def call_stage(exe, raw, *args):
    p=subprocess.run([str(exe),*args],input=raw,capture_output=True,timeout=10)
    if p.returncode:
        raise RuntimeError(f'{exe}: rc={p.returncode}: {p.stderr[:500]!r}')
    return p.stdout

def entry(elf, typ):
    assert elf[0x204]==0xe8
    pos=0x209+struct.unpack_from('<i',elf,0x205)[0]
    mem=mmap.mmap(-1,len(elf),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mem.write(elf)
    t={'u32':C.c_uint32,'i32':C.c_int32,'u64':C.c_uint64,'i64':C.c_int64}[typ]
    return mem,C.CFUNCTYPE(t,t)(C.addressof(C.c_char.from_buffer(mem))+pos)

def norm(v, typ):
    bits=int(typ[1:]);v &= (1<<bits)-1
    if typ[0]=='i' and v & (1<<(bits-1)):v-=1<<bits
    return v

def program(typ,variant):
    one='1'+typ
    if variant=='canonical':
        body=f'sum+=i;i+={one}'
        calc=lambda n:n*(n-1)//2
    elif variant=='offset':
        body=f'sum+=(i+{one});i+={one}'
        calc=lambda n:n*(n+1)//2
    elif variant=='stride2':
        body=f'sum+=i;i+=2{typ}'
        calc=lambda n:((n+1)//2)*(((n+1)//2)-1)
    elif variant=='branch':
        body=f'if i<3{typ} {{sum+=i}} else {{sum+=2{typ}}} i+={one}'
        calc=lambda n:sum(k if k<3 else 2 for k in range(n))
    elif variant=='mutable':
        body=f'sum+=i;limit-=1{typ};i+={one}'
        calc=lambda n:sum(range((n+1)//2))
    else:raise ValueError(variant)
    source=f'pub fn main(n:{typ})->{typ}{{var sum:=0{typ};var i:=0{typ};'+ ('var limit:=n;while i<limit{' if variant=='mutable' else 'while i<n{') + f'{body}' + '}ret sum}\n'
    return source,calc

cases=0; native_calls=0;optimized=0;fallthrough=0
for typ in ('u32','i32','u64','i64'):
    for variant in ('canonical','offset','stride2','branch','mutable'):
        src,calc=program(typ,variant)
        hir=call_stage(FRONT,src.encode(),'--typed')
        prev=call_stage(OLD,hir)
        curr=call_stage(NEW,hir)
        if variant=='canonical':
            assert prev!=curr, (typ,variant,'expected changed SSA')
            # Check the embedded HIR rather than claiming the runtime is
            # faster merely because a compiler stage returned successfully.
            hsize=struct.unpack_from('<I',curr,8)[0]
            embedded=curr[32:32+hsize]
            assert embedded[:8]==b'KRHIR059'
            nf=struct.unpack_from('<I',embedded,8)[0]
            offset=16+8*nf
            assert embedded[offset+8*6]==1, 'expected CONST one in folded body'
            optimized+=1
        else:
            assert prev==curr,(typ,variant,'unexpected rewrite')
            fallthrough+=1
        old_elf=call_stage(MACHINE,call_stage(OLD,prev))
        new_elf=call_stage(MACHINE,call_stage(NEW,curr))
        old_memory,old_fn=entry(old_elf,typ)
        new_memory,new_fn=entry(new_elf,typ)
        values=[0,1,2,3,4,5,6,7,10,11,19,50,100,200]
        values += [RNG.randrange(0,200) for _ in range(100)]
        if typ[0]=='i':values += [-1,-2,-20,-100]
        for n in values:
            bound=max(0,n)
            expected=norm(calc(bound),typ)
            for fun in (old_fn,new_fn):
                actual=fun(n)
                assert actual==expected,(typ,variant,n,expected,actual)
                native_calls+=1
        if variant=='canonical':
            width=int(typ[1:]);max_unsigned=(1<<width)-1
            extremes=[(1<<31)-1,(1<<32)-1,(1<<63)-1,max_unsigned,10**9]
            if typ[0]=='i':extremes.extend([-(1<<(width-1)),-900000000])
            for n in extremes:
                if typ[0]=='i' and not -(1<<(width-1))<=n<(1<<(width-1)):continue
                if typ[0]=='u' and not 0<=n<=(1<<width)-1:continue
                bound=max(n,0)
                expected=norm(bound*(bound-1)//2,typ)
                actual=new_fn(n)
                assert actual==expected,(typ,'extreme',n,expected,actual)
                native_calls+=1
        cases+=1
        old_memory.close();new_memory.close()
        print('PASS',typ,variant,flush=True)
result={'release':'R77','programs':cases,'full_width_calls':native_calls,'optimized':optimized,'fallbacks':fallthrough,'seed':770077,'sha256_r76_ssa':hashlib.sha256(OLD.read_bytes()).hexdigest(),'sha256_r77_ssa':hashlib.sha256(NEW.read_bytes()).hexdigest()}
out=ROOT/'docs/verification/r77'
out.mkdir(parents=True,exist_ok=True)
(out/'oracle.json').write_text(json.dumps(result,indent=2)+'\n')
print('PASS R77 differential',result)
