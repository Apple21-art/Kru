#!/usr/bin/env python3
"""Deterministic source/IR/model campaigns. These are generated tests, not users.
Failures retain exact inputs. Accepted mutations are not automatically invalid.
"""
import argparse,concurrent.futures,hashlib,json,os,random,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def invoke(cmd,data=None,timeout=4):
 try:
  p=subprocess.run(cmd,input=data,capture_output=True,timeout=timeout)
  return p.returncode,p.stdout,p.stderr
 except subprocess.TimeoutExpired:return None,b'',b'timeout'
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--source-cases',type=int,default=24000);ap.add_argument('--ir-cases',type=int,default=12000);ap.add_argument('--model-cases',type=int,default=3000);ap.add_argument('--workers',type=int,default=8);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r134/stress.json');a=ap.parse_args()
 seed=0x134FEED;failures=[];accepted=0
 corpus=[p.read_bytes() for p in sorted((ROOT/'examples/showcase').glob('*.kru'))]
 def source_case(i):
  r=random.Random(seed+i);b=bytearray(r.choice(corpus));kind=i%8
  if kind==0:b=b[:r.randrange(len(b))]
  elif kind==1:
   p=r.randrange(len(b));b[p:p]=r.randbytes(r.randrange(1,20))
  elif kind==2:
   for _ in range(r.randrange(1,8)):b[r.randrange(len(b))]=r.randrange(256)
  elif kind==3:
   p=r.randrange(len(b));b[p:p+r.randrange(1,40)]=b''
  elif kind==4:
   p=r.randrange(len(b));b[p:p]=r.choice([b' '*256,b'('*100,b'{'*100,b'!'*100,b'+'*100,b'/*'*100,b'\0'*100,b'0'*1000,b'//'*100])
  elif kind==5:b=b.replace(r.choice([b'let',b'var',b'ret',b'fn',b':=',b'==',b'(',b'}']),r.choice([b'',b'var',b'0',b'\0',b'u64',b'::',b'(((((']))
  elif kind==6:
   p=r.randrange(len(b));q=r.randrange(p,len(b));b[p:p]=b[p:q]*r.randrange(1,8)
  else:b=b'pub fn main()->i32{'+r.choice([b'('*10000+b'1'+b')'*10000,b'!'*10000+b'1',b'{ '*10000+b'ret 0'+b'} '*10000])+b'}'
  c,out,err=invoke([ROOT/'compiler/prebuilt/kru-source37.elf','--typed'],bytes(b))
  if c is None or c<0 or (c!=0 and out):return {'kind':'source','case':i,'exit':c,'stderr':err[:200].decode(errors='replace'),'input_hex':b.hex()}
  return c==0
 # Reuse the published R133 mutator, with its seed recorded independently.
 import importlib.util
 spec=importlib.util.spec_from_file_location('f64_mutator',ROOT/'tests/r133/ir_fuzz_f64.py');mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
 _,h,_=invoke([mod.SOURCE,'--typed'],mod.PROGRAM.encode());c,s,_=invoke([mod.SSA],h);assert c==0;c,m,_=invoke([mod.SSA],s);assert c==0
 wires=((mod.SSA,h),(mod.SSA,s),(mod.MACHINE,m))
 def ir_case(i):
  exe,base=wires[i%3];data=mod.mutate(base,0x133FEED+i*1999);c,out,err=invoke([exe],data)
  if c is None or c<0 or (c!=0 and out):return {'kind':'IR','case':i,'stage':i%3,'exit':c,'stderr':err[:200].decode(errors='replace'),'input_hex':data.hex()}
  return c==0
 def model_case(i):
  r=random.Random(seed+i);ty=('i32','u32','i64','u64')[i%4];w=int(ty[1:]);mask=(1<<w)-1;signed=ty[0]=='i'
  def norm(x):
   x&=mask
   return x-(1<<w) if signed and x>>(w-1) else x
  def lit(x):return str(norm(x))+ty
  x=norm(r.getrandbits(w));y=norm(r.getrandbits(w));op=r.choice(('+','-','*','^','&','|','>>','<<','/','%'))
  if op in ('>>','<<'):y=r.randrange(w)
  if op in ('/','%'):
   if not y or (x==-(1<<(w-1)) and y==-1):y=3
   q=abs(x)//abs(y)*(-1 if (x<0)!=(y<0) else 1);v=q if op=='/' else x-q*y
  else:v={'+':lambda:x+y,'-':lambda:x-y,'*':lambda:x*y,'^':lambda:x^y,'&':lambda:x&y,'|':lambda:x|y,'>>':lambda:x>>y,'<<':lambda:x<<y}[op]()
  forms=[f'ret x {op} y',f'if x>{lit(0)}{{ret x {op} y}}else{{ret x {op} y}}',f'var t:=x {op} y;ret t',f'ret id(x) {op} id(y)',f'var t:=x;var i:=0;while i<1{{t=t {op} y;i+=1}}ret t']
  source=f'fn id(x:{ty})->{ty}{{ret x}} fn f(x:{ty},y:{ty})->{ty}{{{forms[i//4%5]}}} pub fn main()->i32{{assert_equal(f({lit(x)},{lit(y)}),{lit(v)});ret 0}}'
  src=work/f'{i}.kru';src.write_text(source);out=work/f'{i}.elf'
  modes=('fast-build','build') if i%10==0 else ('fast-build',)
  for mode in modes:
   c,stdout,err=invoke([ROOT/'kru',mode,src,out],timeout=8)
   if c:return {'kind':'model','case':i,'phase':'compile','exit':c,'source':source,'stderr':err[:300].decode(errors='replace')}
   c,stdout,err=invoke([out])
   if c:return {'kind':'model','case':i,'phase':'execute','exit':c,'source':source,'stderr':err[:300].decode(errors='replace')}
  src.unlink();out.unlink();return False
 with tempfile.TemporaryDirectory(prefix='kru-r134-model-') as td:
  work=Path(td);summary={}
  with concurrent.futures.ThreadPoolExecutor(max_workers=a.workers) as pool:
   for name,fn,count in [('source',source_case,a.source_cases),('IR',ir_case,a.ir_cases),('model',model_case,a.model_cases)]:
    rs=list(pool.map(fn,range(count)));bad=[x for x in rs if isinstance(x,dict)];failures+=bad
    summary[name]={'cases':count,'failures':len(bad),'accepted_mutations':sum(x is True for x in rs) if name!='model' else None}
    print(name,summary[name],flush=True)
 result={'seed':seed,'ir_seed_base':0x133FEED,'ir_seed_stride':1999,'workers':a.workers,'campaigns':summary,'failures':failures,'source_corpus':{str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted((ROOT/'examples/showcase').glob('*.kru'))},'limits':'4s stage/execute, 8s build; mutation acceptance alone is not a defect; no claim of exhaustive paths or user experience'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 for fail in failures:
  folder=a.output.parent/'reproducers';folder.mkdir(exist_ok=True);stem=folder/(str(fail['kind'])+'-'+str(fail['case']))
  if 'input_hex' in fail:stem.with_suffix('.bin').write_bytes(bytes.fromhex(fail['input_hex']))
  if 'source' in fail:stem.with_suffix('.kru').write_text(fail['source'])
 if failures:raise SystemExit(1)
if __name__=='__main__':main()
