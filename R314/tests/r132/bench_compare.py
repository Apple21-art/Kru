#!/usr/bin/env python3
"""Warm filesystem, process-level, development-only compiler comparison.

Deliberately records dissimilar runtime/linkage. Does not claim an equal
compiler architecture or a precise cold-start benchmark.
"""
import argparse,importlib.util,json,random,statistics,subprocess,tempfile,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
SPEC=importlib.util.spec_from_file_location('swarm',Path(__file__).with_name('developer_swarm.py'))
swarm=importlib.util.module_from_spec(SPEC);SPEC.loader.exec_module(swarm)

def compile_one(cmd):
    begin=time.perf_counter_ns()
    p=subprocess.run([str(c) for c in cmd],capture_output=True,timeout=20)
    elapsed=(time.perf_counter_ns()-begin)/1e6
    if p.returncode!=0:raise RuntimeError((cmd,p.returncode,p.stderr.decode('utf8','replace')[:250]))
    return elapsed

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--iterations',type=int,default=9)
    ap.add_argument('--output',type=Path,default=ROOT/'evidence/r132/bench_compare.json');args=ap.parse_args()
    results=[]
    with tempfile.TemporaryDirectory(prefix='kru-r132-compare-') as folder:
        d=Path(folder)
        for i,gen in enumerate(swarm.GENS):
            r=random.Random(0x132C0DE+i*919)
            kind,k,c,parameters=gen(i,r)
            src=d/f'{kind}.kru';cs=d/f'{kind}.c';src.write_text(k);cs.write_text(c)
            commands={
                'kru-fast':[ROOT/'kru','fast-build',src,d/f'{kind}.kru-fast.elf'],
                'kru-linked':[ROOT/'kru','build',src,d/f'{kind}.kru-linked.elf']}
            for compiler in ('gcc','clang'):
                for opt in ('O0','O2','O3'):
                    key=compiler+'-'+opt
                    commands[key]=[compiler,'-std=c11','-'+opt,cs,'-o',d/f'{kind}.{key}.elf']
            # An untimed priming round removes first filesystem cold-cache cost.
            for name,cmd in commands.items():compile_one(cmd)
            times={name:[] for name in commands}
            order=list(commands)
            for j in range(args.iterations):
                random.Random(0xBE13+j*997+i).shuffle(order)
                for name in order:times[name].append(compile_one(commands[name]))
            summary={name:{'median_ms':round(statistics.median(values),3),
                           'min_ms':round(min(values),3),'max_ms':round(max(values),3),
                           'output_bytes':Path(cmd[-1]).stat().st_size,
                           'runs':len(values)}
                     for name,(cmd,values) in zip(commands,{k:(v,times[k]) for k,v in commands.items()}.values())}
            # Compiler/runtime differences: both Kru profiles are freestanding;
            # GCC/Clang defaults are dynamically linked C executables.
            results.append({'workload':kind,'parameter_seed':0x132C0DE+i*919,'compilers':summary})
    result={'iterations':args.iterations,'warming':'one unmeasured compilation per tool/workload',
            'runtime_linkage':'Kru freestanding static PIE versus default host libc C executable',
            'measurement':'user process invocation wall time, warm filesystem; not pure compiler-core latency',
            'host':subprocess.check_output(['uname','-a'],text=True).strip(),'workloads':results}
    args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(result,indent=2)+'\n')
    for case in results:
        perf=case['compilers']
        print(f'{case["workload"]:18} Kru fast {perf["kru-fast"]["median_ms"]:7.2f} ms, Kru linked {perf["kru-linked"]["median_ms"]:7.2f} ms, GCC-O2 {perf["gcc-O2"]["median_ms"]:7.2f} ms, Clang-O2 {perf["clang-O2"]["median_ms"]:7.2f} ms',flush=True)
    print('R132 build benchmark',len(results),'families,',args.iterations,'runs per tool (not cold cache)')
if __name__=='__main__':main()
