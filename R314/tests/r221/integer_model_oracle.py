"""Development-only Python test oracle; native Kru production needs none.
Covers signed wrap, shifts, branch mutations, optimizer and CPU modes.
"""
import os, random, subprocess, pathlib, sys, tempfile
root=pathlib.Path(__file__).resolve().parents[2]; exe=pathlib.Path(os.environ.get('KRU_R221_BIN',str(root/'kru-wide180'))); out=pathlib.Path(tempfile.mkdtemp(prefix='kru-r221-oracle-'))
def i32(v): return ((v+2**31)%(2**32))-2**31
def op(a,b,k):
 if k==0: return i32(a+b)
 if k==1: return i32(a-b)
 if k==2: return i32(a^b)
 if k==3: return i32(a&b)
 if k==4: return i32(a|b)
 if k==5: return i32(a*b)
 if k==6: return i32(a<<(b&31))
 if k==7: return i32(a >> (b&31))
ops=['+','-','^','&','|','*','<<','>>']
for trial in range(160):
 r=random.Random(0xC0FFEE+trial)
 values=[r.randint(0,256) for _ in range(8)]
 code='fn main()->i32 {\n'+'\n'.join(f'var v{i}:i32={x};' for i,x in enumerate(values))+'\n'
 for step in range(r.randint(15,38)):
  dst=r.randrange(8); a=r.randrange(8); k=r.randrange(8); b=r.randint(0, 23 if k in (5,6,7) else 256)
  c=r.randrange(8); pivot=r.randint(0,50)
  # alternate branches conditional on current values
  if step%5==0:
   code+=f'if ((v{c}&63)>{pivot}) {{ v{dst}=v{a}{ops[k]}{b}; }} else {{ v{dst}=v{dst}^{b}; }}\n'
   if ((values[c]&63)>pivot): values[dst]=op(values[a],b,k)
   else: values[dst]=i32(values[dst]^b)
  else:
   code+=f'v{dst}=v{a}{ops[k]}{b};\n'; values[dst]=op(values[a],b,k)
 code+='ret (((((((v0^v1)^v2)^v3)^v4)^v5)^v6)^v7)&255;\n}'
 expected=0
 for v in values: expected^=v
 expected&=255
 inp=out/'x.kru'; target=out/'a.elf'; inp.write_text(code)
 for mode in ([],['--debug'],['--baseline'],['--debug','--baseline']):
  target.unlink(missing_ok=True)
  try: cp=subprocess.run([exe,inp,target,*mode],capture_output=True,timeout=5)
  except subprocess.TimeoutExpired: print('timeout',trial);sys.exit(1)
  if cp.returncode:
   print('compile error',trial,mode,cp.stderr.decode()[:400],code);sys.exit(1)
  run=subprocess.run([target],capture_output=True,timeout=3)
  if run.returncode!=expected:
   bad=out/f'fail_{trial}.kru';bad.write_text(code)
   print('MISMATCH',trial,mode,run.returncode,expected,str(bad)); sys.exit(1)
 print('passed',trial+1,'/',160) if trial%40==39 else None
print('R221 independent signed i32 integer oracle: 640 execution checks passed')
import shutil; shutil.rmtree(out)
