#!/usr/bin/env python3
"""Emit the text-source delta from the exact published R297 baseline ZIP.
Rebuild and regenerate manifests separately; generated binaries are excluded.
"""
from pathlib import Path
import difflib,hashlib,sys,zipfile
ROOT=Path(__file__).resolve().parents[2]
BASE_SHA='f31a8674f37f18170e7db79bdc894fd78471240ea3293332b35230a5361da975'

def main():
 baseline=Path(sys.argv[1]);out=Path(sys.argv[2]);assert hashlib.sha256(baseline.read_bytes()).hexdigest()==BASE_SHA,'wrong R297 baseline'
 paths={'AGENTS.md','TESTING_REQUIREMENTS.md','R298-Coverage-Matrix.json','tools/verification/verify_loop_summaries298.py','tests/r297/test_loop_summary.py','compiler/machine/wide298_loop_stride.S','compiler/machine/WIDE298.md','R298-README.md','VERSION','R297-README.md','compiler/machine/wide179.S','compiler/machine/wide294_cfg_ssa.S','compiler/machine/wide296_scalar_opt.S','compiler/native_driver/commands165.S','compiler/machine/WIDE297.md','compiler/machine/wide297_loops.S','tools/development/verify_tree.py'}
 for folder in ('tests/r298','benchmarks/r298'):
  paths.update(p.relative_to(ROOT).as_posix() for p in (ROOT/folder).iterdir() if p.is_file())
 paths.update(p.relative_to(ROOT).as_posix() for p in (ROOT/'tools/development').iterdir() if '_r298' in p.name)
 chunks=[]
 with zipfile.ZipFile(baseline) as z:
  prefix=z.namelist()[0].split('/')[0]+'/'
  names=set(z.namelist())
  for rel in sorted(paths):
   key=prefix+rel;old=z.read(key).decode() if key in names else '';new=(ROOT/rel).read_text()
   chunks.extend(difflib.unified_diff(old.splitlines(True),new.splitlines(True),fromfile='a/'+rel if key in names else '/dev/null',tofile='b/'+rel))
 out.write_text(''.join(chunks));print(out.name,out.stat().st_size,'bytes')
if __name__=='__main__':main()
