#!/usr/bin/env python3
"""Host-only benchmark for Kru's production native source and wide pipeline."""
import pathlib,os,time,statistics,subprocess,tempfile,csv,random,argparse
ROOT=pathlib.Path(__file__).resolve().parents[2]

def source(n=500):
    lines=['fn main()->i32 { ret f0(37); }']
    for i in range(n):
        value=f'f{i+1}(a)' if i+1<n else 'a'
        lines.append(f'fn f{i}(a:i32)->i32 {{ ret {value}; }}')
    return '\n'.join(lines)+'\n'

def run(args):
    t0=time.perf_counter_ns()
    p=subprocess.run([str(a) for a in args],capture_output=True)
    t=(time.perf_counter_ns()-t0)/1e6
    if p.returncode not in (0,37):raise RuntimeError((args,p.returncode,p.stderr[-1000:]))
    return t

def bench(trials=80,runtime=300,output=None):
    try:
        cpu=min(os.sched_getaffinity(0))
        os.sched_setaffinity(0,{cpu})
        cpuaffinity=str(cpu)
    except (AttributeError,PermissionError,OSError):cpuaffinity='none'
    samples=[]
    with tempfile.TemporaryDirectory(prefix='kru-r247-bench-') as td:
        d=pathlib.Path(td)
        src=d/'source.kru';src.write_text(source())
        oldexe=d/'legacy.elf';wideexe=d/'wide.elf'
        for c,exe in [('build',oldexe),('wide-native',wideexe)]:
            subprocess.run([ROOT/'kru',c,src,exe],capture_output=True,check=True)
            assert subprocess.run([exe],capture_output=True).returncode==37
        sizes={k:p.stat().st_size for k,p in [('legacy',oldexe),('wide',wideexe)]}
        for i in range(10):
            for cmd in ['build','wide-native']:
                exe=d/'compile.elf';exe.unlink(missing_ok=True)
                run([ROOT/'kru',cmd,src,exe])
        rng=random.Random(247)
        for i in range(trials):
            for cmd in rng.sample(['build','wide-native'],2):
                exe=d/'compile.elf';exe.unlink(missing_ok=True)
                ms=run([ROOT/'kru',cmd,src,exe])
                samples.append({'kind':'compile','mode':cmd,'run':i,'ms':ms})
        for i in range(10):
            run([wideexe]);run([oldexe])
        for i in range(runtime):
            for mode,exe in rng.sample([('build',oldexe),('wide-native',wideexe)],2):
                ms=run([exe])
                samples.append({'kind':'execute','mode':mode,'run':i,'ms':ms})
    for kind in ['compile','execute']:
        for mode in ['build','wide-native']:
            x=[r['ms'] for r in samples if r['kind']==kind and r['mode']==mode]
            print(f'{kind} {mode} n={len(x)} median={statistics.median(x):.5f}ms min={min(x):.5f}ms p90={sorted(x)[int(.9*(len(x)-1))]:.5f}ms')
    print('cpu_affinity',cpuaffinity,'elf_bytes',sizes)
    if output:
        with open(output,'w',newline='') as f:
            w=csv.DictWriter(f,fieldnames=['kind','mode','run','ms']);w.writeheader();w.writerows(samples)
        print('samples',output)
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--samples',type=int,default=80);p.add_argument('--executions',type=int,default=300);p.add_argument('--csv',default='')
    a=p.parse_args();bench(a.samples,a.executions,a.csv or None)
