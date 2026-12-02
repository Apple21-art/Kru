#!/usr/bin/env python3
"""R265 flat aggregate scalarization: independent runtime oracles, negative and mutation cases."""
from pathlib import Path
import os,random,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
WIDE=Path(os.getenv('KRU_R265_WIDE',str(ROOT/'kru-wide180')))
LEGACY=ROOT/'kru'
COUNT=0
def check(test,msg):
 global COUNT
 if not test: raise AssertionError(msg)
 COUNT+=1

def run(cmd,src,exe):
 exe.unlink(missing_ok=True)
 out=subprocess.run(cmd,capture_output=True,input=b'',timeout=15)
 check(out.returncode>=0,('compiler crashed',out.returncode,out.stderr[-250:]))
 check((out.returncode==0)==exe.exists(),('ELF publication error',out.returncode,out.stderr[-250:]))
 if out.returncode:return None
 result=subprocess.run([str(exe)],capture_output=True,input=b'',timeout=5)
 check(result.returncode>=0,('executable crashed',result.returncode))
 return (result.returncode,result.stdout,result.stderr)

def main():
 rng=random.Random(265)
 valid=[
 ('basic','struct P{x:i32,y:i32}\npub fn main()->i32{let p:=P{x:3,y:4};ret p.x+p.y;}',7,b''),
 ('reverse','struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{y:4,x:3};ret p.x+p.y;}',7,b''),
 ('pubstruct','pub struct P{x:i32,y:i32}\npub fn main()->i32{let p:=P{x:3,y:4};ret p.x+p.y;}',7,b''),
 ('copy','struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:3,y:4};let q:=p;ret q.x+q.y;}',7,b''),
 ('copy-mutable','struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:3,y:4};var q:=p;q.x=9;ret p.x+q.x;}',12,b''),
 ('mutable','struct P{x:i32,y:i32}\nfn main()->i32{var p:=P{x:3,y:4};p.x=7;ret p.x+p.y;}',11,b''),
 ('compound','struct P{x:i32,y:i32}\nfn main()->i32{var p:=P{x:3,y:4};p.x+=5;p.y-=2;ret p.x+p.y;}',10,b''),
 ('shadow','struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:2,y:3};{let p:=P{x:9,y:8};putc(p.x);}ret p.y;}',3,b'\x09'),
 ('multiple-types','struct P{x:i32,y:i32}\nstruct Q{a:i32,b:i32}\nfn main()->i32{let p:=P{x:2,y:3};let q:=Q{a:p.x,b:7};ret q.b+q.a+p.y;}',12,b''),
 ('while','struct P{x:i32,y:i32}\nfn main()->i32{var p:=P{x:0,y:2};while(p.x<5){p.x+=1;}ret p.x+p.y;}',7,b''),
 ('branch','struct P{x:i32,y:i32}\nfn main()->i32{var p:=P{x:5,y:2};if(p.x>p.y){p.y=7;}ret p.y;}',7,b''),
 ('helper','struct P{x:i32,y:i32}\nfn f()->i32{let p:=P{x:3,y:4};ret p.y;}pub fn main()->i32{ret f();}',4,b''),
 ('pub-fn','pub fn main()->i32{ret 9;}',9,b''),
 ('bool-field','struct P{x:bool}\nfn main()->i32{let p:=P{x:true};ret p.x;}',1,b''),
 ('i64-copy','struct P{x:i64}\nfn main()->i32{let p:=P{x:100};let q:=p;ret 9;}',9,b''),
 ('u64-copy','struct P{x:u64}\nfn main()->i32{let p:=P{x:18446744073709551615};let q:=p;ret 7;}',7,b''),
 ('f64-copy','struct P{x:f64}\nfn main()->i32{let p:=P{x:float64(5)};let q:=p;ret 8;}',8,b''),
 ('six-fields','struct P{a:i32,b:i32,c:i32,d:i32,e:i32,f:i32}\nfn main()->i32{let p:=P{f:6,b:2,d:4,a:1,c:3,e:5};ret p.a+p.b+p.c+p.d+p.e+p.f;}',21,b''),
 ('sixteen-fields','struct P{f0:i32,f1:i32,f2:i32,f3:i32,f4:i32,f5:i32,f6:i32,f7:i32,f8:i32,f9:i32,f10:i32,f11:i32,f12:i32,f13:i32,f14:i32,f15:i32}\nfn main()->i32{let p:=P{f15:15,f14:14,f13:13,f12:12,f11:11,f10:10,f9:9,f8:8,f7:7,f6:6,f5:5,f4:4,f3:3,f2:2,f1:1,f0:0};ret p.f0+p.f1+p.f2+p.f3+p.f4+p.f5+p.f6+p.f7+p.f8+p.f9+p.f10+p.f11+p.f12+p.f13+p.f14+p.f15;}',120,b''),
 ]
 for n in range(120):
  a,b,inc=(rng.randrange(70) for _ in range(3))
  vals=[('left',a),('right',b)]
  rng.shuffle(vals)
  fields=','.join(f'{k}:{v}' for k,v in vals)
  if n%3==0:body=f'let p:=P{{{fields}}};ret p.left+p.right;'
  elif n%3==1:body=f'var p:=P{{{fields}}};p.left+={inc};ret p.left+p.right;'
  else:body=f'let p:=P{{{fields}}};var q:=p;q.right+={inc};ret q.right+p.left;'
  want=(a+b+(inc if n%3 else 0))&255
  valid.append((f'random-{n}','struct P{left:i32,right:i32}\nfn main()->i32{'+body+'}',want,b''))
 invalid={
 'duplicate-type':'struct P{x:i32}\nstruct P{x:i32}\nfn main()->i32{ret 0;}',
 'duplicate-fields':'struct P{x:i32,x:i32}\nfn main()->i32{ret 0;}',
 'empty-type':'struct P{}\nfn main()->i32{ret 0;}',
 'missing-field':'struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:2};ret p.x;}',
 'double-init':'struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:2,y:3,x:4};ret p.x;}',
 'unknown-init':'struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:2,z:3};ret p.x;}',
 'unknown-read':'struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:2,y:3};ret p.z;}',
 'bare-aggregate':'struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:2,y:3};ret p;}',
 'immutable-write':'struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:2,y:3};p.x=9;ret p.x;}',
 'owner-field':'struct P{x:buffer}\nfn main()->i32{ret 0;}',
 'nested-aggregate':'struct P{x:i32,y:i32}\nstruct Q{p:P}\nfn main()->i32{ret 0;}',
 'aggregate-return':'struct P{x:i32,y:i32}\nfn f()->P{let p:=P{x:2,y:3};ret p;}fn main()->i32{ret 0;}',
 'unknown-type':'fn main()->i32{let p:=Unknown{x:1};ret p.x;}',
 'out-of-scope':'struct P{x:i32,y:i32}\nfn main()->i32{{let p:=P{x:2,y:3};}ret p.x;}',
 'uninitialized-field':'struct P{x:i32,y:i32}\nfn main()->i32{var p:=P{x:2,y:3};p.x=p.z;ret p.x;}',
 'too-many-fields':'struct P{'+','.join(f'f{i}:i32' for i in range(17))+'}\nfn main()->i32{ret 0;}',
 'too-many-types':''.join(f'struct T{i}{{x:i32}}\n' for i in range(65))+'fn main()->i32{ret 0;}',
 }
 with tempfile.TemporaryDirectory(prefix='kru-r265-tests-') as directory:
  d=Path(directory);src=d/'source.kru';out=d/'test.elf'
  for name,source,expected,stdout in valid:
   src.write_text(source+'\n')
   got=run([str(WIDE),str(src),str(out),'--ssa-wide'],src,out)
   check(got==(expected,stdout,b''),('wide wrong',name,got,expected,stdout))
   if name != 'shadow':
    old=run([str(LEGACY),'build',str(src),str(out)],src,out)
    check(old==got,('differential wrong',name,old,got))
   # The older compiler does not accept standalone-block shadow syntax;
   # the strict version is verified by an independent result oracle above.
  for name,source in invalid.items():
   src.write_text(source+'\n')
   got=run([str(WIDE),str(src),str(out),'--ssa-wide'],src,out)
   check(got is None,('invalid source accepted',name,got))
  for index in range(256):
   data=bytearray(valid[0][1].encode())
   for _ in range(1+(index%3)):
    pos=rng.randrange(len(data))
    data[pos]=rng.choice(b'{}:;.=,+-/()[]0123456789xyzP')
   src.write_bytes(data)
   run([str(WIDE),str(src),str(out),'--ssa-wide'],src,out)
 print(f'R265 FLAT AGGREGATES PASS: {COUNT} assertions; {len(valid)-1} mature source differentials + 1 independent oracle; {len(invalid)} invalid samples; 256 mutations')

if __name__=='__main__':main()
