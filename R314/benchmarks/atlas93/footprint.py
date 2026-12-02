#!/usr/bin/env python3
"""Reproducible R93 compiler footprint evidence for all current native showcases.
GNU time reports peak child RSS, not virtual size or page-cache occupancy.
"""
import shutil
import argparse, hashlib, json, os, pathlib, platform, random, statistics, subprocess, tempfile, time
ROOT=pathlib.Path(__file__).resolve().parents[2]
P=argparse.ArgumentParser();P.add_argument('--trials',type=int,default=5)
P.add_argument('--run-trials',type=int,default=5)
P.add_argument('--baseline-root',type=pathlib.Path)
P.add_argument('--max-build-rss-kib',type=int,default=65536)
P.add_argument('--output',type=pathlib.Path,default=ROOT/'docs/verification/r93/footprint.json')
a=P.parse_args()
if a.trials<2 or a.run_trials<2:P.error('at least two samples required')

showcases=sorted((ROOT/'examples/showcase').glob('[0-9][0-9]_*.kru')) + [ROOT/'examples/showcase/06_local_library/main.kru']
assert len(showcases)>=13,len(showcases)

def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()

def proc(cmd,timer_file):
    t0=time.perf_counter_ns()
    p=subprocess.run([shutil.which('time') or '/usr/bin/time','-f','%M','-o',str(timer_file),*map(str,cmd)],capture_output=True,timeout=30)
    dt=(time.perf_counter_ns()-t0)/1e6
    if p.returncode:raise RuntimeError(f'command {cmd}: {p.returncode} {p.stderr[:500]}')
    return dt,int(timer_file.read_text().strip())

def medmad(xs):
    med=statistics.median(xs)
    return {'median':med,'min':min(xs),'max':max(xs),'mad':statistics.median(abs(x-med) for x in xs),'trials':xs}

records=[]; rng=random.Random(930093)
with tempfile.TemporaryDirectory(prefix='kru-r93-footprint-') as temp:
    work=pathlib.Path(temp);timings=work/'time.txt'
    for case in showcases:
        for compiler,label in [(ROOT,'R93')]+ ([(a.baseline_root.resolve(),'R92')] if a.baseline_root else []):
            if not (compiler/'kru').exists():raise FileNotFoundError(compiler/'kru')
            target=work/(case.stem+'.'+label+'.elf')
            sample=[];peak=[];sha=[];sizes=[]
            for i in range(a.trials):
                dur,rss=proc([compiler/'kru','build',case,target],timings)
                sample.append(dur);peak.append(rss);sha.append(digest(target));sizes.append(target.stat().st_size)
            if len(set(sha))!=1:raise RuntimeError(f'non-reproducible output {case.name}/{label}')
            runs=[];runrss=[]
            for _ in range(a.run_trials):
                d,r=proc([target],timings);runs.append(d);runrss.append(r)
            records.append({'case':case.name,'compiler':label,'source_sha256':digest(case),
                            'binary_sha256':sha[0],'binary_size_bytes':sizes[0],
                            'build_wall_ms':medmad(sample),'build_peak_rss_kib':medmad(peak),
                            'launch_wall_ms':medmad(runs),'launch_peak_rss_kib':medmad(runrss),
                            'compiler_executable_bytes':(compiler/'kru').stat().st_size})
        if a.baseline_root:
            recent,prior=records[-2:]
            if recent['binary_sha256']!=prior['binary_sha256']:
                raise RuntimeError(f'R92 binary parity changed for {case.name}')
        print('showcase',case.name, 'median build ms',round(records[-1]['build_wall_ms']['median'],3),flush=True)

core=ROOT/'compiler/prebuilt'
image_sizes={p.name:p.stat().st_size for p in core.glob('*.elf')}
result={'revision':'R93 benchmark lab, unmodified R92 native code generator',
        'method':'Direct native build per showcase with GNU time peak RSS; randomized order not applied within case; shared VM and warm page-cache; startup includes GNU time and process launch',
        'host':{'model':next((l.split(':',1)[1].strip() for l in pathlib.Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'unknown'),
                'platform':platform.platform(),'cpu_quota':pathlib.Path('/sys/fs/cgroup/cpu.max').read_text().strip() if pathlib.Path('/sys/fs/cgroup/cpu.max').exists() else None,
                'affinity':sorted(os.sched_getaffinity(0))},
        'limits':{'max_build_rss_kib':a.max_build_rss_kib,'all_within_budget':all(r['build_peak_rss_kib']['median']<=a.max_build_rss_kib for r in records)},
        'core_image_bytes':image_sizes,'cases':records}
if not result['limits']['all_within_budget']:raise RuntimeError('compiler RSS budget exceeded')
a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
print('FOOTPRINT PASS',len(records),'records; all median RSS within budget')
