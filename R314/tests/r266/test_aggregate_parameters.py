#!/usr/bin/env python3
"""R266 internal by-value flat aggregate calls. Deterministic oracles + fail closed.
No external aggregate calling-convention parity is asserted.
"""
from pathlib import Path
import os, random, subprocess, tempfile
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
N=0

def check(value,detail):
 global N
 if not value: raise AssertionError(detail)
 N+=1

def compile_file(src,elf,mode='ssa-wide-native',extra=()):
 elf.unlink(missing_ok=True)
 cmd=[str(KRU),mode,str(src),str(elf),*extra]
 r=subprocess.run(cmd,cwd=ROOT,input=b'',capture_output=True,timeout=18)
 check(r.returncode>=0,('compiler signal',cmd,r.returncode,r.stderr[-300:]))
 check((r.returncode==0)==elf.exists(),('partial ELF',cmd,r.returncode,r.stderr[-300:]))
 return r

def execute(elf):
 r=subprocess.run([str(elf)],input=b'',capture_output=True,timeout=10)
 check(r.returncode>=0,('runtime signal',r.returncode,r.stderr[-300:]))
 return r.returncode,r.stdout

def verify(d,title,source,want,stdout=b'',differential=True,staged=False):
 src=d/'program.kru'; elf=d/'program.elf';src.write_text(source+'\n')
 check(compile_file(src,elf).returncode==0,('strict rejected',title))
 actual=execute(elf)
 check(actual==(want,stdout),('wrong result',title,actual,want,stdout))
 original=elf.read_bytes()
 check(compile_file(src,elf,extra=('--baseline',)).returncode==0,('baseline rejected',title))
 check(execute(elf)==actual,('baseline differs',title))
 if differential:
  check(compile_file(src,elf,mode='build').returncode==0,('mature rejected',title))
  check(execute(elf)==actual,('mature differs',title))
 if staged:
  m=d/'mid.bin';packet=d/'ir32.bin'; stagedelf=d/'staged.elf'
  for name,input,output in [('emit-ssa-machine',src,m),('emit-ir32',m,packet),('wide-native',packet,stagedelf)]:
   output.unlink(missing_ok=True)
   r=subprocess.run([str(KRU),name,str(input),str(output)],cwd=ROOT,input=b'',capture_output=True,timeout=16)
   check(r.returncode==0 and output.exists(),('stage failed',title,name,r.stderr[-300:]))
  check(stagedelf.read_bytes()==original,('staged ELF differs',title))
  check(execute(stagedelf)==actual,('staged result differs',title))

def reject(d,title,source):
 src=d/'invalid.kru';elf=d/'invalid.elf';src.write_text(source+'\n')
 for opt in ((),('--baseline',)):
  r=compile_file(src,elf,extra=opt)
  check(r.returncode!=0,('invalid accepted',title,opt))

P='struct P{x:i32,y:i32}\n'
Q='struct Q{z:i32}\n'

