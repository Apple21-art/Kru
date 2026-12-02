#!/usr/bin/env python3
"""R254 strict SSA -> typed IR32 -> native ELF IEEE migration checks.

Python is test harness only. Compiler and resulting ELFs are native assembly.
Differential success checks compare exit/stdout/stderr. Invalid conversions
compare status and stdout; mature backend prints no diagnostics, whereas
strict IR32 reuses the R252 shared checked-integer trap message.
"""
from pathlib import Path
import os, subprocess, tempfile, struct, random, sys
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'

def run(*args, timeout=12):
    return subprocess.run([str(x) for x in args],cwd=ROOT,input=b'',capture_output=True,timeout=timeout)

def source_case(d, name, source, expected=None, trap=False, replay=False):
    f=d/(name+'.kru');f.write_text(source)
    old=d/(name+'.mature.elf');new=d/(name+'.wide.elf')
    a=run(KRU,'build',f,old);b=run(KRU,'ssa-wide-native',f,new)
    assert a.returncode==0 and old.is_file(),(name,'mature rejection',a.stderr[-500:])
    assert b.returncode==0 and new.is_file(),(name,'strict wide rejection',b.stderr[-500:])
    m=run(old,timeout=3);w=run(new,timeout=3)
    if trap:
        assert m.returncode==w.returncode==101 and m.stdout==w.stdout==b'',(name,'trap',m,w)
    else:
        assert (m.returncode,m.stdout,m.stderr)==(w.returncode,w.stdout,w.stderr),(name,'mismatch',m,w)
    if expected is not None:
        assert w.returncode==expected,(name,'oracle',expected,w.returncode)
    if replay:
        machine=d/(name+'.machine');packet=d/(name+'.krir32');again=d/(name+'.replay.elf')
        for argv in ((KRU,'emit-ssa-machine',f,machine),(KRU,'emit-ir32',machine,packet),(KRU,'wide-native',packet,again)):
            z=run(*argv);assert z.returncode==0,(name,'stage',z.stderr[-500:])
        assert new.read_bytes()==again.read_bytes(),(name,'staged replay differs')
    return 1

def packet_for(d, name, source):
    f=d/(name+'.kru');p=d/(name+'.krir32');m=d/(name+'.machine')
    f.write_text(source)
    for argv in ((KRU,'emit-ssa-machine',f,m),(KRU,'emit-ir32',m,p)):
        c=run(*argv);assert c.returncode==0,(name,c.stderr[-200:])
    return p.read_bytes()

