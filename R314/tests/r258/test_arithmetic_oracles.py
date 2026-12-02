#!/usr/bin/env python3
"""Cross-compiler and independently calculated integer-value oracles.
Both native code generators must agree with integer wrap/shift/division rules.
"""
from pathlib import Path
import subprocess,tempfile,random
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
rng=random.Random(0x2582026)
OPS=['+','-','*','^','&','|','<<','>>','/','%','==','!=','<','>','<=','>=']

def proc(*args, timeout=8):
 return subprocess.run([str(x) for x in args],cwd=ROOT,input=b'',capture_output=True,timeout=timeout)

def wrap(v, bits, signed):
 v&=(1<<bits)-1
 if signed and v>=(1<<(bits-1)):v-=1<<bits
 return v

def calc(a,b,op,bits,signed):
 if op=='+':return wrap(a+b,bits,signed)
 if op=='-':return wrap(a-b,bits,signed)
 if op=='*':return wrap(a*b,bits,signed)
 if op=='^':return wrap(a^b,bits,signed)
 if op=='&':return wrap(a&b,bits,signed)
 if op=='|':return wrap(a|b,bits,signed)
 if op=='<<':return wrap(a<<b,bits,signed)
 if op=='>>':return wrap(a>>b,bits,signed)
 if op=='/':
  q=abs(a)//abs(b)
  return -q if (a<0) != (b<0) else q
 if op=='%':
  q=calc(a,b,'/',bits,signed)
  return a-q*b
 if op=='==':return int(a==b)
 if op=='!=':return int(a!=b)
 if op=='<':return int(a<b)
 if op=='>':return int(a>b)
 if op=='<=':return int(a<=b)
 if op=='>=':return int(a>=b)
 raise AssertionError(op)

def main():
 cases=0
 with tempfile.TemporaryDirectory(prefix='kru-r258-oracles-') as td:
  d=Path(td)
  samples=[]
  for i in range(320):
   bits=rng.choice([32,64]);signed=rng.choice([False,True]);type=('i' if signed else 'u')+str(bits)
   op=OPS[i%len(OPS)]
   # Bias toward signed boundaries and unsigned high bits.
   values=[0,1,2,3,7,15,31,63,127,255,65535,(1<<(bits-1))-1, 1<<(bits-1), (1<<bits)-1]
   def value():
    raw=rng.choice(values) if i%3==0 else rng.getrandbits(bits)
    return wrap(raw,bits,signed)
   a,b=value(),value()
   if op in ('<<','>>'):b=rng.randrange(bits)
   if op in ('/','%'):
    if b==0:b=1
    if signed and a==-(1<<(bits-1)) and b==-1:b=2
   expected=calc(a,b,op,bits,signed)
   # Boolean operators produce bool, not the lhs integer type.
   if op in ('==','!=','<','>','<=','>='):
    source=f'fn main()->i32 {{let a:{type}={a};let b:{type}={b};if a {op} b {{ret {97 if expected else 23};}}ret {23 if expected else 97};}}\n'
   else:
    source=f'fn main()->i32 {{let a:{type}={a};let b:{type}={b};let x:{type}=a {op} b; if x=={expected} {{ret 97;}}ret 23;}}\n'
   samples.append(source)
  for i,src in enumerate(samples):
   p=d/f'{i}.kru';p.write_text(src)
   for mode in ('build','ssa-wide-native'):
    exe=d/f'{i}-{mode}.elf';r=proc(KRU,mode,p,exe)
    assert r.returncode==0,(i,mode,src,r.stderr[-400:])
    z=proc(exe)
    assert (z.returncode,z.stdout,z.stderr)==(97,b'',b''),(i,mode,z.returncode,src)
    cases+=1
 print(f'R258 ARITHMETIC ORACLE PASS: {cases} native runs, {len(samples)} independently computed cases')
if __name__=='__main__':main()
