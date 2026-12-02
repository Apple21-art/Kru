#!/usr/bin/env python3
"""R281 offline historical test sweep; emits per-script proof, never alters production paths."""
from pathlib import Path
import json,subprocess,sys,time,argparse
ROOT=Path(__file__).resolve().parents[2]
files=json.loads((ROOT/'Kru-R278-Verification.json').read_text())['test_results']['historical_r242_r271']['scripts']
parser=argparse.ArgumentParser();parser.add_argument('--start',type=int,default=0);parser.add_argument('--end',type=int,default=len(files))
a=parser.parse_args()
results=[]
for i in range(a.start,a.end):
    name=files[i]['name'];start=time.monotonic()
    try:
        p=subprocess.run([sys.executable,name],cwd=ROOT,capture_output=True,text=True,timeout=180)
        row={'name':name,'returncode':p.returncode,'duration_seconds':round(time.monotonic()-start,3),'stdout_tail':p.stdout[-300:],'stderr_tail':p.stderr[-500:]}
    except subprocess.TimeoutExpired as e:
        row={'name':name,'returncode':'TIMEOUT','duration_seconds':round(time.monotonic()-start,3),'stderr_tail':str(e)}
    print(f'{i+1:02d}/{len(files)} {name} => {row["returncode"]} in {row["duration_seconds"]}s',flush=True)
    results.append(row)
( ROOT/f'R281_HISTORICAL_{a.start}_{a.end}.json').write_text(json.dumps(results,indent=2)+'\n')
if any(x['returncode']!=0 for x in results):sys.exit(1)
