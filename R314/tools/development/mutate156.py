"""Semantic C-originator faults in isolated temporary sources;no installed bytes."""
from pathlib import Path
import os,subprocess as S,tempfile,json
R=Path(__file__).resolve().parents[2];body=(R/'runtime/bigint53/bz_div.c').read_text();rows=[]
changes=[('high-block-guard','!trim(A+2*n,n) && bz_cmp(A,B,2*n)<0','bz_cmp(A,B,2*n)<0'),('strict-less','bz_cmp(A,B,2*n)<0','bz_cmp(A,B,2*n)<=0'),('remainder-half','bz_zero(q,n);bz_copy(r,A,2*n);return OK;','bz_zero(q,n);bz_copy(r,A,n);return OK;'),('poisoned-suffix','bz_zero(q+qn,n-qn);',';'),('quotient-width','used>n?used-n+1:1','used>n?used-n:1'),('quotient-clamp','if(qn>n)qn=n;','if(qn>=n)qn=n-1;')]
control=S.run(['python3','-m','unittest','tests.r156.test_values','tests.r156.test_work','-q'],cwd=R,capture_output=True,timeout=30)
assert control.returncode==0,('unmodified control failed; no mutants counted',(control.stdout+control.stderr).decode(errors='replace'))
with tempfile.TemporaryDirectory() as td:
 for name,a,b in changes:
  assert a in body;p=Path(td)/(name+'.c');p.write_text(body.replace(a,b,1));env=os.environ.copy();env['KRU_BZ156_SOURCE']=str(p);v=S.run(['python3','-m','unittest','tests.r156.test_values','tests.r156.test_work','-q'],cwd=R,env=env,capture_output=True,timeout=30);log=(v.stdout+v.stderr).decode(errors='replace');assert '\nERROR:' not in log,(name,log);assert v.returncode!=0 and ('\nFAIL:' in log or v.returncode<0),name;rows.append(dict(mutant=name,killed=True,exit=v.returncode,diagnostic=log[-1600:]))
print(json.dumps(dict(control_passed=True,scope='Six non-equivalent arithmetic/control faults;compiler syntax failures excluded.',rows=rows,killed=len(rows))))
