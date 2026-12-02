#!/usr/bin/env python3
"""Independent source->IR32->native CFG machine differential tests, offline only."""
from __future__ import annotations
import random, struct, subprocess, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KRU=ROOT/'kru'
BRIDGE=ROOT/'tools/experimental/r289/kru-ir32-machine-r289'
EMITTER=ROOT/'tools/experimental/r289/kru-ssa-machine-r289'
OLD_EMITTER=ROOT/'tools/experimental/r287/kru-ssa-machine-r287'
MASK=(1<<64)-1
checks=0

def check(ok, desc):
    global checks
    checks+=1
    if not ok: raise AssertionError(desc)

def run(argv, *, data=None):
    return subprocess.run([str(a) for a in argv],input=data,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=20)

def compile_case(src, expected, folder, name, *, source_branch=True, taken=None):
    p=folder/f'{name}.kru';p.write_text(src)
    ir=folder/f'{name}.krir32'; q=run([KRU,'emit-ir32',p,ir]);check(q.returncode==0,('frontend',name,q.stderr))
    b=ir.read_bytes();q=run([BRIDGE],data=b)
    check(q.returncode==0 and q.stdout.startswith(b'KCFG284!'),('converter',name,q.returncode,q.stderr))
    pkt=q.stdout; op_true,op_false=struct.unpack_from('<II',pkt,32)
    check(len(pkt)<131072,('packet budget',name))
    if source_branch:
        check(taken is not None and (op_true>0 or op_false>0),('branch operation counts',name,op_true,op_false))
        cond=struct.unpack_from('<I',pkt,12)[0]
        cval=struct.unpack_from('<Q',pkt,40+8*(cond-1))[0]
        check(cval==int(taken),('source condition',name,cval,taken))
    else:
        check(op_false==0,('straight-line behavior changed',name))
    q=run([EMITTER],data=pkt);check(q.returncode==0 and q.stdout.startswith(b'\x7fELF'),('emitter',name,q.returncode,q.stderr))
    old=run([OLD_EMITTER],data=pkt)
    check(old.returncode==0,('reference ELF',name,old.returncode))
    check(len(old.stdout)-len(q.stdout)==3840,('compact ELF offset reduction',name,len(old.stdout),len(q.stdout)))
    check(old.stdout[4096:]==q.stdout[256:],('machine text and data changed',name))
    elf=folder/f'{name}.elf';elf.write_bytes(q.stdout);elf.chmod(0o700)
    q=run([elf]);check(q.returncode==0 and len(q.stdout)==8,('executed new ELF',name,q.returncode,q.stderr))
    val=struct.unpack('<Q',q.stdout)[0]
    check(val==(expected&MASK),('independent semantics',name,val,expected))
    direct=folder/f'{name}.direct';q=run([KRU,'wide-native',p,direct]);check(q.returncode==0,('mature compile',name,q.returncode,q.stderr))
    q=run([direct]);check(q.returncode==(expected&255),('mature execution',name,q.returncode,expected&255))
    # Deterministic packet, including independent SSA identities and PHI metadata.
    q=run([BRIDGE],data=b);check(q.returncode==0 and q.stdout==pkt,('packet reproducibility',name))
    return b,pkt

def rejected(raw,why):
    q=run([BRIDGE],data=raw)
    check(q.returncode==64 and q.stdout==b'',('failure must be transactional',why,q.returncode,len(q.stdout)))

