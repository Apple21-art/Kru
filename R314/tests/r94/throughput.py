#!/usr/bin/env python3
"""Developer-only matched large-output public-interface benchmark."""
import argparse,hashlib,json,os,random,statistics,subprocess,tempfile,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser()
p.add_argument('--baseline',type=Path,required=True,help='reference R93 extracted root')
p.add_argument('--mib',type=int,default=32)
p.add_argument('--trials',type=int,default=7)
p.add_argument('--output',type=Path)
a=p.parse_args()
assert 1<=a.mib<=512 and a.trials>=3
r=random.Random(940141)
with tempfile.TemporaryDirectory(prefix='kru-r94-io-') as td:
 d=Path(td)
 for fn in ('a','b'):
  with (d/fn).open('wb') as f:
   for _ in range(a.mib):f.write(r.randbytes(1<<20))
 matrix={}
 for family in ('numeric41','numeric'):
  times={'R93':[],'R94':[]}
  sha={}
  for i in range(a.trials+2):
   order=[('R93',a.baseline),('R94',ROOT)]
   if i%2:order.reverse()
   for name,root in order:
    target=d/f'{name}-{family}.output'
    cmd=[str(root/'kru'),family,'i32-add',str(d/'a'),str(d/'b'),str(target)]
    start=time.perf_counter_ns()
    result=subprocess.run(cmd,capture_output=True,timeout=90)
    elapsed=(time.perf_counter_ns()-start)/1e6
    assert result.returncode==0,(name,family,result.returncode,result.stderr[:100])
    h=hashlib.sha256()
    with target.open('rb') as f:
     for chunk in iter(lambda:f.read(1<<20),b''):h.update(chunk)
    sha[name]=h.hexdigest()
    assert target.stat().st_size==a.mib<<20
    if i>=2:times[name].append(elapsed)
  assert sha['R93']==sha['R94']
  median={k:statistics.median(v) for k,v in times.items()}
  matrix[family]={'R93_ms':median['R93'],'R94_ms':median['R94'],
                  'speedup':median['R93']/median['R94'],'sha256':sha['R94'],
                  'raw_ms':times}
 out={'meaning':'matched numerical kernel and atomic-publish command on R93 vs R94; NOT full .kru source-language array support',
      'input_total_mib':2*a.mib,'output_mib':a.mib,'trials':a.trials,'warmups':2,
      'host':os.uname().nodename,'warm_os_page_caches':True,
      'note':'Shared VM; interleaved paired native commands. SHA-256 for entire output verified every run. No user data or source-level compilation. R94 uses shipped pinned native runtime.',
      'matrix':matrix}
if a.output:
 a.output.parent.mkdir(parents=True,exist_ok=True)
 a.output.write_text(json.dumps(out,indent=2)+'\n')
for name,x in matrix.items(): print(name,f'R93={x["R93_ms"]:.2f} ms R94={x["R94_ms"]:.2f} ms speedup={x["speedup"]:.2f}x SHA={x["sha256"][:12]}')