def main():
    cases=0; malformed=0; replays=0
    with tempfile.TemporaryDirectory(prefix='kru-r254-migration-') as t:
        d=Path(t)
        ieee_fixtures=sorted((ROOT/'tests/r208').glob('ieee_?.kru'))
        assert len(ieee_fixtures)==8,('missing inherited IEEE fixtures',len(ieee_fixtures))
        for f in ieee_fixtures:
            cases+=source_case(d,'ieee_'+f.stem,f.read_text(),208,replay=(f.stem=='ieee_0'))
        for filename,expected in [('tests/r208/totalorder_cse.kru',208),('tests/r208/fpenv.kru',208),('tests/r218/sqrt_rounding.kru',88)]:
            cases+=source_case(d,Path(filename).stem,(ROOT/filename).read_text(),expected,replay=True)
        for mode in range(4):
            code=f'fn main()->i32 {{let old:i32=fpsetround({mode});let now:i32=fpgetround();let restore:i32=fpsetround(old);ret now+restore;}}\n'
            cases+=source_case(d,'round'+str(mode),code,2*mode,replay=(mode==3))
        for mode in (-1,4,9,2147483647):
            cases+=source_case(d,'round_bad'+str(mode),f'fn main()->i32 {{ret fpsetround({mode});}}\n',trap=True)
        vals=[0,1,2,3,10,100,255,65535,1048576,2147483647,2147483648,4294967295,9007199254740992]
        for val in vals:
            for neg in (False,True):
                x=('-' if neg else '')+str(val)
                code=f'fn roundtrip(x:i64)->i64 {{let f:f64=float64i64(x);ret trunci64(f);}}\nfn main()->i32 {{if roundtrip({x})=={x} {{ret 81;}} ret 0;}}\n'
                cases+=source_case(d,f'signed_{"neg" if neg else "pos"}_{val}',code,81,replay=val==0 and not neg)
        cases+=source_case(d,'signed_min','fn main()->i32 {let b:u64=14114281232179134464;let x:f64=f64bits(b);let min:i64=-9223372036854775808;ret trunci64(x)==min;}\n',1)
        for idx, (bits,value) in enumerate([(4611235658464650854,1),(13834607695319426662,-1)]):
            cases+=source_case(d,f'trunc_fraction_{idx}',f'fn main()->i32 {{let b:u64={bits};ret trunci64(f64bits(b))=={value};}}\n',1)
        for bits in [9218868437227405312,18442240474082181120,9221120237041090560,4890909195324358656,14114281232179134466,9094988921128908188]:
            cases+=source_case(d,'signed_trap_'+str(bits),f'fn main()->i32 {{let b:u64={bits};let y:i64=trunci64(f64bits(b));ret 0;}}\n',trap=True)
        unsigned=[0,1,2,3,17,100,255,65535,4294967295,9007199254740992,9007199254740994,9223372036854775808,9223372036854777856,18446744073709547520,18446744073709549568]
        for v in unsigned:
            code=f'fn conv(u:u64)->u64 {{ret truncu64(float64u64(u));}}\nfn main()->i32 {{if conv({v})=={v} {{ret 1;}} ret 0;}}\n'
            cases+=source_case(d,'unsigned_roundtrip_'+str(v),code,1,replay=v in (0,9223372036854775808))
        for idx,(u,bits) in enumerate([(0,0),(1,4607182418800017408),(2,4611686018427387904),(9223372036854775808,4890909195324358656),(18446744073709551615,4895412794951729152)]):
            cases+=source_case(d,f'unsigned_bits_{idx}',f'fn main()->i32 {{let u:u64={u};ret bits64(float64u64(u))=={bits};}}\n',1)
        for idx,(bits,u) in enumerate([(0,0),(9223372036854775808,0),(4607182418800017408,1),(4609434218613702656,1),(4890909195324358656,9223372036854775808),(4895412794951729151,18446744073709549568)]):
            cases+=source_case(d,f'unsigned_trunc_{idx}',f'fn main()->i32 {{let b:u64={bits};ret truncu64(f64bits(b))=={u};}}\n',1)
        for bits in [4895412794951729152,9218868437227405312,9221120237041090560,18442240474082181120,13830554455654793216,13826050856027422720]:
            cases+=source_case(d,'unsigned_trap_'+str(bits),f'fn main()->i32 {{let b:u64={bits};let y:u64=truncu64(f64bits(b));ret 0;}}\n',trap=True)
        # Reject malformed typed IR32 op operands before publication. The
        # native verifier must not silently ignore unused b/imm fields.
        fixtures={
          90:'fn main()->i32 {ret bits64(nextup64(f64bits(1)))==2;}\n',
          91:'fn main()->i32 {ret bits64(nextdown64(f64bits(1)))==0;}\n',
          92:'fn main()->i32 {ret totalorder64(f64bits(0),f64bits(1));}\n',
          93:'fn main()->i32 {ret isnormal64(f64bits(4607182418800017408));}\n',
          94:'fn main()->i32 {ret issubnormal64(f64bits(1));}\n',
          95:'fn main()->i32 {ret iszero64(f64bits(0));}\n',
          98:'fn main()->i32 {ret fpgetround();}\n',
          99:'fn main()->i32 {ret fpsetround(1);}\n',
          100:'fn main()->i32 {ret fpflags();}\n',
          101:'fn main()->i32 {ret fpclearflags();}\n',
          55:'fn main()->i32 {ret bits64(f64bits(1))==1;}\n',
          76:'fn main()->i32 {ret bits64(float64i64(1))==4607182418800017408;}\n',
          77:'fn main()->i32 {return trunci64(float64(1))==1;}\n'.replace('return','ret'),
          78:'fn main()->i32 {return bits64(float64u64(1))==4607182418800017408;}\n'.replace('return','ret'),
          79:'fn main()->i32 {return truncu64(f64bits(0))==0;}\n'.replace('return','ret'),
        }
        bad=d/'malformed.krir32';out=d/'malformed.elf'
        for op,src in fixtures.items():
            data=packet_for(d,f'fixture_{op}',src)
            f,n=struct.unpack_from('<II',data,8);start=16+16*f
            indices=[i for i in range(n) if data[start+i*20]==op]
            assert indices,(op,'opcode unexpectedly optimized away')
            base=start+indices[0]*20
            for field,value in ((16,0xcccccccc),(4,0xffffffff),(12,0xffffffff)):
                b=bytearray(data);struct.pack_into('<I',b,base+field,value)
                bad.write_bytes(b);out.unlink(missing_ok=True)
                p=run(KRU,'wide-native',bad,out)
                assert p.returncode>0 and not out.exists(),(op,field,'malformed packet accepted',p.returncode,p.stderr[-100:])
                malformed+=1
        print('R254 IEEE MIGRATION PASS:',cases,'source differentials,',malformed,'malformed packet rejects')
if __name__=='__main__': main()
