# Development-only randomized source tests, not production dependency.
from pathlib import Path
import random,subprocess,tempfile,os,sys
ROOT=Path(__file__).resolve().parents[2]
BIN=ROOT/'kru-wide180'
R=random.Random(221)
miss=[]; compiled=0;executed=0
with tempfile.TemporaryDirectory() as td:
 t=Path(td)
 for case in range(250):
  lines=['fn mix(a:i32,b:i32,c:i32)->i32 {','var x:i32=a;','var y:i32=b;','var z:i32=c;','var k:i32=0;', 'while k<2 {']
  for j in range(10+R.randrange(25)):
   v=R.randrange(1,200); choice=R.randrange(8)
   if choice in (0,1): lines += [f'if (x&{v%7})==0 {{x=x+{v};}} else {{x=x^{v};}}']
   elif choice ==2:lines+=[f'if y>100 {{y=y-{v};}} else {{y=y+{v};}}']
   elif choice==3:lines += [f'if (z&1)==0 {{z=z+{v};}} else {{z=z-{v};}}']
   elif choice==4:lines += [f'x=x+y;']
   elif choice==5:lines += [f'z=z^(x+{v});']
   elif choice==6:lines += [f'y=(y+{v})^z;']
   elif choice==7:lines += [f'if z>x {{x=x+{v};}} else {{y=y^x;}}']
  lines+=['k+=1;}', 'ret (x^y)+z;', '}',f'fn main()->i32 {{ret mix({R.randrange(100)},{R.randrange(100)},{R.randrange(100)});}}']
  (t/'case.kru').write_text('\n'.join(lines)+'\n')
  results=[]
  for mode in ['','--debug','--baseline','--debug --baseline']:
   (t/'out').unlink(missing_ok=True)
   p=subprocess.run([str(BIN),str(t/'case.kru'),str(t/'out'),*mode.split()],capture_output=True,timeout=2)
   if p.returncode:
    miss.append((case,'compile',mode,p.stderr.decode('utf-8','replace')));break
   compiled+=1
   run=subprocess.run([str(t/'out')],capture_output=True,timeout=1)
   executed+=1
   results.append((run.returncode,run.stdout,run.stderr))
  if len(results)==4 and len(set(results))!=1:
   miss.append((case,'diff',results,lines))
  if len(miss)>=3:break
 print('compiled',compiled,'executed',executed,'issues',[(x[0],x[1],x[2] if x[1]=='compile' else [y[0] for y in x[2]]) for x in miss])

if miss: raise SystemExit('R220 source differential failures: '+str([v[:2] for v in miss]))
