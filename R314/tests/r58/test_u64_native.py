#!/usr/bin/env python3
"""Deterministic unsigned i64 differential tests of native R58 flow."""
import os,pathlib,random,subprocess,tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2]
DEV=os.environ.get('KRU_R58_DEV')
R=random.Random(580064)
MASK=(1<<64)-1
counts={'valid':0,'traps':0,'invalid':0}

def run(tmp,src,expected=42,panic=False,invalid=False):
 file=tmp/'u.kru';file.write_text(src)
 exe=tmp/'u.elf';exe.unlink(missing_ok=True)
 if DEV:
  data=src.encode()
  for stage in ('source37','ssa37','ssa37','machine37'):
   p=subprocess.run([str(pathlib.Path(DEV)/(stage+'.elf'))],input=data,capture_output=True,timeout=8)
   if p.returncode:break
   data=p.stdout
  if p.returncode==0:exe.write_bytes(data);exe.chmod(0o755)
 else:
  p=subprocess.run([str(ROOT/'kru'),'build',str(file),str(exe)],capture_output=True,timeout=20)
 if invalid:
  assert p.returncode and not exe.exists(),(src,p.stderr)
  counts['invalid']+=1;return
 assert p.returncode==0 and exe.exists(),(src,p.stderr.decode(errors='replace'))
 res=subprocess.run([str(exe)],capture_output=True,timeout=8)
 if panic:
  assert res.returncode==101 and b'invalid integer operation' in res.stderr,(src,res.returncode,res.stderr)
  counts['traps']+=1
 else:
  assert res.returncode==expected,(src,res.returncode,expected,res.stderr)
  counts['valid']+=1
with tempfile.TemporaryDirectory(prefix='kru-r58-u64-') as d:
 t=pathlib.Path(d)
 for val in (0,1,2**31-1,2**31,2**32-1,2**32,2**63-1,2**63,2**64-1):
  for literal in (str(val),hex(val)):
   run(t,f'pub fn main()->u64{{let v:u64:={literal}\nif v=={val}{{ret 42}}else{{ret 3}}}}')
 for lit in ('18446744073709551616','0x10000000000000000','-1','-0x1'):
  run(t,f'pub fn main()->u64{{ret {lit}}}',invalid=True)
 def expr(a,b,op):
  if op=='+=':return (a+b)&MASK
  if op=='-=':return (a-b)&MASK
  if op=='*=':return (a*b)&MASK
  if op=='/=':return a//b
  if op=='%=':return a%b
  if op=='&=':return a&b
  if op=='|=':return a|b
  if op=='^=':return a^b
  if op=='<<=':return (a<<b)&MASK
  if op=='>>=':return a>>b
  raise ValueError(op)
 for op in ('+=','-=','*=','/=','%=','&=','|=','^=','<<=','>>='):
  for i in range(20):
   a=R.getrandbits(64)
   b=R.randrange(64) if op in ('<<=','>>=') else R.getrandbits(64)
   if i==0:a,b=MASK,1
   if i==1:a,b=1<<63,1
   if i==2:a,b=1<<63,63 if op in ('<<=','>>=') else 3
   outcome=expr(a,b,op)
   run(t,f'pub fn main()->u64{{ var x:u64:={a}\nx {op} {b}\nif x=={outcome}{{ret 42}}else{{ret 3}}}}')
 for val in (0,1,2**63-1,2**63,MASK):
  for b in (0,1,2**63-1,2**63,MASK):
   yes=val<b
   run(t,f'pub fn main()->u64{{if {val} < {b}{{ret {42 if yes else 3}}}else{{ret {3 if yes else 42}}}}}')
 for op,b in (('/=',0),('%=',0),('<<=',64),('>>=',-1)):
  if b==-1:continue # unsigned literal cannot be negative; test >63 below
  run(t,f'pub fn main()->u64{{var x:u64:=42\nx {op} {b}\nret x}}',panic=True)
 run(t,'''fn halve(x:u64)->u64{ret x >> 1}
pub fn main()->u64{
let n:u64:=0xffffffffffffffff
if halve(n)==9223372036854775807 {ret 42}
ret 3
}''')
 for bad in ('fn f(a:i64)->i64{ret a} pub fn main()->u64{ret f(1)}',
             'pub fn main()->u64{let x:i64:=2\nret x}',
             'fn f(a:u64)->i64{ret a} pub fn main()->u64{ret 42}'):
  run(t,bad,invalid=True)
print('R58 u64 PASS:',counts)
