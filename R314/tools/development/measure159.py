"""Run frozen performance experiments only after complete correctness qualification."""
from pathlib import Path
import json,subprocess as S,os,hashlib
R=Path(__file__).resolve().parents[2];E=R/'evidence/r159';v=json.loads((E/'direct-verification.json').read_text());assert len(v)==139 and all(x['returncode']==0 for x in v),'full/runtime gates incomplete'
assert (E/'FINAL-REVIEW.md').exists(),'independent core review not recorded'
env=os.environ.copy();env.update(PATH=str(R.parent/'dev-bin148')+':'+env['PATH'],LD_LIBRARY_PATH=str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu'),PYTHONPATH=str(R.parent/'dev-python154'),KRU_BENCH159_EVIDENCE='evidence/r159/final')
for label,cmd in [('budget',['taskset','-c','0','python3','benchmarks/r159/budget.py']),('study',['python3','benchmarks/r159/study.py']),('analysis',['python3','benchmarks/r159/analyze.py'])]:
 with (E/(label+'-progress.log')).open('w') as h:S.run(cmd,cwd=R,env=env,stdout=h,stderr=S.STDOUT,check=True)
 print(label,'PASS',flush=True)
raw={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted((E/'final').glob('study-*.csv'))};assert len(raw)==266
(E/'final/raw-sha256.json').write_text(json.dumps(raw,indent=2)+'\n')
print('Complete native shape matrix and fixed-budget resource study retained',flush=True)
