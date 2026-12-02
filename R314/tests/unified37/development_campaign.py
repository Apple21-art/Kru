#!/usr/bin/env python3
"""Independent development-only source differential and serialization campaign."""
import json,random,subprocess,sys,time
from pathlib import Path
root=Path(__file__).resolve().parents[2]
out=root/'evidence/r37/source-campaign';out.mkdir(parents=True,exist_ok=True)
n=int(sys.argv[1]) if len(sys.argv)>1 else 200
rng=random.Random(0x370025)
def i32(x):return (x+2**31)%2**32-2**31
def compile_one(source):
 (out/'case.kru').write_text(source)
 p=subprocess.run([str(root/'kru'),'unified-build',str(out/'case.kru'),str(out/'case.elf')],capture_output=True,timeout=12)
 if p.returncode:raise RuntimeError('Compilation rejected: '+p.stderr.decode(errors='replace')+'\n'+source)
 return subprocess.run([str(out/'case.elf')],timeout=2).returncode
start=time.monotonic()
for t in range(n):
 a,b,c,d=[rng.randrange(-1000,1001) for _ in range(4)]
 lim=rng.randrange(0,13);k=rng.randrange(-12,13);threshold=rng.randrange(-1000,1001)
 x=a;y=b
 def mix(v):return i32(v*k+c) if v<threshold else i32(v-d)
 for j in range(lim):
  if j<3:x=i32(x+mix(y))
  else:y=i32(y+mix(x))
  if j==5:x,y=y,x
 full_expected=i32(i32(x*3)+y)
 expected=123
 source=f'''fn mix(n:i32)->i32 {{ if n < {threshold} {{ ret n*{k}+{c}; }} ret n-{d}; }}
pub fn main()->i32 {{
 var x:i32 := {a};var y:i32 := {b};var i:i32 := 0;
 while i < {lim} {{
   if i < 3 {{ x=x+mix(y); }} else {{ y=y+mix(x); }}
   if i == 5 {{ var tmp:i32 := x;x=y;y=tmp; }}
   i=i+1;
 }}
 if x*3+y == {full_expected} {{ ret 123; }}
 ret 77;
}}
'''
 got=compile_one(source)
 if got!=expected:
  (out/'failure.kru').write_text(source)
  raise RuntimeError(f'Case {t}: got {got} expected {expected}')
 if (t+1)%25==0:print(f'{t+1}/{n} independent source runtime oracles passed',flush=True)
(out/'results.json').write_text(json.dumps({'seed':'0x370025','cases':n,'comparison':'full i32 arithmetic result checked inside emitted program; exit123 means equal','seconds':time.monotonic()-start,'coverage':['functions','mutable loop PHIs','branch PHIs','critical edges','parallel swap','signed arithmetic','source calls','zero-trip loop']},indent=2)+'\n')
print('PASS',n,'independent source runtime oracles')
