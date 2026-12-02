#!/usr/bin/env python3
"""Text-source delta from the exact published R309 ZIP.

Generated executables, reports and integrity manifests are rebuilt separately.
"""
from pathlib import Path
import difflib, hashlib, sys, zipfile
ROOT=Path(__file__).resolve().parents[2]
BASE_SHA='449802b1746ee886c07114738bc0b00a0901c0c4e6a9340196049614248e5a9d'

def main():
 baseline=Path(sys.argv[1]);out=Path(sys.argv[2])
 assert hashlib.sha256(baseline.read_bytes()).hexdigest()==BASE_SHA,'wrong R309 baseline'
 paths={'compiler/resolver165/stdlib308.sha256','README.md','AGENTS.md','TESTING_REQUIREMENTS.md','VERSION','R310-README.md','R310-Coverage-Matrix.json'}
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
