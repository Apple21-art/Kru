#!/usr/bin/env python3
"""Deterministic ZIP with Unix symlinks and modes; output must be outside kit."""
from pathlib import Path
import hashlib,os,stat,sys,zipfile
ROOT=Path(__file__).resolve().parents[2]

def main():
 out=Path(sys.argv[1]).resolve()
 if out.is_relative_to(ROOT):raise SystemExit('archive destination must be outside kit')
 base='Kru-R295-Register-Allocation-Working-Kit';entries=[ROOT]
 for dirname,dirs,files in os.walk(ROOT,followlinks=False):
  entries.extend(Path(dirname)/n for n in dirs+files)
 with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9,strict_timestamps=False) as z:
  for p in sorted(set(entries),key=lambda x:x.relative_to(ROOT).as_posix()):
   rel=p.relative_to(ROOT).as_posix();name=base+('/'+rel if rel!='.' else '')
   mode=p.lstat().st_mode
   if stat.S_ISDIR(mode):name+='/'
   info=zipfile.ZipInfo(name,(2026,11,19,0,0,0));info.create_system=3
   info.external_attr=mode<<16
   if p.is_symlink():data=os.fsencode(os.readlink(p))
   elif p.is_dir():data=b''
   else:data=p.read_bytes()
   info.compress_type=zipfile.ZIP_DEFLATED
   z.writestr(info,data,compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
 with zipfile.ZipFile(out) as z:
  bad=z.testzip()
  if bad:raise RuntimeError(bad)
 print(out.name,out.stat().st_size,hashlib.sha256(out.read_bytes()).hexdigest())
if __name__=='__main__':main()
