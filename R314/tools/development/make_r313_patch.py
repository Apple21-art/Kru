#!/usr/bin/env python3
"""Text-source delta from the exact published R312 ZIP.

Generated executables, reports and integrity manifests are rebuilt separately.
"""
from pathlib import Path
import difflib, hashlib, sys, zipfile
ROOT=Path(__file__).resolve().parents[2]
BASE_SHA='b01c5ddffb16eb15523824769c1b9c01b7d5ef4fe5f364194e80c0261c517e38'

def main():
 baseline=Path(sys.argv[1]);out=Path(sys.argv[2])
 assert hashlib.sha256(baseline.read_bytes()).hexdigest()==BASE_SHA,'wrong R312 baseline'
 paths={'compiler/resolver165/stdlib313.sha256','README.md','AGENTS.md','TESTING_REQUIREMENTS.md','VERSION','R313-README.md','R313-Coverage-Matrix.json'}
 for folder in ('stdlib','compiler','tests','benchmarks','tools/development','tools/verification'):
  paths.update(p.relative_to(ROOT).as_posix() for p in (ROOT/folder).rglob('*') if p.is_file() and not p.is_symlink() and p.suffix in ('.S','.c','.py','.sh','.kru','.md','.json','.ld','.pl'))
 chunks=[];changed=[]
 with zipfile.ZipFile(baseline) as z:
  prefix=z.namelist()[0].split('/')[0]+'/';names=set(z.namelist())
  for rel in sorted(paths):
   key=prefix+rel;old=z.read(key).decode() if key in names else '';new=(ROOT/rel).read_text()
   delta=list(difflib.unified_diff(old.splitlines(True),new.splitlines(True),fromfile='a/'+rel if key in names else '/dev/null',tofile='b/'+rel))
   if delta:changed.append(rel);chunks.extend(delta)
 out.write_text(''.join(chunks))
 print(out.name,out.stat().st_size,'bytes;',len(changed),'changed text-source files')
 for path in changed:print(path)
if __name__=='__main__':main()
