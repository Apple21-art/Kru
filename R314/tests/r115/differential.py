#!/usr/bin/env python3
"""Development-only independent constant oracles for R115 one-field struct returns.
No runtime source or generated compiler uses Python. Tests signed/unsigned widths,
nominal values, chained call returns, and arguments in all 12 ABI positions.
"""
import argparse,random,subprocess,tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--cases',type=int,default=160);p.add_argument('--seed',type=int,default=1150)
a=p.parse_args();rng=random.Random(a.seed)
limits={'i32':(-(2**31),2**31-1),'u32':(0,2**32-1),'i64':(-(2**63),2**63-1),'u64':(0,2**64-1)}
with tempfile.TemporaryDirectory(prefix='kru-r115-diff-') as d:
 folder=Path(d)
 for i in range(a.cases):
  typ=rng.choice(list(limits));lo,hi=limits[typ]
  value=rng.choice([lo,hi,0,1,42,rng.randint(max(lo,-2**30),min(hi,2**30))])
  suffix=typ
  if value>=0 and typ=='i32': suffix='i32'
  literal=str(value)+suffix
  index=rng.randint(0,11)
  params=[f'a{k}:i64' for k in range(12)]
  params[index]='w:Box'
  args=[f'{k+1}i64' for k in range(12)];args[index]='origin'
  code=f'''struct Box {{ payload: {typ} }}
fn pass({','.join(params)})->Box {{ ret w }}
fn forward(w:Box)->Box {{ ret pass({','.join('w' if k==index else f'{k+1}i64' for k in range(12))}) }}
pub fn main()->i32 {{
 let origin := Box {{ payload: {literal} }}
 let result := forward(origin)
 assert_equal(result.payload, {literal})
 assert_equal(origin.payload, {literal})
 ret 0
}}
'''
  src=folder/'test.kru';exe=folder/'test.elf';src.write_text(code)
  build=subprocess.run([str(root/'kru'),'fast-build',str(src),str(exe)],capture_output=True,timeout=8)
  if build.returncode:
   raise SystemExit(f'R115 compilation failure case={i} type={typ} value={value} position={index}: {build.stderr!r}\n{code}')
  run=subprocess.run([str(exe)],capture_output=True,timeout=5)
  if run.returncode or run.stdout or run.stderr:
   raise SystemExit(f'R115 runtime failure case={i} type={typ} value={value} pos={index}: {run!r}\n{code}')
 print(f'R115 DIFF PASS: {a.cases}/{a.cases} full-width scalar-wrapper returns, seed {a.seed}')
