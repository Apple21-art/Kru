#!/usr/bin/env python3
"""Developer-only full-width executable oracle; no host compiler in Kru builds."""
from pathlib import Path
import ctypes as C, subprocess, mmap, struct, random, json
ROOT=Path(__file__).resolve().parents[2]
FRONT=ROOT/'compiler/prebuilt/kru-source37.elf'
NEW=ROOT/'compiler/prebuilt/kru-ssa37.elf'
OLD=ROOT/'tests/r76/r75-ssa37.elf'
MACHINE_IR=ROOT/'compiler/prebuilt/kru-ssa37.elf'
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
assert OLD.read_bytes()!=NEW.read_bytes()
def stage(exe,raw,*args):
    p=subprocess.run([str(exe),*args],input=raw,capture_output=True)
    if p.returncode:raise RuntimeError((str(exe),p.stderr.decode(errors='replace')[:1000]))
    return p.stdout

def entry(elf,typ):
    # R60 native leaf ABI image places entry CALL at file offset 0x204.
    assert elf[0x204] == 0xe8
    at=0x209+struct.unpack_from('<i',elf,0x205)[0]
    mm=mmap.mmap(-1,len(elf),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mm.write(elf)
    ct={'i64':C.c_int64,'u64':C.c_uint64,'i32':C.c_int32,'u32':C.c_uint32}[typ]
    return mm,C.CFUNCTYPE(ct,ct)(C.addressof(C.c_char.from_buffer(mm))+at)

def norm(num,typ):
    bits=int(typ[1:]);num &= (1<<bits)-1
    if typ[0]=='i' and num>=(1<<(bits-1)):num-=1<<bits
    return num

def program(typ,variant):
    if variant=='duplicate':
        body='let p:=a+i; let q:=i+3'+typ+'; let x:=p*q; let y:=p*q; sum+=x; sum+=y; i+=1'+typ
        calc=lambda n:2*sum((7+i)*(i+3) for i in range(n))
    elif variant=='clobber':
        body='let x:=v+i; v+=1'+typ+'; let y:=v+i; sum+=x; sum+=y; i+=1'+typ
        calc=lambda n: n*15+2*n*(n-1)
    elif variant=='branch':
        body='let x:=a+i; if i<3'+typ+' {sum+=x} let y:=a+i; sum+=y; i+=1'+typ
        calc=lambda n:7*n + n*(n-1)//2 + 7*min(n,3)+min(n,3)*(min(n,3)-1)//2
    else:
        raise ValueError(variant)
    src=(f'fn work(a:{typ},n:{typ})->{typ}{{var sum:=0{typ};var i:=0{typ};var v:=a;while i<n{{{body}}}ret sum}}\n'
         f'pub fn main(n:{typ})->{typ}{{ret work(7{typ},n)}}\n')
    return src,calc

rng=random.Random(760076)
calls=0;programs=0;removed=0
for typ in ('i64','u64','i32','u32'):
    for variant in ('duplicate','clobber','branch'):
        src,calc=program(typ,variant)
        hir=stage(FRONT,src.encode(),'--typed')
        ssas=[stage(x,hir) for x in (OLD,NEW)]
        if variant=='duplicate':
            assert ssas[0]!=ssas[1],f'CSE failed to run {typ}'
            removed+=1
        # Each replay verifier operates with its own embedded HIR and produces machine IR.
        elfs=[stage(MACHINE,stage(x,ssa)) for x,ssa in zip((OLD,NEW),ssas)]
        funcs=[entry(elf,typ) for elf in elfs]
        inp=[0,1,2,3,4,7,9,99]+[rng.randrange(0,250) for _ in range(70)]
        if typ[0]=='i':inp.extend([-1,-2,-77])
        for n in inp:
            want=norm(calc(max(0,n)),typ)
            for mm,fn in funcs:
                got=fn(n)
                assert got==want,(typ,variant,n,want,got)
                calls+=1
        for mm,fn in funcs:mm.close()
        programs+=1
        print('PASS',typ,variant,'old/new ssa different:',ssas[0]!=ssas[1],flush=True)
print('PASS',programs,'programs',calls,'full width calls',removed,'known duplicate sites eliminated')
(ROOT/'docs/verification/r76').mkdir(parents=True,exist_ok=True)
(ROOT/'docs/verification/r76/oracle.json').write_text(json.dumps({'programs':programs,'full_width_calls':calls,'duplicate_rewrites':removed,'seed':760076},indent=2)+'\n')
