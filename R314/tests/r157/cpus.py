"""Add independently disabled feature combinations to the exact ABI packet."""
import runpy,os,json
from pathlib import Path
os.environ['KRU_CPU155_EXTRA_MODELS']=json.dumps(['Broadwell,-adx','Broadwell,-bmi2','Broadwell,-adx,-bmi2'])
runpy.run_path(str(Path(__file__).resolve().parents[1]/'r155/cpus.py'),run_name='__main__')