def main():
 rng=random.Random(266)
 with tempfile.TemporaryDirectory(prefix='kru-r266-') as temp:
  d=Path(temp)
  verify(d,'simple',P+'fn sum(p:P)->i32{ret p.x+p.y;}\nfn main()->i32{let p:=P{x:3,y:4};ret sum(p);}',7,staged=True)
  verify(d,'mixed',P+Q+'fn sum(x:i32,p:P,y:i32,q:Q)->i32{ret x+p.x+p.y+y+q.z;}\nfn main()->i32{let p:=P{x:3,y:4};let q:=Q{z:5};ret sum(1,p,2,q);}',15,staged=True)
  verify(d,'forward',P+'fn g(p:P)->i32{ret p.x*p.y;}\nfn f(p:P)->i32{ret g(p)+p.x;}\nfn main()->i32{let p:=P{x:3,y:4};ret f(p);}',15,staged=True)
  verify(d,'copied',P+'fn f(p:P)->i32{let q:=p;ret q.x+q.y;}\nfn main()->i32{let p:=P{x:3,y:4};ret f(p);}',7,staged=True)
  verify(d,'shadow',P+'fn f(p:P)->i32{let a:=P{x:3,y:5};ret p.x+a.y;}\nfn main()->i32{let p:=P{x:7,y:9};ret f(p);}',12)
  verify(d,'scalar-tail',P+'fn f(a:i32,p:P,b:i32)->i32{ret a+p.x+p.y+b;}\nfn main()->i32{let p:=P{x:3,y:4};ret f(6,p,7);}',20)
  verify(d,'sixteen', 'struct P{'+','.join(f'f{i}:i32' for i in range(16))+'}\nfn f(p:P)->i32{ret p.f0+p.f15;}\nfn main()->i32{let p:=P{'+','.join(f'f{i}:{i}' for i in reversed(range(16)))+'};ret f(p);}',15,staged=True)
  verify(d,'single', 'struct P{z:i32}\nfn f(p:P)->i32{ret p.z;}\nfn main()->i32{let p:=P{z:57};ret f(p);}',57)
  verify(d,'f64','struct P{x:f64,y:i32}\nfn f(p:P)->i32{if(p.x>float64(2)){ret p.y;}ret 0;}\nfn main()->i32{let p:=P{x:float64(3),y:17};ret f(p);}',17,differential=False,staged=True)
  verify(d,'bool','struct P{yes:bool,n:i32}\nfn f(p:P)->i32{if(p.yes){ret p.n;}ret 0;}\nfn main()->i32{let p:=P{yes:true,n:51};ret f(p);}',51,staged=True)
  # 16 total flattened slots, including one scalar before + one after 14 fields.
  verify(d,'mixed-capacity','struct P{'+','.join(f'f{i}:i32' for i in range(14))+'}\nfn f(a:i32,p:P,b:i32)->i32{ret a+p.f13+b;}\nfn main()->i32{let p:=P{'+','.join(f'f{i}:{i}' for i in range(14))+'};ret f(3,p,4);}',20)
  for i in range(100):
   a,b,c,digit=(rng.randrange(64) for _ in range(4))
   mode=i%4
   fields=[('x',a),('y',b)];rng.shuffle(fields)
   init=','.join(f'{k}:{v}' for k,v in fields)
   if mode==0:
    source=P+f'fn add(p:P)->i32{{ret p.x+p.y;}}\nfn main()->i32{{let p:=P{{{init}}};ret add(p);}}'
    want=a+b
   elif mode==1:
    source=P+f'fn add(n:i32,p:P)->i32{{ret n+p.x+p.y;}}\nfn main()->i32{{let p:=P{{{init}}};ret add({c},p);}}'
    want=a+b+c
   elif mode==2:
    source=P+f'fn inner(p:P)->i32{{returnstub}}'.replace('returnstub', 'ret p.x+p.y;')+f'\nfn outer(p:P)->i32{{ret inner(p)+{c};}}\nfn main()->i32{{let p:=P{{{init}}};ret outer(p);}}'
    want=a+b+c
   else:
    source=P+f'fn add(p:P,n:i32)->i32{{ret p.x+p.y+n;}}\nfn main()->i32{{let p:=P{{{init}}};let q:=p;ret add(q,{c});}}'
    want=a+b+c
   verify(d,f'random{i}',source,want,staged=(i%25==0))
  invalid={
   'wrong-nominal':P+Q+'fn f(p:P)->i32{ret p.x;}\nfn main()->i32{let q:=Q{z:2};ret f(q);}',
   'scalar-for-struct':P+'fn f(p:P)->i32{ret p.x;}\nfn main()->i32{ret f(3);}',
   'field-for-struct':P+'fn f(p:P)->i32{ret p.x;}\nfn main()->i32{let q:=P{x:1,y:2};ret f(q.x);}',
   'struct-for-scalar':P+'fn f(x:i32)->i32{ret x;}\nfn main()->i32{let q:=P{x:1,y:2};ret f(q);}',
   'too-many-machine-args':P+'fn f(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:P)->i32{ret 0;}\nfn main()->i32{ret 0;}',
   'too-many-args-with-scalar-tail': 'struct P{'+','.join(f'f{i}:i32' for i in range(16))+'}\nfn f(p:P,x:i32)->i32{ret 0;}fn main()->i32{ret 0;}',
   'insufficient-args':P+'fn f(p:P,n:i32)->i32{ret p.x+n;}\nfn main()->i32{let p:=P{x:1,y:2};ret f(p);}',
   'too-many-source-args':P+'fn f(p:P)->i32{ret p.x;}\nfn main()->i32{let p:=P{x:1,y:2};ret f(p,p);}',
   'unknown-aggregate':P+'fn f(p:P)->i32{ret p.x;}\nfn main()->i32{ret f(missing);}',
   'aggregate-field-assignment':P+'fn f(p:P)->i32{p.x=7;ret p.x;}\nfn main()->i32{let p:=P{x:1,y:2};ret f(p);}',
   'aggregate-return':P+'fn make()->P{let p:=P{x:1,y:2};ret p;}\nfn main()->i32{let q:=make();ret q.x;}',
   'builtin-type-shadow-i32':'struct i32{x:i32}\nfn main()->i32{ret 0;}',
   'builtin-type-shadow-f64':'struct f64{x:i32}\nfn main()->i32{ret 0;}',
   'builtin-type-shadow-buffer':'struct buffer{x:i32}\nfn main()->i32{ret 0;}',
   'owned-aggregate':P+'fn f(own p:P)->i32{ret p.x;}fn main()->i32{ret 0;}',
   'duplicate-formals':P+'fn f(p:P,p:i32)->i32{ret p;}fn main()->i32{ret 0;}',
  }
  for title,source in invalid.items(): reject(d,title,source)
  # Deterministic source mutation checks partial-ELF publication and crashes.
  base=(P+'fn sum(p:P)->i32{ret p.x+p.y;}fn main()->i32{let p:=P{x:3,y:4};ret sum(p);}')
  for i in range(256):
   data=bytearray(base.encode())
   for _ in range(1+i%3):
    pos=rng.randrange(len(data));data[pos]=rng.choice(b'{}:;.+-()xyzP0123456789')
   src=d/'invalid.kru';elf=d/'invalid.elf';src.write_bytes(data)
   compile_file(src,elf)
 print(f'R266 AGGREGATE CALLS PASS: {N} assertions; 111 valid programs, 16 invalid cases, 256 source mutations; internal flat-ABI only')

if __name__=='__main__':main()
