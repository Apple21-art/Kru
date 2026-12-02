#!/usr/bin/env python3
"""R268: strict native nominal-call composition, direct constructors, and
field projections, with mature cross-checks, oracle results, and fail-closed
negative/mutation tests. Still no multi-field aggregate return or FFI ABI."""
from pathlib import Path
import random
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
COUNT=0

def ck(ok, info):
    global COUNT
    if not ok:
        raise AssertionError(info)
    COUNT+=1

def compile_(mode,src,out,*flags):
    out.unlink(missing_ok=True)
    p=subprocess.run([str(KRU),mode,str(src),str(out),*flags],cwd=ROOT,
                     capture_output=True,input=b'',timeout=15)
    ck(p.returncode >= 0,('compiler signal',mode,p.returncode,p.stderr[-200:]))
    ck((p.returncode==0)==out.is_file(),('partial output',mode,p.returncode,p.stderr[-200:]))
    return p

def run(out):
    p=subprocess.run([str(out)],capture_output=True,input=b'',timeout=10)
    ck(p.returncode >= 0,('executable signal',p.returncode,p.stderr[-200:]))
    return p.returncode,p.stdout

def valid(d,name,source,expected,stdout=b'',diff=True,staged=False):
    src=d/'case.kru';out=d/'case.elf'
    src.write_text(source+'\n')
    r=compile_('ssa-wide-native',src,out)
    ck(r.returncode==0,('strict reject',name,r.stderr[-200:]))
    observed=run(out)
    ck(observed==(expected,stdout),('oracle',name,observed,(expected,stdout)))
    baseline=out.read_bytes()
    r=compile_('ssa-wide-native',src,out,'--baseline')
    ck(r.returncode==0,('baseline reject',name,r.stderr[-200:]))
    ck(run(out)==observed,('baseline mismatch',name))
    if diff:
        r=compile_('build',src,out)
        ck(r.returncode==0,('mature reject',name,r.stderr[-200:]))
        ck(run(out)==observed,('mature mismatch',name))
    if staged:
        steps=[('emit-ssa-machine',src,d/'stage.krmach'),
               ('emit-ir32',d/'stage.krmach',d/'stage.ir32'),
               ('wide-native',d/'stage.ir32',d/'stage.elf')]
        for mode,inp,result in steps:
            result.unlink(missing_ok=True)
            p=subprocess.run([str(KRU),mode,str(inp),str(result)],cwd=ROOT,
                             capture_output=True,input=b'',timeout=15)
            ck(p.returncode==0 and result.exists(),('staged error',name,mode,p.stderr[-200:]))
        ck((d/'stage.elf').read_bytes()==baseline,('staged byte mismatch',name))
        ck(run(d/'stage.elf')==observed,('staged runtime mismatch',name))

def invalid(d,name,source,parity=False):
    src=d/'case.kru';out=d/'case.elf';src.write_text(source+'\n')
    if parity:
        ck(compile_('build',src,out).returncode==0,('mature parity witness',name))
    for flags in [(),('--baseline',)]:
        ck(compile_('ssa-wide-native',src,out,*flags).returncode!=0,('invalid accepted',name,flags))

P='struct P{x:i32}\n'
Q='struct Q{x:i32}\n'

