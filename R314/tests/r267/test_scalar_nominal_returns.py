#!/usr/bin/env python3
"""R267 single-scalar-field nominal return ABI: source/mature oracles, strict
rejection, staging/replay, CPU fallback, deterministic fuzz and recursion.
This is NOT multi-field, FFI, packed-aggregate or general aggregate ABI parity.
"""
from pathlib import Path
import random,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
COUNT=0

def check(cond, info):
    global COUNT
    if not cond:raise AssertionError(info)
    COUNT+=1

def compile_(mode,src,elf, extra=()):
    elf.unlink(missing_ok=True)
    r=subprocess.run([str(KRU),mode,str(src),str(elf),*extra],cwd=ROOT,
                    capture_output=True,input=b'',timeout=18)
    check(r.returncode>=0, ('compiler crash',mode,r.returncode,r.stderr[-120:]))
    check((r.returncode==0)==elf.is_file(),('partial/missing ELF',mode,r.returncode,r.stderr[-120:]))
    return r

def run(elf):
    r=subprocess.run([str(elf)],capture_output=True,input=b'',timeout=10)
    check(r.returncode>=0,('runtime signal',r.returncode,r.stderr[-120:]))
    return r.returncode,r.stdout

def valid(d, title, source, expected, stdout=b'', diff=True, staged=False):
    src=d/'source.kru';elf=d/'new.elf'
    src.write_text(source+'\n')
    res=compile_('ssa-wide-native',src,elf)
    check(res.returncode==0,('strict rejected',title,res.stderr[-120:]))
    output=run(elf)
    check(output==(expected,stdout),('wrong executable',title,output,expected,stdout))
    new_bytes=elf.read_bytes()
    res=compile_('ssa-wide-native',src,elf,('--baseline',))
    check(res.returncode==0,('baseline rejected',title,res.stderr[-120:]))
    check(run(elf)==output,('baseline discrepancy',title))
    if diff:
        res=compile_('build',src,elf)
        check(res.returncode==0,('mature rejected',title,res.stderr[-120:]))
        check(run(elf)==output,('mature discrepancy',title))
    if staged:
        steps=[('emit-ssa-machine',src,d/'ssa.krmach'),
               ('emit-ir32',d/'ssa.krmach',d/'ir32.bin'),
               ('wide-native',d/'ir32.bin',d/'staged.elf')]
        for mode,input_file,output_file in steps:
            output_file.unlink(missing_ok=True)
            r=subprocess.run([str(KRU),mode,str(input_file),str(output_file)],
                             cwd=ROOT,input=b'',capture_output=True,timeout=18)
            check(r.returncode==0 and output_file.is_file(),('stage failed',title,mode,r.stderr[-120:]))
        check((d/'staged.elf').read_bytes()==new_bytes,('different staged ELF',title))
        check(run(d/'staged.elf')==output,('different staged execution',title))

def invalid(d,title,source, check_mature=False):
    src=d/'source.kru';elf=d/'invalid.elf'
    src.write_text(source+'\n')
    if check_mature:
        r=compile_('build',src,elf)
        check(r.returncode==0,('mature rejected an intended parity-gap witness',title,r.stderr[-120:]))
    for extra in ((),('--baseline',)):
        r=compile_('ssa-wide-native',src,elf,extra)
        check(r.returncode!=0,('invalid accepted',title,extra))

P='struct P{x:i32}\n'
Q='struct Q{x:i32}\n'

