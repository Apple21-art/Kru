#!/usr/bin/env python3
"""Native source capacity regression. Production compiler is assembly only."""
from pathlib import Path
import argparse,json,struct,subprocess as S,tempfile
R=Path(__file__).resolve().parents[2]
def program(functions=52,steps=16):
 lines=['pub fn main()->i32{assert_equal(f1(0u64),'+str(functions*steps)+'u64);ret 0}']
 for i in range(1,functions+1):
  lines += [f'fn f{i}(x:u64)->u64{{var y:=x',*['y=y+1u64' for _ in range(steps)],f'ret f{i+1}(y)' if i<functions else 'ret y','}']
 return '\n'.join(lines)+'\n'
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--frontend',type=Path,default=R/'compiler/prebuilt/kru-source37.elf');ap.add_argument('--baseline',action='store_true');a=ap.parse_args()
 source=program();out=R/'evidence/r161';out.mkdir(parents=True,exist_ok=True)
 with tempfile.TemporaryDirectory() as td:
  d=Path(td);p=d/'program.kru';p.write_text(source)
  front=a.frontend
  q=S.run([front,'--typed'],input=source.encode(),capture_output=True)
  if a.baseline:
   assert q.returncode==1 and not q.stdout
   result=dict(phase='baseline',status='EXPECTED_REJECTION',stderr=q.stderr.decode(),functions=53)
  else:
   assert q.returncode==0,q.stderr.decode()
   assert q.stdout[:8]==b'KRHIR161',q.stdout[:8]
   nf,nn=struct.unpack_from('<II',q.stdout,8);assert nf==53 and nn>511
   assert len(q.stdout)==32+266*nf+8*nn
   end=0
   for f in range(nf):
    first,count,argc=struct.unpack_from('<HHI',q.stdout,16+8*f)
    assert first==end and 1<=count<=511 and argc<=12;end+=count
   assert end==nn
   result=dict(phase='candidate',status='PASS',functions=nf,records=nn,bytes=len(q.stdout))
  (out/('frontend-baseline.json' if a.baseline else 'frontend-green.json')).write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
