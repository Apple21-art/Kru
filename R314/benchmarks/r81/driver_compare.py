#!/usr/bin/env python3
"""Paired warm CLI measurements; independent development workflow only."""
from pathlib import Path
import argparse,hashlib,json,platform,random,statistics,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2]

def interval(values,rng):
    estimates=sorted(statistics.median(rng.choices(values,k=len(values))) for _ in range(2000))
    return [estimates[49],estimates[1949]]

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--baseline',required=True,type=Path,help='Path to the preserved R80 release root')
    ap.add_argument('--trials',type=int,default=31)
    ap.add_argument('--json',type=Path,default=ROOT/'docs/verification/r81/compile-latency.json')
    args=ap.parse_args()
    assert args.trials>=10
    baseline=args.baseline.resolve()
    paths=['01_mixed_integers.kru','04_control_flow.kru','08_function_composition.kru','11_integer_library.kru']
    drivers={'R80':baseline/'kru','R81':ROOT/'kru'}
    rng=random.Random(810081)
    samples={name:{revision:[] for revision in drivers} for name in paths}
    images={}
    with tempfile.TemporaryDirectory(prefix='kru-r81-cli-bench-') as td:
        out=Path(td)/'program'
        def build(name,revision):
            src=ROOT/'examples/showcase'/name
            start=time.perf_counter_ns()
            cp=subprocess.run([drivers[revision],'fast-build',src,out],capture_output=True,timeout=20)
            elapsed=(time.perf_counter_ns()-start)/1e6
            assert cp.returncode==0,(name,revision,cp.stderr)
            cp=subprocess.run([out],capture_output=True,timeout=5)
            assert cp.returncode==0,(name,revision,cp.stderr)
            sha=hashlib.sha256(out.read_bytes()).hexdigest()
            if name in images:assert images[name]==sha,(name,'output byte mismatch')
            images[name]=sha
            return elapsed
        for name in paths:
            for revision in drivers:
                for _ in range(2):build(name,revision)
        for _ in range(args.trials):
            names=paths.copy();rng.shuffle(names)
            for name in names:
                order=list(drivers);rng.shuffle(order)
                for revision in order:samples[name][revision].append(build(name,revision))
    result={'revision':'R81','seed':810081,'trials_per_program_per_driver':args.trials,
            'unit':'milliseconds','metric':'complete warm fast-build wall time, child result check excluded',
            'method':'interleaved shuffled pairs; 2 warmups; 95% percentile bootstrap interval for median,2000 resamples',
            'platform':platform.platform(),'cpu':next((line.split(':',1)[1].strip() for line in Path('/proc/cpuinfo').read_text().splitlines() if line.startswith('model name')),platform.processor()),
            'baseline':'R80 verified Bash/coreutils fallback on this AF_ALG-denied host; not a comparison with a working AF_ALG fast path',
            'driver_sha256':{r:hashlib.sha256(p.read_bytes()).hexdigest() for r,p in drivers.items()},'programs':[]}
    for name in paths:
        row={'source':name,'elf_sha256':images[name],'samples_ms':samples[name]}
        row['median_ms']={r:statistics.median(v) for r,v in samples[name].items()}
        row['median_95pct_bootstrap_ms']={r:interval(v,rng) for r,v in samples[name].items()}
        result['programs'].append(row)
        print(name,json.dumps(row['median_ms']),flush=True)
    args.json.parent.mkdir(parents=True,exist_ok=True)
    args.json.write_text(json.dumps(result,indent=2)+'\n')

if __name__=='__main__':main()