def main():
    rng=random.Random(267)
    with tempfile.TemporaryDirectory(prefix='kru-r267-') as tmp:
        d=Path(tmp)
        cases=[
            ('simple',P+'fn make()->P{let p:=P{x:7};ret p;}fn main()->i32{let q:=make();ret q.x;}',7),
            ('forward',P+'fn a(n:i32)->P{let p:=P{x:n+2};ret p;}fn b(n:i32)->P{ret a(n);}'
                       'fn main()->i32{let q:=b(11);ret q.x;}',13),
            ('recursive',P+'fn recurse(n:i32)->P{if(n<=0){let p:=P{x:19};ret p;}ret recurse(n-1);}'
                         'fn main()->i32{let q:=recurse(8);ret q.x;}',19),
            ('mutate_local',P+'fn mk()->P{var p:=P{x:5};p.x=23;ret p;}'
                             'fn main()->i32{let q:=mk();ret q.x;}',23),
            ('copy_after',P+'fn mk()->P{let p:=P{x:71};ret p;}'
                            'fn main()->i32{let p:=mk();let q:=p;ret q.x;}',71),
            ('different_nominals',P+Q+'fn mk()->P{let p:=P{x:41};ret p;}'
                                    'fn other()->Q{let q:=Q{x:13};ret q;}'
                                    'fn main()->i32{let p:=mk();let q:=other();ret p.x+q.x;}',54),
            ('bool','struct P{x:bool}\nfn f()->P{let q:=P{x:true};ret q;}'
                    'fn main()->i32{let p:=f();if(p.x){ret 67;}ret 0;}',67),
            ('u32','struct P{x:u32}\nfn f()->P{let q:=P{x:5};ret q;}'
                    'fn main()->i32{let p:=f();if(p.x==5){ret 41;}ret 0;}',41),
            ('f64','struct P{x:f64}\nfn f()->P{let q:=P{x:float64(13)};ret q;}'
                   'fn main()->i32{let p:=f();if(p.x>float64(12)){ret 49;}ret 0;}',49),
            ('large_i64','struct P{x:i64}\nfn f()->P{let q:=P{x:9223372036854775807};ret q;}'
                         'fn main()->i32{let p:=f();ret 22;}',22),
            ('large_u64','struct P{x:u64}\nfn f()->P{let q:=P{x:18446744073709551615};ret q;}'
                         'fn main()->i32{let p:=f();ret 26;}',26),
            ('side_effect',P+'fn f()->P{putc(65);let p:=P{x:73};ret p;}'
                           'fn main()->i32{let p:=f();ret p.x;}',73,b'A'),
        ]
        for case in cases:
            title,source,expected,*out=case
            valid(d,title,source,expected,out[0] if out else b'',staged=title in ('simple','forward','f64','large_u64'))
        for i in range(128):
            n=rng.randrange(0,200);add=rng.randrange(0,50)
            if i%4==0:
                src=P+f'fn mk(n:i32)->P{{let p:=P{{x:n+{add}}};ret p;}}'
                src+=f'fn main()->i32{{let q:=mk({n});ret q.x;}}'
            elif i%4==1:
                src=P+f'fn mk(n:i32)->P{{var p:=P{{x:n}};p.x=p.x+{add};ret p;}}'
                src+='fn main()->i32{let q:=mk(3);ret q.x;}'
                n=3
            elif i%4==2:
                src=P+f'fn mk(n:i32)->P{{let p:=P{{x:n+{add}}};ret p;}}'
                src+=f'fn f(n:i32)->P{{ret mk(n);}}fn main()->i32{{let q:=f({n});ret q.x;}}'
            else:
                src=P+f'fn mk(n:i32)->P{{if(n>0){{let p:=P{{x:n+{add}}};ret p;}}'
                src+=f'let p:=P{{x:{add}}};ret p;}}fn main()->i32{{let q:=mk({n});ret q.x;}}'
            valid(d,f'random{i}',src,((n+add) if i%4!=3 or n>0 else add)%256,staged=(i%32==0))
        rejects={
            'two-field return': 'struct P{x:i32,y:i32}\nfn f()->P{let p:=P{x:3,y:4};ret p;}'
                                'fn main()->i32{let p:=f();ret p.x+p.y;}',
            'mismatched nominal':P+Q+'fn f()->P{let p:=Q{x:3};ret p;}fn main()->i32{ret 0;}',
            'return scalar as nominal':P+'fn f()->P{ret 4;}fn main()->i32{ret 0;}',
            'missing nominal return':P+'fn f()->P{let p:=P{x:1};}fn main()->i32{ret 0;}',
            'main returns nominal':P+'fn main()->P{let p:=P{x:1};ret p;}',
            'nominal used as scalar return':P+'fn f()->P{let p:=P{x:7};ret p;}'
                                                'fn main()->i32{ret f();}',
            'nominal used in scalar binary':P+'fn f()->P{let p:=P{x:7};ret p;}'
                                                'fn main()->i32{ret f()+1;}',
            'nominal used as scalar param':P+'fn f()->P{let p:=P{x:7};ret p;}'
                                               'fn g(n:i32)->i32{ret n;}'
                                               'fn main()->i32{ret g(f());}',
            'nominal nested same callee':P+'fn f(n:i32)->P{let p:=P{x:n};ret p;}'
                                                 'fn main()->i32{let q:=f(f(2));ret q.x;}',
            'nominal call wrong return':P+Q+'fn f()->P{let p:=P{x:7};ret p;}'
                                              'fn g()->Q{ret f();}fn main()->i32{ret 0;}',
            'nominal call used by scalar returning f':P+'fn f()->P{let p:=P{x:7};ret p;}'
                                                          'fn g()->i32{ret f();}fn main()->i32{ret 0;}',
            'inline return mismatched nominal':P+Q+'fn f()->P{ret Q{x:7};}fn main()->i32{let p:=f();ret p.x;}',
            'field return instead nominal':P+'fn f()->P{let p:=P{x:7};ret p.x;}fn main()->i32{ret 0;}',
            'nonexistent nominal return':P+'fn f()->P{ret x;}fn main()->i32{ret 0;}',
            'zero-field nominal':'struct P{}fn f()->P{ret 0;}fn main()->i32{ret 0;}',
            'narrow u8 nominal':'struct P{x:u8}fn f()->P{let p:=P{x:5};ret p;}fn main()->i32{ret 0;}',
            'narrow u16 nominal':'struct P{x:u16}fn f()->P{let p:=P{x:5};ret p;}fn main()->i32{ret 0;}',
            'narrow i8 nominal':'struct P{x:i8}fn f()->P{let p:=P{x:5};ret p;}fn main()->i32{ret 0;}',
            'narrow i16 nominal':'struct P{x:i16}fn f()->P{let p:=P{x:5};ret p;}fn main()->i32{ret 0;}',
        }
        for k,v in rejects.items():invalid(d,k,v,check_mature=(k=='two-field return'))
        # mutation corpus intentionally also includes accepted programs;
        # each must either produce a complete executable or fail closed.
        seed=P+'fn mk()->P{let p:=P{x:7};ret p;}fn main()->i32{let q:=mk();ret q.x;}'
        for i in range(256):
            data=bytearray(seed.encode())
            for _ in range(1+i%4):
                j=rng.randrange(len(data));data[j]=rng.choice(b'{}:;()0123456789Pxyz')
            (d/'source.kru').write_bytes(data)
            compile_('ssa-wide-native',d/'source.kru',d/'invalid.elf')
    print(f'R267 SCALAR NOMINAL RETURNS PASS: {COUNT} assertions; 140 valid, 19 invalid, 256 mutations')

if __name__=='__main__': main()
