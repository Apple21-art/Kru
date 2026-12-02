#!/usr/bin/env python3
"""Native CLI resource/file identity regressions, no host build tools."""
from pathlib import Path
import argparse,json,os,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--root',type=Path,default=ROOT);ap.add_argument('--output',type=Path);ap.add_argument('--legacy',action='store_true');a=ap.parse_args()
 failures=[];checks=0
 with tempfile.TemporaryDirectory(prefix='kru-r134-input-') as td:
  d=Path(td)
  for mode in ('fast-build','build','object'):
   for kind in ('fifo','directory','symlink','same-path','dot-alias','hardlink'):
    work=d/(mode+'-'+kind);work.mkdir();src=work/'source.kru';src.write_bytes(b'pub fn main()->i32{ret 0}\n');prior=src.read_bytes();out=work/'out';out.write_bytes(b'PRESERVE')
    if kind=='fifo':src.unlink();os.mkfifo(src)
    elif kind=='directory':src.unlink();src.mkdir()
    elif kind=='symlink':src.unlink();src.symlink_to(out)
    elif kind=='same-path':out=src
    elif kind=='dot-alias':out=str(work)+'/./source.kru'
    elif kind=='hardlink':out.unlink();os.link(src,out)
    try:
     p=subprocess.run([a.root/'kru',mode,src,out],capture_output=True,timeout=2,env=(os.environ|{'KRU_FUSED':'0'}) if a.legacy else (os.environ|{'PATH':'/nonexistent'}))
     ok=p.returncode==3 and not p.stdout and b'kru' in p.stderr.lower()
     if kind in ('same-path','dot-alias','hardlink'):ok=ok and src.read_bytes()==prior and Path(out).read_bytes()==prior
     else:ok=ok and Path(out).read_bytes()==b'PRESERVE'
     if not ok:failures.append({'mode':mode,'kind':kind,'exit':p.returncode,'stderr':p.stderr.decode(errors='replace')})
    except subprocess.TimeoutExpired:failures.append({'mode':mode,'kind':kind,'failure':'timeout before file-kind validation'})
    checks+=1
  # Existing distinct output remains replaceable; hardlink to an unrelated file is okay.
  src=d/'valid.kru';src.write_text('pub fn main()->i32{ret 0}')
  for mode in ('fast-build','build','object'):
   out=d/(mode+'.out');out.write_bytes(b'old')
   p=subprocess.run([a.root/'kru',mode,src,out],capture_output=True,timeout=5,env=(os.environ|{'KRU_FUSED':'0'}) if a.legacy else (os.environ|{'PATH':'/nonexistent'}))
   if p.returncode or out.read_bytes()[:4]!=b'\x7fELF':failures.append({'mode':mode,'failure':'valid build rejected'})
   checks+=1
 result={'checks':checks,'failures':failures}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result,indent=2))
 if failures:raise SystemExit(1)
if __name__=='__main__':main()
