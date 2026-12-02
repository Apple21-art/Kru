#!/usr/bin/env python3
"""R281: independently verify that primary 64-bit CALL results survive store.

This is an offline, process-execution semantic regression, not a production
runtime dependency and not an assertion of general SSA/ABI parity.
"""
from pathlib import Path
import random
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/'.kru-current/kru'
MODES=('wide-native','ssa-pair-native','ssa-dce-native','ssa-edge-native')
COUNT=0

def check(condition,note):
    global COUNT
    COUNT+=1
    if not condition:
        raise AssertionError(note)

def proc(args,timeout=9):
    return subprocess.run([str(x) for x in args],cwd=ROOT,capture_output=True,timeout=timeout)

def case(tmp,name,program,expected,modes=MODES):
    src=tmp/'test.kru';src.write_text(program+'\n')
    canonical=None
    for mode in modes:
        out=tmp/'result.elf';out.unlink(missing_ok=True)
        r=proc((CLI,mode,src,out))
        check(r.returncode>=0,(name,mode,'compiler signal',r.returncode))
        check(r.returncode==0 and out.is_file(),(name,mode,'compiler failure',r.stderr[-400:]))
        if mode=='ssa-edge-native':
            check(r.stdout.startswith(b'KSED280!'),(name,'edge protocol changed'))
        else:
            check(not r.stdout,(name,mode,'unexpected stdout'))
        observed=proc((out,))
        check(observed.returncode==expected,(name,mode,'wrong result',observed.returncode,expected))
        check(observed.stdout==b'',(name,mode,'unexpected output'))
        data=out.read_bytes()
        if mode=='wide-native':canonical=data
        if mode in ('ssa-pair-native','ssa-edge-native'):
            check(data==canonical,(name,mode,'unexpected ELF divergence'))
        # Verify that ISA baseline selection is semantically equivalent.
        if mode=='wide-native':
            out.unlink()
            r=proc((CLI,mode,src,out,'--baseline'))
            check(r.returncode==0,(name,'baseline compile failed',r.stderr[-250:]))
            observed=proc((out,))
            check(observed.returncode==expected,(name,'baseline incorrect',observed.returncode))

def main():
    rng=random.Random(281)
    with tempfile.TemporaryDirectory(prefix='kru-r281-call-width-') as directory:
        tmp=Path(directory)
        # The original pre-R281 failure needed neither a branch nor SSA.
        for value in (0,1,7,8,24,99,200):
            body=(f'struct Pair{{x:f64,y:i32}}\n'
                  f'fn make()->Pair{{ret Pair{{x:float64({value}),y:7}};}}\n'
                  f'fn main()->i32{{let p:=make();ret p.y+(p.x==float64({value}));}}')
            case(tmp,('direct-f64',value),body,8)
        # f64 primary result through one-arm joins, false arms and backedges.
        for n in (-1,0,1,2,4):
            for before,after in ((4,8),(12,3),(3,40)):
                effective=after if n>0 else before
                body=(f'struct Pair{{x:f64,y:i32}}\n'
                      f'fn make(n:i32)->Pair{{var x:f64=float64({before});'
                      f'if n>0{{x=float64({after});}}ret Pair{{x:x,y:7}};}}\n'
                      f'fn main()->i32{{let p:=make({n});ret p.y+(p.x==float64({effective}));}}')
                case(tmp,('if-f64',n,before,after),body,8)
        for loops in (0,1,2,5):
            expected=8 if loops else 4
            body=(f'struct Pair{{x:f64,y:i32}}\n'
                  f'fn make(n:i32)->Pair{{var x:f64=float64(4);var i:i32=0;'
                  f'while i<n{{x=float64(8);i=i+1;}}ret Pair{{x:x,y:7}};}}\n'
                  f'fn main()->i32{{let p:=make({loops});ret p.y+(p.x==float64({expected}));}}')
            case(tmp,('while-f64',loops),body,8)
        # Through a forwarding wrapper and a two-way join.
        for n in (-3,0,2,9):
            expected=9 if n>0 else 4
            body=(f'struct Pair{{x:f64,y:i32}}\n'
                  f'fn source(n:i32)->Pair{{var x:f64=float64(4);'
                  f'if n>0{{x=float64(9);}}else{{x=float64(4);}}ret Pair{{x:x,y:7}};}}\n'
                  f'fn forward(n:i32)->Pair{{ret source(n);}}\n'
                  f'fn main()->i32{{let p:=forward({n});ret p.y+(p.x==float64({expected}));}}')
            case(tmp,('forward-f64',n),body,8)
        # A secondary f64 result and two f64s are independent of the
        # primary RAX truncation, but required for ABI compatibility.
        case(tmp,'both-f64',
             'struct P{x:f64,y:f64}\nfn f()->P{ret P{x:float64(8),y:float64(9)};}\n'
             'fn main()->i32{let p:=f();ret (p.x==float64(8))+(p.y==float64(9));}',2)
        case(tmp,'f64-second',
             'struct P{x:i32,y:f64}\nfn f()->P{ret P{x:7,y:float64(9)};}\n'
             'fn main()->i32{let p:=f();ret p.x+(p.y==float64(9));}',8)
        # Test 64-bit high halves, which old 32-bit stores discarded.
        case(tmp,'u64-primary',
             'struct P{x:u64,y:i32}\nfn f()->P{ret P{x:18446744073709551615,y:7};}\n'
             'fn main()->i32{let p:=f();ret p.y+(p.x>0);}',8)
        case(tmp,'i64-primary',
             'struct P{x:i64,y:i32}\nfn f()->P{ret P{x:9223372036854775807,y:7};}\n'
             'fn main()->i32{let p:=f();ret p.y+(p.x>0);}',8)
        case(tmp,'u64-then-f64',
             'struct P{x:u64,y:f64}\nfn f()->P{ret P{x:18446744073709551615,y:float64(9)};}\n'
             'fn main()->i32{let p:=f();ret (p.x>0)+(p.y==float64(9));}',2)
        for i in range(80):
            before=rng.randrange(0,200)
            after=rng.randrange(0,200)
            arg=rng.randrange(-12,13)
            chosen=after if arg>0 else before
            body=(f'struct P{{x:f64,y:i32}}\n'
                  f'fn f(n:i32)->P{{var v:f64=float64({before});'
                  f'if n>0{{v=float64({after});}}ret P{{x:v,y:7}};}}\n'
                  f'fn main()->i32{{let p:=f({arg});ret p.y+(p.x==float64({chosen}));}}')
            case(tmp,('random-branch',i),body,8)
        # Single-result calls are also affected, and are not required to
        # travel through the pair-SSA proof path.
        scalar=(
            ('scalar-f64','fn g(n:i32)->f64{ret float64(n);}\n'
             'fn main()->i32{ret g(8)==float64(8);}',1),
            ('scalar-u64','fn g(n:i32)->u64{ret bits64(float64(n));}\n'
             'fn main()->i32{ret g(8)==bits64(float64(8));}',1),
            ('scalar-i64','fn g(n:i32)->i64{ret 9223372036854775807;}\n'
             'fn main()->i32{ret g(8)==9223372036854775807;}',1),
        )
        for name,program,expected in scalar:
            case(tmp,name,program,expected,modes=('wide-native',))
    print('R281 call-result type-width semantic regression:',COUNT,'checks passed')

if __name__=='__main__':main()
