"""Offline llvm-mca L1 hot-loop estimates,not physical CPU measurements."""
from pathlib import Path
import subprocess as S,os,json,re
R=Path(__file__).resolve().parents[2];D=R/'build/r153-mca';D.mkdir(parents=True,exist_ok=True)
mca=Path(os.environ.get('KRU_MCA153',str(R.parent/'dev-tools148/usr/lib/llvm-18/bin/llvm-mca')));assert mca.exists()
rows=[]
for name,src,label in [('sse2_4x4',R/'tests/r153/baselines/pre-tune4x4.S','.p153_sse2_dot'),('sse2_2x8',R/'runtime/linalg152/linalg152.S','.s153_dot')]:
 text=src.read_text();a=text.index(label+':');b=text.index(' jnz '+label,a)+len(' jnz '+label);p=D/(name+'.S');p.write_text('.intel_syntax noprefix\n'+text[a:b]+'\n')
 for cpu in ['core2','nehalem','sandybridge','haswell','znver4']:
  out=S.run([mca,'-mcpu='+cpu,'-iterations=100',p],capture_output=True,text=True);assert out.returncode==0,out.stderr
  (D/f'{name}-{cpu}.txt').write_text(out.stdout);fields={}
  for key in ['Instructions','Total Cycles','Total uOps','Dispatch Width','Block RThroughput']:
   match=re.search('^'+key+r':\s+([0-9.]+)',out.stdout,re.M);fields[key]=float(match[1]) if match else 'UNKNOWN'
  rows.append(dict(kernel=name,cpu_model=cpu,flops_per_iteration=32,model=fields))
report=dict(scope='LLVM18 scheduling models,100 iterations,L1 load assumptions. Equal32 arithmetic flops/iteration. No cache/TLB/clock/physicalCPU timing proof; predictions must be falsified by hardware.',version=S.check_output([mca,'--version'],text=True).splitlines()[0],rows=rows)
(R/'evidence/r153/cost-models.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
