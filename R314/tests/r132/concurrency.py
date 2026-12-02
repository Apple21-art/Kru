#!/usr/bin/env python3
"""R132 development-only concurrency, atomic-publication and determinism tests."""
import argparse,concurrent.futures,hashlib,json,os,subprocess,tempfile,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
A='pub fn main()->i32{ret 0}\n'
B='fn twice(n:u64)->u64{ret n*2u64}\npub fn main()->i32{assert_equal(twice(4000000000u64),8000000000u64);ret 0}\n'

def run(cmd):
    try:
        p=subprocess.run([str(x) for x in cmd],capture_output=True,timeout=15,env={'PATH':'/nonexistent'})
        return p.returncode,p.stderr.decode('utf8','replace')[:120]
    except subprocess.TimeoutExpired:return None,'TIMEOUT'

def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--jobs',type=int,default=200)
    ap.add_argument('--workers',type=int,default=12)
    ap.add_argument('--output',type=Path,default=ROOT/'evidence/r132/concurrency.json');a=ap.parse_args()
    start=time.monotonic()
    failures=[];shared_rejections=0
    with tempfile.TemporaryDirectory(prefix='kru-r132-race-') as temp:
        d=Path(temp)
        aa=d/'a.kru';bb=d/'b.kru';aa.write_text(A);bb.write_text(B)
        expected=set()
        for src in (aa,bb):
            out=d/(src.stem+'.elf')
            r=run([KRU,'fast-build',src,out]);assert r[0]==0,r
            expected.add(digest(out));assert run([out])[0]==0
        # Unique-output builds verify no global shared temporary or corrupted cache.
        def unique(i):
            path=d/f'unique{i}.elf';src=aa if i%2==0 else bb
            result=run([KRU,'fast-build',src,path])
            if result[0]!=0:return (i,'failed compilation',result)
            if digest(path) not in expected:return (i,'unexpected output digest',digest(path))
            if run([path])[0]!=0:return (i,'executable failed',None)
            return None
        with concurrent.futures.ThreadPoolExecutor(max_workers=a.workers) as pool:
            for f in pool.map(unique,range(a.jobs)):
                if f is not None:failures.append(f)
        # Same-target concurrent writers: successful writes must publish an entire valid ELF.
        # Rejection is permissible, corruption or truncation is not.
        target=d/'shared.elf'
        def shared(i):
            result=run([KRU,'fast-build',aa if i%2==0 else bb,target])
            return (i,result)
        with concurrent.futures.ThreadPoolExecutor(max_workers=a.workers) as pool:
            results=list(pool.map(shared,range(a.jobs)))
        shared_rejections=sum(1 for _,r in results if r[0]!=0)
        if not target.exists() or digest(target) not in expected or run([target])[0]!=0:
            failures.append(('shared','corrupt/truncated/incomplete final artifact',None))
        # Serial repeated build must be byte-identical to baseline.
        for i in range(20):
            out=d/'deterministic.elf';r=run([KRU,'fast-build',aa,out])
            if r[0]!=0 or digest(out) not in expected:failures.append(('determinism',i,r));break
    summary={'jobs_per_mode':a.jobs,'workers':a.workers,'unique_output_jobs':a.jobs,
             'same_path_attempts':a.jobs,'same_path_rejections':shared_rejections,
             'determinism_replays':20,'failures':failures,
             'elapsed_seconds':round(time.monotonic()-start,3)}
    a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(summary,indent=2)+'\n')
    print(f'R132 CONCURRENCY: {a.jobs} unique builds, {a.jobs} shared-target attempts, 20 replay checks; {len(failures)} corruptions; {shared_rejections} rejected writers; {summary["elapsed_seconds"]}s',flush=True)
    if failures:
        print('FAIL',failures[:5],flush=True);raise SystemExit(1)
if __name__=='__main__':main()