def main():
    rng=random.Random(268)
    with tempfile.TemporaryDirectory(prefix='kru-r268-') as temp:
        d=Path(temp)
        cases=[
            ('nested_argument',P+'fn mk(n:i32)->P{let p:=P{x:n+2};ret p;}'
              +'fn double(p:P)->i32{ret p.x*2;}fn main()->i32{ret double(mk(5));}',14),
            ('direct_constructor',P+'fn mk(n:i32)->P{ret P{x:n*2};}'
              +'fn main()->i32{let p:=mk(7);ret p.x;}',14),
            ('direct_field',P+'fn mk(n:i32)->P{let p:=P{x:n+2};ret p;}'
              +'fn main()->i32{ret mk(5).x*2;}',14),
            ('multiple_nominal_args',P+'fn mk(n:i32)->P{let p:=P{x:n};ret p;}'
              +'fn sum(a:P,b:P,c:i32)->i32{ret a.x+b.x+c;}'
              +'fn main()->i32{ret sum(mk(5),mk(6),7);}',18),
            ('recursively_returned',P+'fn mk(n:i32)->P{if(n<=0){ret P{x:21};}ret mk(n-1);}'
              +'fn dbl(p:P)->i32{ret p.x*2;}fn main()->i32{ret dbl(mk(6));}',42),
            ('boolean_field','struct B{ok:bool}\nfn mk()->B{let p:=B{ok:true};ret p;}'
              +'fn main()->i32{if(mk().ok){ret 17;}ret 0;}',17),
            ('i64_field','struct P{x:i64}\nfn mk()->P{ret P{x:9223372036854775807};}'
              +'fn main()->i32{if(mk().x>0){ret 31;}ret 0;}',31),
            ('f64_field','struct P{x:f64}\nfn mk()->P{ret P{x:float64(9)};}'
              +'fn main()->i32{if(mk().x>float64(8)){ret 37;}ret 0;}',37),
            ('constructor_effect',P+'fn mk()->P{putc(65);ret P{x:9};}'
              +'fn main()->i32{ret mk().x;}',9,b'A'),
            ('different_types',P+Q+'fn mk()->P{ret P{x:6};}'
              +'fn other()->Q{ret Q{x:4};}'
              +'fn m(p:P,q:Q)->i32{ret p.x-q.x;}'
              +'fn main()->i32{ret m(mk(),other());}',2),
        ]
        for name,source,expected,*out in cases:
            valid(d,name,source,expected,out[0] if out else b'',staged=name in (
                  'nested_argument','direct_constructor','direct_field','f64_field'))
        for i in range(130):
            n=rng.randrange(0,80); k=rng.randrange(1,90)
            mode=i%4
            if mode==0:
                src=P+f'fn mk(n:i32)->P{{ret P{{x:n+{k}}};}}'
                src+=f'fn mul(p:P)->i32{{ret p.x*2;}}fn main()->i32{{ret mul(mk({n}));}}'
                expected=(n+k)*2
            elif mode==1:
                src=P+f'fn mk(n:i32)->P{{let p:=P{{x:n+{k}}};ret p;}}'
                src+=f'fn main()->i32{{ret mk({n}).x;}}'
                expected=n+k
            elif mode==2:
                src=P+f'fn mk(n:i32)->P{{ret P{{x:n+{k}}};}}'
                src+=f'fn use(p:P,n:i32)->i32{{ret p.x+n;}}'
                src+=f'fn main()->i32{{ret use(mk({n}),{k});}}'
                expected=n+2*k
            else:
                src=P+f'fn mk(n:i32)->P{{if(n<=0){{ret P{{x:{k}}};}}ret mk(n-1);}}'
                src+=f'fn main()->i32{{ret mk({n}).x;}}'
                expected=k
            valid(d,f'generated_{i}',src,expected%256,staged=i%30==0)
        bad={
            'cross_nominal':P+Q+'fn mk()->P{ret P{x:4};}'
                +'fn mul(q:Q)->i32{ret q.x;}fn main()->i32{ret mul(mk());}',
            'nominal_as_scalar':P+'fn mk()->P{ret P{x:4};}'
                +'fn mul(n:i32)->i32{ret n;}fn main()->i32{ret mul(mk());}',
            'missing_field':P+'fn mk()->P{ret P{x:4};}fn main()->i32{ret mk();}',
            'wrong_field':P+'fn mk()->P{ret P{x:4};}fn main()->i32{ret mk().y;}',
            'wrong_constructor_type':P+Q+'fn mk()->P{ret Q{x:4};}fn main()->i32{ret 0;}',
            'wrong_constructor_field':P+'fn mk()->P{ret P{z:4};}fn main()->i32{ret 0;}',
            'wrong_constructor_value':P+'fn mk()->P{ret P{x:float64(4)};}'
                +'fn main()->i32{ret 0;}',
            'missing_constructor_field':P+'fn mk()->P{ret P{};}fn main()->i32{ret 0;}',
            'multi_return':'struct P{x:i32,y:i32}\n'
                +'fn mk()->P{let p:=P{x:5,y:9};ret p;}'
                +'fn main()->i32{let p:=mk();ret p.x+p.y;}',
            'incomplete_nominal_call':P+'fn mk()->P{ret P{x:4};}'
                +'fn main()->i32{ret mk().;}',
            'nonfunction_identifier':P+'fn add(p:P)->i32{ret p.x;}'
                +'fn main()->i32{ret add(not_here(5));}',
        }
        for name,src in bad.items():
            invalid(d,name,src,parity=name=='multi_return')
        seed=P+'fn mk(n:i32)->P{ret P{x:n+2};}fn double(p:P)->i32{ret p.x*2;}'
        seed+='fn main()->i32{ret double(mk(5));}'
        choices=b'{};,:()xyzP0123456789.[]+' 
        for i in range(256):
            source=bytearray(seed.encode())
            for _ in range(i%4+1):
                j=rng.randrange(len(source));source[j]=rng.choice(choices)
            (d/'case.kru').write_bytes(source)
            compile_('ssa-wide-native',d/'case.kru',d/'case.elf')
    print('R268 NOMINAL COMPOSITION PASS:',COUNT,'assertions; 140 valid programs, 11 rejects, 256 mutations')

if __name__=='__main__':main()
