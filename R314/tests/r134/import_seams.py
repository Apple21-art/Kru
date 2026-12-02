#!/usr/bin/env python3
"""Bounded-vector import scan equivalence at byte and read-buffer seams."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path);a=ap.parse_args();checks=0
 with tempfile.TemporaryDirectory(prefix='kru-r134-seams-') as td:
  d=Path(td);src=d/'case.kru';out=d/'out';baseline=None
  positions=sorted(set(list(range(40))+[8192+k for k in range(-20,21)]+[16384+k for k in range(-5,6)]))
  for pos in positions:
   for nl in ('\n','\r\n'):
    src.write_bytes(('//'+'x'*pos+nl+'// use fake::module'+nl+'pub fn main()->i32{ret 0}').encode())
    p=subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,timeout=5,env=os.environ|{'PATH':'/nonexistent'})
    assert p.returncode==0,(pos,nl,p.stderr)
    h=hashlib.sha256(out.read_bytes()).hexdigest();baseline=baseline or h;assert h==baseline,(pos,nl,'code changed')
    checks+=1
  (d/'libs').mkdir()
  (d/'libs/local.kru').write_text('pub fn answer()->i32{ret 42}\n')
  # A real import must still take the resolver path, including split u/s/e.
  for pos in range(8170,8210):
   src.write_bytes(('//'+'x'*pos+'\nuse local;\npub fn main()->i32{assert_equal(local::answer(),42);ret 0}\n').encode())
   p=subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,timeout=8)
   assert p.returncode==0,(pos,p.stderr)
   assert subprocess.run([out],capture_output=True,timeout=3).returncode==0,pos
   checks+=1
 result={'checks':checks,'failures':[],'scope':'LF/CRLF, every vector alignment, read seams, comment use, real late imports'}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
