"""Public cast checks before/after frontend capacity replay."""
from pathlib import Path
from collections import Counter
import json
import subprocess
import tempfile
import struct

ROOT=Path(__file__).resolve().parents[2]
OLD,=(ROOT/'.kru-releases').glob('r309-*/kru')
BIN=ROOT/'kru'
COUNTS=Counter()

def run(args,data=None):
    return subprocess.run(args,input=data,capture_output=True,timeout=25)

def bounds(ty):
    bits=int(ty[1:])
    return (0,(1<<bits)-1) if ty[0]=='u' else (-(1<<(bits-1)),(1<<(bits-1))-1)

def main(w):
    src=w/'cast.kru';exe=w/'cast.elf'
    fixture=ROOT/'tests/r310/imported_checked_cast.kru'
    for mode in ('build','unified-build'):
        a=run([OLD,mode,fixture,exe])
        assert a.returncode==1 and b'type mismatch' in a.stderr and not exe.exists()
        b=run([BIN,mode,fixture,exe]);assert b.returncode==0,b.stderr
        hit=run([exe]);assert (hit.returncode,hit.stdout,hit.stderr)==(101,b'',b'kru: invalid integer operation\n');exe.unlink()
        COUNTS['r309_false_rejections_reproduced']+=1;COUNTS['original_overflow_traps']+=1
    # Cross all 16 type pairs using boundaries on both sides of the cast.
    for origin in ('i32','u32','i64','u64'):
        for target in ('i32','u32','i64','u64'):
            low,high=bounds(origin);tl,th=bounds(target)
            choices={low,high,max(low,tl),min(high,th),0,1,-1,tl-1,th+1,tl+1,th-1}
            prefix=f'fn convert(x:{origin})->{target}{{\n'+'assert_equal(x,x);\n'*80+f'ret cast<{target}>(x);}}\n'
            for value in sorted(x for x in choices if low<=x<=high):
                valid=tl<=value<=th
                expected=value if valid else 0
                src.write_text(prefix+f'pub fn main()->i32{{assert_equal(convert({value}{origin}),{expected}{target});ret 19;}}\n')
                if value==low:
                    legacy=run([ROOT/'compiler/prebuilt/kru-source37.elf','--typed'],src.read_bytes())
                    assert legacy.returncode==1 and b'compiler capacity' in legacy.stderr,(origin,target,legacy.stderr)
                    COUNTS['type_pairs_forcing_replay']+=1
                result=run([BIN,'build',src,exe]);assert result.returncode==0,(origin,target,value,result.stderr)
                execution=run([exe]);exe.unlink()
                assert (execution.returncode,execution.stdout,execution.stderr)==((19,b'',b'') if valid else (101,b'',b'kru: invalid integer operation\n')),(origin,target,value,execution)
                COUNTS['boundary_values_in_range' if valid else 'boundary_values_trapped']+=1
    # The overflow must only trap when execution takes the guarded branch.
    src.write_text('fn convert(x:u64, active:i32)->u32{\n'+'assert_equal(x,x);\n'*80+
                   'if active!=0{ret cast<u32>(x);}ret 19u32;}\n'
                   'pub fn main(n:i32)->i32{let y:=convert(4294967296u64,n-1);if y==19u32{ret 19;}ret 77;}')
    for mode in ('build','unified-build'):
        r=run([BIN,mode,src,exe]);assert r.returncode==0,r.stderr
        for args,status in (([],19),(['x'],101)):
            r=run([exe,*args]);assert (r.returncode,r.stdout,r.stderr)==(status,b'',b'' if status==19 else b'kru: invalid integer operation\n')
            COUNTS['guarded_branch_executions']+=1
        exe.unlink()
    hir=w/'checked.hir';r=run([BIN,'typed-hir',src,hir]);assert r.returncode==0,r
    image=hir.read_bytes();f,n=struct.unpack_from('<II',image,8);assert f==2
    records=[struct.unpack_from('<4BI',image,16+8*f+8*i) for i in range(n)]
    targets=[imm for op,d,a,b,imm in records if op==8]
    target=max(set(targets),key=targets.count)
    assert targets.count(target)==80 and any(op==7 and imm==target for op,d,a,b,imm in records)
    assert [rec[0] for rec in records[target:target+3]]==[1,1,17]
    COUNTS['shared_cast_assertion_trap_blocks']+=1
    return dict(COUNTS)

if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='kru-cast-replay-') as d:print(json.dumps(main(Path(d)),indent=2))
