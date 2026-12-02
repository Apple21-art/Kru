#!/usr/bin/env python3
"""R128 developer oracle: source-origin two-GPR return values, no host compiler."""
from pathlib import Path
import itertools, os, subprocess, tempfile, struct

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
SOURCE=ROOT/'compiler/prebuilt/kru-source37.elf'
SSA=ROOT/'compiler/prebuilt/kru-ssa37.elf'
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
TYPES=('i64','u64')
VALUES={
 'i64': ('-9223372036854775807i64','9223372036854775807i64','-1i64','0i64'),
 'u64': ('18446744073709551615u64','9223372036854775808u64','0u64','4294967297u64'),
}

def program(a,b,v,iteration):
    x=VALUES[a][iteration % 4]; y=VALUES[b][(iteration+1) % 4]
    ways=(
      f'assert_equal(make().x,{x})\nassert_equal(make().y,{y})',
      f'let p:=make()\nassert_equal(p.x,{x})\nassert_equal(p.y,{y})',
      f'assert_equal(forward().x,{x})\nassert_equal(forward().y,{y})',
      f'assert_equal(consume(make()),{x})',
      f'assert_equal(make().x,{x})\nassert_equal(make().y,{y})\nassert_equal(make().x,{x})',
      f'assert_equal(branched(1).x,{x})\nassert_equal(branched(0).y,{y})'
    )
    return f'''struct Pair{{x:{a},y:{b}}}
fn make()->Pair{{let p:=Pair{{x:{x},y:{y}}};ret p}}
fn forward()->Pair{{ret make()}}
fn consume(p:Pair)->{a}{{ret p.x}}
fn branched(k:i32)->Pair{{if k==1{{ret make()}}else{{ret make()}}}}
pub fn main()->i32{{{ways[v]}\nret 0}}
'''

def process(cmd, data=None, env=None):
    p=subprocess.run([str(x) for x in cmd],input=data,env=env,capture_output=True,timeout=15)
    return p

def ensure(cond, detail):
    if not cond: raise AssertionError(detail)

def exercise():
    passed=0; negative=0; replayed=0
    with tempfile.TemporaryDirectory(prefix='kru-r128-') as tmp:
        d=Path(tmp)
        # 4 type pairs × 6 call/control-flow shapes × 4 different extremes.
        for idx,(a,b,v,iteration) in enumerate(itertools.product(TYPES,TYPES,range(6),range(4))):
            source=d/'test.kru'; fast=d/'fast.elf'; linked=d/'linked.elf'; replay=d/'replay.elf'
            source.write_text(program(a,b,v,iteration))
            for kind,out in [('fast-build',fast),('build',linked)]:
                p=process([KRU,kind,source,out],env={'PATH':'/nonexistent'})
                ensure(p.returncode==0,(idx,kind,p.stderr.decode(),source.read_text()))
                r=process([out]);ensure((r.returncode,r.stdout,r.stderr)==(0,b'',b''),(idx,kind,r.returncode,r.stderr))
            passed+=1
            if iteration==0:
                # Independent HIR->SSA->MIR->ELF replay must equal the fused image.
                p=process([SOURCE,'--typed'],source.read_bytes());ensure(p.returncode==0,(idx,'HIR',p.stderr))
                h=p.stdout;ensure(h[:8]==b'KRHIR062',(idx,'HIR magic',h[:8]))
                p=process([SSA],h);ensure(p.returncode==0,(idx,'SSA',p.stderr))
                s=p.stdout;ensure(s[:8]==b'KRSSA062',(idx,'SSA magic',s[:8]))
                p=process([SSA],s);ensure(p.returncode==0,(idx,'lower',p.stderr))
                m=p.stdout;ensure(m[:8]==b'KRMACH62',(idx,'Machine magic',m[:8]))
                # Native machine records must contain real pair call and pair
                # return opcodes, not an untyped scalar encoding.
                mf,mn=struct.unpack_from('<II',m,8)
                instr=m[16+mf*8:16+mf*8+mn*8]
                ops=instr[::8]
                ensure(39 in ops and 38 in ops,(idx,'CALL2/RET2 missing in Machine IR'))
                p=process([MACHINE],m);ensure(p.returncode==0,(idx,'ELF',p.stderr))
                replay.write_bytes(p.stdout);ensure(replay.read_bytes()==fast.read_bytes(),(idx,'binary mismatch'))
                replay.chmod(0o755)
                r=process([replay]);ensure(r.returncode==0,(idx,'replay execution',r.returncode,r.stderr))
                replayed+=1
        # R129 supersedes the four mixed-width rejection probes with executable cases.
        # Nominal mismatch on returned values must not become layout coercion.
        source=d/'nominal.kru';source.write_text('''struct P{x:i64,y:u64}
struct Q{x:i64,y:u64}
fn make()->P{let q:=Q{x:1i64,y:2u64};ret q}
pub fn main()->i32{ret 0}
''')
        p=process([KRU,'fast-build',source,d/'nominal.elf'],env={'PATH':'/nonexistent'})
        ensure(p.returncode!=0 and p.stderr,'nominal-mismatch accepted');negative+=1
        # Corrupt explicit HIR HIGHRESULT record destination or dependency. The
        # standalone SSA verifier must fail without publishing an SSA output.
        source=d/'valid.kru';source.write_text(program('i64','u64',0,0))
        p=process([SOURCE,'--typed'],source.read_bytes());ensure(p.returncode==0,'generate HIR')
        hir=p.stdout; fn, n=struct.unpack_from('<II',hir,8)
        hdr=16+8*fn
        high=next(i for i in range(n) if hir[hdr+i*8]==42)
        for baddr,byte in [(hdr+high*8+1,0), (hdr+high*8+2,254), (hdr+high*8,40)]:
            mutated=bytearray(hir);mutated[baddr]=byte
            p=process([SSA],mutated)
            ensure(p.returncode!=0 and p.stdout==b'',('malformed HIR accepted',baddr,p.returncode,p.stderr))
            negative+=1
        # Tamper a saved canonical SSA stream as well; it must be verified on replay.
        p=process([SSA],hir);ensure(p.returncode==0,'generate SSA')
        ssa=p.stdout
        pos=ssa.find(b'KRHIR062');ensure(pos>0,'embedded HIR absent')
        mutated=bytearray(ssa);mutated[pos+hdr+high*8+1]=0
        p=process([SSA],mutated)
        ensure(p.returncode!=0 and p.stdout==b'',('forged SSA accepted',p.returncode,p.stderr))
        negative+=1
    print(f'R128 PASS: {passed}/96 executable fast+linked cases, {replayed}/24 independent typed SSA byte-identical replays, {negative} fail-closed negative cases')

if __name__=='__main__':exercise()
