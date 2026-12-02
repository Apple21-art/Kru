#!/usr/bin/env python3
"""R129 developer oracle: 32/64-bit pair returns through first-party native builds."""
from pathlib import Path
import itertools, subprocess, tempfile, struct

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
SOURCE=ROOT/'compiler/prebuilt/kru-source37.elf'
SSA=ROOT/'compiler/prebuilt/kru-ssa37.elf'
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
TYPES=('i32','u32','i64','u64')
VALUES={
 'i32':('-2147483647i32','2147483647i32','-1i32','0i32'),
 'u32':('4294967295u32','2147483648u32','0u32','3700000001u32'),
 'i64':('-9223372036854775807i64','9223372036854775807i64','-1i64','0i64'),
 'u64':('18446744073709551615u64','9223372036854775808u64','0u64','4294967297u64')}
SHAPES=(
 'let p:=make();assert_equal(p.x,{x});assert_equal(p.y,{y})',
 'assert_equal(make().x,{x});assert_equal(make().y,{y})',
 'let p:=forward();assert_equal(p.x,{x});assert_equal(p.y,{y})',
 'assert_equal(consume(make()),{x})',
 'assert_equal(branched(1).x,{x});assert_equal(branched(0).y,{y})',
 'let p:=make();let q:=p;assert_equal(q.x,{x});assert_equal(q.y,{y})')

def program(a,b,k,n):
    x=VALUES[a][n];y=VALUES[b][(n+1)%4]
    return (f'struct Pair{{x:{a},y:{b}}}\n'
      f'fn make()->Pair{{let p:=Pair{{x:{x},y:{y}}};ret p}}\n'
      'fn forward()->Pair{ret make()}\n'
      f'fn consume(p:Pair)->{a}{{ret p.x}}\n'
      'fn branched(k:i32)->Pair{if k==1{ret make()}else{ret make()}}\n'
      f'pub fn main()->i32{{{SHAPES[k].format(x=x,y=y)};ret 0}}\n')

def run(argv, input=None):
    return subprocess.run([str(x) for x in argv],input=input,capture_output=True,timeout=10,env={'PATH':'/nonexistent'})

def ok(result, context):
    assert result.returncode==0, (context,result.returncode,result.stderr)

def exercise():
    count=0;replay=0;neg=0
    with tempfile.TemporaryDirectory(prefix='kru-r129-') as tmp:
        d=Path(tmp)
        for a,b,k,n in itertools.product(TYPES,TYPES,range(6),range(4)):
            source=d/'test.kru';fast=d/'fast.elf';linked=d/'linked.elf';rep=d/'replay.elf'
            source.write_text(program(a,b,k,n))
            for command,out in [('fast-build',fast),('build',linked)]:
                ok(run([KRU,command,source,out]),(a,b,k,n,command,source.read_text()))
                p=run([out]);ok(p,(a,b,k,n,'execution',command,p.stderr))
                assert not p.stdout and not p.stderr,(a,b,k,n,command,'unexpected output')
            count+=1
            if n==0:
                p=run([SOURCE,'--typed'],source.read_bytes());ok(p,(a,b,k,'HIR'));hir=p.stdout
                pair=not (a in ('i32','u32') and b in ('i32','u32'))
                assert hir[:8]==(b'KRHIR062' if pair else b'KRHIR059')
                p=run([SSA],hir);ok(p,(a,b,k,'SSA'));ssa=p.stdout
                assert ssa[:8]==(b'KRSSA062' if pair else b'KRSSA059')
                p=run([SSA],ssa);ok(p,(a,b,k,'MIR'));machine=p.stdout
                assert machine[:8]==(b'KRMACH62' if pair else b'KRMACH60')
                nf,ni=struct.unpack_from('<II',machine,8)
                inst=machine[16+nf*8:16+nf*8+ni*8]
                assert ((38 in inst[::8] and 39 in inst[::8]) if pair else (38 not in inst[::8] and 39 not in inst[::8])),(a,b,k,'unexpected return ABI')
                p=run([MACHINE],machine);ok(p,(a,b,k,'ELF'))
                rep.write_bytes(p.stdout);assert rep.read_bytes()==fast.read_bytes(),(a,b,k,'fused/replay mismatch')
                rep.chmod(0o755);ok(run([rep]),(a,b,k,'replay execute'))
                replay+=1
        # Verify the actual 32-bit variants are rejected when type witnesses are forged.
        source=d/'test.kru';source.write_text(program('i32','u64',0,0))
        p=run([SOURCE,'--typed'],source.read_bytes());ok(p,'HIR for forgery')
        p=run([SSA],p.stdout);ok(p,'SSA for forgery')
        p=run([SSA],p.stdout);ok(p,'MIR for forgery')
        base=p.stdout;nf,ni=struct.unpack_from('<II',base,8)
        assert base[16+8*nf+8*ni:][:8]==b'KRMTYP62'
        second=16+8*nf+8*ni+16+273*nf
        # Alter the high return type of make() from u64 to zero/u32/i64.
        for forged in (0,1,2,4):
            m=bytearray(base);m[second+1]=forged
            p=run([MACHINE],m)
            assert p.returncode!=0 and not p.stdout,('forged high ABI accepted',forged)
            neg+=1
        # Nominally distinct structs may not be returned by layout coincidence.
        source.write_text('''struct P{x:i32,y:u64}
struct Q{x:i32,y:u64}
fn make()->P{let q:=Q{x:-1i32,y:2u64};ret q}
pub fn main()->i32{ret 0}
''')
        sentinel=d/'sentinel';sentinel.write_bytes(b'untouched')
        p=run([KRU,'fast-build',source,sentinel])
        assert p.returncode!=0 and p.stderr and sentinel.read_bytes()==b'untouched'
        neg+=1
    print(f'R129 PASS: {count}/384 source cases fast+linked, {replay}/96 byte-identical SSA replays, {neg}/5 fail-closed negatives')

if __name__=='__main__':exercise()
