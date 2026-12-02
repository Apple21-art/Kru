#!/usr/bin/env python3
"""Bounded typed-IR mutation campaign seeded with checked shifts and wide bitwise operations."""
from pathlib import Path
import argparse,concurrent.futures,importlib.util,json,subprocess
ROOT=Path(__file__).resolve().parents[2]
PROGRAM='fn mix(x:u64,n:u64)->u64{let k:=n&63u64;ret ((x<<k)^(x>>(63u64-k)))|(x&n)}\nfn small(x:i32,n:i32)->i32{let k:=n&31;ret (x<<k)^(x>>k)}\npub fn main()->i32{let a:=mix(123456789u64,65u64);let b:=small(-12345,99);ret 0}\n'
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--cases',type=int,default=12000);ap.add_argument('--workers',type=int,default=8);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r137/ir_fuzz.json');a=ap.parse_args()
 spec=importlib.util.spec_from_file_location('mutator',ROOT/'tests/r133/ir_fuzz_f64.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
 h=subprocess.run([m.SOURCE,'--typed'],input=PROGRAM.encode(),capture_output=True,check=True).stdout
 s=subprocess.run([m.SSA],input=h,capture_output=True,check=True).stdout;mach=subprocess.run([m.SSA],input=s,capture_output=True,check=True).stdout
 inputs=((m.SSA,h),(m.SSA,s),(m.MACHINE,mach))
 def case(i):
  exe,base=inputs[i%3];data=m.mutate(base,0x137B00+i*1999)
  try:p=subprocess.run([exe],input=data,capture_output=True,timeout=4)
  except subprocess.TimeoutExpired:return {'case':i,'stage':i%3,'failure':'timeout','input_hex':data.hex()}
  if p.returncode<0 or (p.returncode and p.stdout):return {'case':i,'stage':i%3,'exit':p.returncode,'stdout_size':len(p.stdout),'input_hex':data.hex()}
  return (i%3,p.returncode==0)
 with concurrent.futures.ThreadPoolExecutor(max_workers=a.workers) as pool:rs=list(pool.map(case,range(a.cases)))
 bad=[x for x in rs if isinstance(x,dict)];result={'cases':a.cases,'seed_base':0x137B00,'stride':1999,'failures':bad,'accepted_mutations':{str(i):sum(x==(i,True) for x in rs) for i in range(3)},'scope':'source shift/wide-bitwise operations seed HIR/SSA/Machine interfaces; accepted mutations may remain valid, not an invalid-input completeness proof'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 for f in bad:
  rep=a.output.parent/'reproducers';rep.mkdir(exist_ok=True);(rep/f"ir-{f['case']}.bin").write_bytes(bytes.fromhex(f['input_hex']))
 print(json.dumps({k:v for k,v in result.items() if k!='failures'}),'failures',len(bad))
 if bad:raise SystemExit(1)
if __name__=='__main__':main()
