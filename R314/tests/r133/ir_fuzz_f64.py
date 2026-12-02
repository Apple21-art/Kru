#!/usr/bin/env python3
"""R133 development-only mutational stress of binary64 HIR/SSA/Machine wire inputs."""
import argparse,concurrent.futures,json,random,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'compiler/prebuilt/kru-source37.elf'
SSA=ROOT/'compiler/prebuilt/kru-ssa37.elf'
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
PROGRAM='''fn calc(a:u64,b:u64,c:u64)->u64{let x:=f64_mul_bits(a,b);ret f64_add_bits(x,c)}
pub fn main()->i32{assert_equal(calc(4607182418800017408u64,4611686018427387904u64,4607182418800017408u64),4613937818241073152u64);ret 0}
'''
def run(exe,b):
 try:
  p=subprocess.run([str(exe)],input=b,capture_output=True,timeout=3)
  return (p.returncode,p.stdout,p.stderr[:150])
 except subprocess.TimeoutExpired:return (None,b'',b'timeout')
def mutate(blob,seed):
 r=random.Random(seed);b=bytearray(blob);style=seed%9
 if style==0:b=b[:r.randrange(min(len(b),256))]
 elif style==1:b[r.randrange(8)]=r.getrandbits(8)
 elif style==2:b[8:12]=r.getrandbits(32).to_bytes(4,'little')
 elif style==3:b[12:16]=r.getrandbits(32).to_bytes(4,'little')
 elif style==4:b.extend(r.randbytes(r.randrange(1,24)))
 elif style==5:
  for j in range(r.randint(1,12)):
   k=r.randrange(len(b));b[k]^=1<<r.randrange(8)
 elif style==6:
  k=r.randrange(16,len(b));b[k]=r.getrandbits(8)
 elif style==7:
  k=r.randrange(16,len(b));b[k:k]=r.randbytes(r.randrange(1,8))
 else:
  k=r.randrange(16,len(b));b[k:k+r.randrange(1,8)]=b''
 return bytes(b)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--cases',type=int,default=900);ap.add_argument('--workers',type=int,default=8)
 ap.add_argument('--output',type=Path,default=ROOT/'evidence/r133/ir_f64_fuzz.json');args=ap.parse_args()
 h=subprocess.run([str(SOURCE),'--typed'],input=PROGRAM.encode(),capture_output=True,check=True).stdout
 s=subprocess.run([str(SSA)],input=h,capture_output=True,check=True).stdout
 m=subprocess.run([str(SSA)],input=s,capture_output=True,check=True).stdout
 assert h[:8]==b'KRHIR059' and s[:8]==b'KRSSA059' and m[:8]==b'KRMACH62'
 inputs=((SSA,h),(SSA,s),(MACHINE,m))
 def worker(i):
  stage=i%3;exe,blob=inputs[stage];code,out,err=run(exe,mutate(blob,0x133FEED+i*1999))
  if code is None or code<0 or (code!=0 and out):return {'case':i,'stage':stage,'exit':code,'output_size':len(out),'error':err.decode('utf8','replace')}
  return (stage,code==0)
 with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:rs=list(pool.map(worker,range(args.cases)))
 bad=[r for r in rs if isinstance(r,dict)]
 accepted={str(i):sum(r==(i,True) for r in rs if isinstance(r,tuple)) for i in range(3)}
 result={'cases':args.cases,'passed':args.cases-len(bad),'failures':bad[:40],
         'mutations_accepted_but_not_assumed_invalid':accepted,
         'note':'reject invalid IR with no output; accepted mutations may be semantically valid'}
 args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(result,indent=2)+'\n')
 print('R133 F64 IR FUZZ:',result['passed'],'/',args.cases,'non-crash checks; accepted:',accepted,'failures:',len(bad))
 if bad:raise SystemExit(1)
if __name__=='__main__':main()
