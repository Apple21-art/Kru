"""Isolated real compiled lifetime, arithmetic and resource-contract faults."""
from pathlib import Path
import tempfile,subprocess as S,os,json
R=Path(__file__).resolve().parents[2];body=(R/'runtime/bigint53/bz_div.c').read_text()
changes=[('wrong-estimate-product','bz_mul(qh,B+n,n,prod,next,rest)','bz_mul(qh,B,n,prod,next,rest)'),('lost-saved-residual','bz_copy(rh,candidate,n+1);','bz_zero(rh,n+1);'),('product-overwritten-before-subtraction','if(bz_sub(candidate,prod,2*n))return BAD;','if(bz_mul(qh,B,n,prod,next,rest))return BAD;\n  if(bz_sub(candidate,prod,2*n))return BAD;'),('live-candidate-alias','*candidate=prod+2*n','*candidate=prod+n'),('underreported-query','return 4*n+n/2+2+w;','return 3*n+n/2+2+w;'),('old-excess-query','return 4*n+n/2+2+w;','return 5*n+n/2+2+w;')]
rows=[]
with tempfile.TemporaryDirectory() as td:
 for name,a,b in changes:
  assert body.count(a)==1,(name,body.count(a));p=Path(td)/(name+'.c');p.write_text(body.replace(a,b,1));env=os.environ.copy();env['KRU_BZ156_SOURCE']=str(p)
  v=S.run(['python3','-m','unittest','tests.r159.test_budget','-q'],cwd=R,env=env,capture_output=True,timeout=60)
  log=(v.stdout+v.stderr).decode(errors='replace');assert '\nERROR:' not in log,(name,log)
  assert v.returncode!=0 and ('\nFAIL:' in log or v.returncode<0),(name,v.returncode,log)
  rows.append(dict(mutant=name,killed=True,exit=v.returncode,diagnostic=log[-1600:]))
print(json.dumps(dict(killed=len(rows),non_equivalent_mutants=len(changes),scope='Real compiled isolated faults; five arithmetic/lifetime/query deficits and old excessive query. Compilation errors excluded. Small touched-subsystem mutation set, not a global mutation score.',rows=rows)))
