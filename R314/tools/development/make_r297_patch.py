#!/usr/bin/env python3
"""Emit the text-source delta from the exact published R296 baseline ZIP.
Rebuild and regenerate manifests separately; generated binaries are excluded.
"""
from pathlib import Path
import difflib,hashlib,sys,zipfile
ROOT=Path(__file__).resolve().parents[2]
BASE_SHA='3b3e3b21d23b878b5735be1e5c976841a19303652317361d9da587b1d3472216'

def main():
 baseline=Path(sys.argv[1]);out=Path(sys.argv[2]);assert hashlib.sha256(baseline.read_bytes()).hexdigest()==BASE_SHA,'wrong R296 baseline'
 paths={'VERSION','R297-README.md','compiler/machine/wide179.S','compiler/machine/wide294_cfg_ssa.S','compiler/machine/wide296_scalar_opt.S','compiler/native_driver/commands165.S','compiler/machine/WIDE297.md','compiler/machine/wide297_loops.S','tools/development/verify_tree.py'}
 for folder in ('tests/r297','benchmarks/r297'):
  paths.update(p.relative_to(ROOT).as_posix() for p in (ROOT/folder).iterdir() if p.is_file())
 paths.update(p.relative_to(ROOT).as_posix() for p in (ROOT/'tools/development').iterdir() if '_r297' in p.name)
 chunks=[]
 with zipfile.ZipFile(baseline) as z:
  prefix=z.namelist()[0].split('/')[0]+'/'
  names=set(z.namelist())
  for rel in sorted(paths):
   key=prefix+rel;old=z.read(key).decode() if key in names else '';new=(ROOT/rel).read_text()
   chunks.extend(difflib.unified_diff(old.splitlines(True),new.splitlines(True),fromfile='a/'+rel if key in names else '/dev/null',tofile='b/'+rel))
 out.write_text(''.join(chunks));print(out.name,out.stat().st_size,'bytes')
if __name__=='__main__':main()