def main():
    rng=random.Random(0x2894F6)
    with tempfile.TemporaryDirectory(prefix='kru-r289-') as d:
        folder=Path(d)
        # Source condition comes from a real typed i64 comparison (IR32 opcode 24).
        source='fn main()->i64{var v:i64=2;let c:i64=1;if c>0{v=v+5;}else{v=v+8;}ret v;}'
        raw,pkt=compile_case(source,7,folder,'true',taken=True)
        raw0,pkt0=compile_case(source.replace('c:i64=1','c:i64=0'),10,folder,'false',taken=False)
        compile_case('fn main()->i64{var v:i64=3;let c:i64=2;if c>0{v=v*3;}ret v;}',9,folder,'onearm_yes',taken=True)
        compile_case('fn main()->i64{var v:i64=3;let c:i64=0;if c>0{v=v*3;}ret v;}',3,folder,'onearm_no',taken=False)
        # Pure entry expressions are constant-evaluated with signed comparison and i64 wrapping.
        for i in range(120):
            base=rng.randrange(0,180)
            c=rng.randrange(-90,91)
            trueval=rng.randrange(0,90)
            falseval=rng.randrange(0,90)
            if i%4==0:
                # One-arm source CFG.
                src=f'fn main()->i64{{var v:i64={base};let c:i64={c};if c>0{{v=v+{trueval};}}ret v;}}'
                expected=base+(trueval if c>0 else 0)
            elif i%4==1:
                src=f'fn main()->i64{{var v:i64={base};let c:i64={c};if c>0{{v=v+{trueval};}}else{{v=v+{falseval};}}ret v;}}'
                expected=base+(trueval if c>0 else falseval)
            elif i%4==2:
                # Four SSA ops before condition; independently validated entry evaluation.
                src=f'fn main()->i64{{var v:i64={base};let pre:i64={c};let c:i64=pre+9;if c>0{{v=v*2;}}else{{v=v+{falseval};}}ret v;}}'
                expected=(base*2 if c+9>0 else base+falseval)
            else:
                src=f'fn main()->i64{{var v:i64={base};let c:i64={c};if c>0{{v=v+{trueval};v=v*3;}}else{{v=v+{falseval};v=v*2;}}ret v;}}'
                expected=((base+trueval)*3 if c>0 else (base+falseval)*2)
            compile_case(src,expected,folder,f'random_{i:03}',taken=(c+9>0 if i%4==2 else c>0))
        # Regress R288 straight-line semantics through the new converter.
        compile_case('fn main()->i64{var v:i64=-7;v=v*3;v=v-2;ret v;}',(-7*3)-2,folder,'r288_straight',source_branch=False)
        compile_case('fn main()->u64{let a:u64=4294967297;ret a*3;}',4294967297*3,folder,'r288_u64',source_branch=False)
        # Corrupt actual source CFG metadata; reject instead of guessing a join.
        records=struct.unpack_from('<I',raw,12)[0]
        ops=[struct.unpack_from('<B',raw,32+j*20)[0] for j in range(records)]
        brz=ops.index(8); br=ops.index(7)
        for label,at in [('branch-target',32+brz*20+16),('jump-target',32+br*20+16),('predicate-type',32+records*20+37+5),('brz-destination',32+brz*20+4)]:
            bad=bytearray(raw);bad[at]^=0x20 if label!='predicate-type' else 0x10
            rejected(bytes(bad),label)
        for label,blob in [('truncated',raw[:-1]),('extra-byte',raw+b'x'),('oversized',raw+b'Z'*65536),('empty',b'')]:
            rejected(blob,label)
        # No nested joins, loops, calls or non-scalar effects are accepted.
        unsup=[
            'fn main()->i64{var v:i64=1;if v>0{v=v+2;if v>2{v=v+3;}}else{v=v+4;}ret v;}',
            'fn main()->i64{var v:i64=1;while v<3{v=v+1;}ret v;}',
            'fn f(x:i64)->i64{ret x+2;}fn main()->i64{ret f(4);}',
        ]
        for i,src in enumerate(unsup):
            p=folder/f'unsupported{i}.kru';p.write_text(src);out=folder/f'unsupported{i}.ir'
            q=run([KRU,'emit-ir32',p,out]);check(q.returncode==0,('unsupported frontend',i,q.stderr))
            rejected(out.read_bytes(),f'unsupported_{i}')
        for i in range(300):
            bad=bytearray(rng.choice((raw,raw0)))
            for _ in range(rng.randrange(1,4)):
                at=rng.randrange(len(bad));bad[at]^=1<<rng.randrange(8)
            q=run([BRIDGE],data=bytes(bad))
            check(q.returncode in (0,64) and (q.returncode==0 or q.stdout==b''),('fuzz fail-closed',i,q.returncode,len(q.stdout)))
            if q.returncode==0: check(q.stdout.startswith(b'KCFG284!'),('fuzz accepted invalid prefix',i))
    print(f'R289 source CFG differential: {checks} assertions passed, 120 randomized real Kru branch programs, 300 mutated IR packets')

if __name__=='__main__': main()
