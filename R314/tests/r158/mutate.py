"""Private scheduling/query faults, compiled in isolated development copies."""
from pathlib import Path
import tempfile,subprocess as S,os,json
R=Path(__file__).resolve().parents[2];body=(R/'runtime/bigint53/bz_div.c').read_text()
query='return 4*n+n/2+2+w;' if 'return 4*n+n/2+2+w;' in body else 'return 5*n+n/2+2+w;'
changes=[('overwrite-high-quotient','bz_3n(A+m,B,m,q+m,r,work,cap)','bz_3n(A+m,B,m,q,r,work,cap)'),('wrong-remainder-half','bz_copy(temp+m,r,n);','bz_copy(temp+m,r+m,m);'),('overlap-live-input','q,r,temp+3*m,cap-3*m','q,r,temp+2*m,cap-2*m'),('omit-low-division','return bz_3n(temp,B,m,q,r,temp+3*m,cap-3*m);','return OK;'),('understate-scratch',query,'return 3*n+n/2+2+w;'),('retain-old-scratch',query,'return 8*n+n/2+2+w;')]
rows=[]
with tempfile.TemporaryDirectory() as td:
 for name,a,b in changes:
  assert body.count(a)==1,(name,body.count(a));p=Path(td)/(name+'.c');p.write_text(body.replace(a,b,1));env=os.environ.copy();env['KRU_BZ156_SOURCE']=str(p)
  v=S.run(['python3','-m','unittest','tests.r158.test_budget','-q'],cwd=R,env=env,capture_output=True,timeout=40)
  log=(v.stdout+v.stderr).decode(errors='replace');assert '\nERROR:' not in log,(name,log)
  assert v.returncode!=0 and ('\nFAIL:' in log or v.returncode<0),(name,v.returncode,log)
  rows.append(dict(mutant=name,killed=True,exit=v.returncode,diagnostic=log[-1400:]))
print(json.dumps(dict(killed=len(rows),non_equivalent_mutants=len(changes),scope='Arithmetic destination/lifetime faults plus under/overstated resource contract. Compilation errors excluded.',rows=rows)))
