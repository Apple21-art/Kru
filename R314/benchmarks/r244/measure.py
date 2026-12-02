#!/usr/bin/env python3
"""R243/R244 compiler-launch wall time comparison, sampled on the executing host.
All generated programs are checked separately; this measures compilation, not
execution throughput. Python is a benchmark runner, not part of Kru's toolchain.
"""
from pathlib import Path
import json,os,random,statistics,subprocess,tempfile,time,sys
ROOT=Path(__file__).resolve().parents[2]
R243=ROOT/'tests/r244/r243-reference'
R244=ROOT/'kru-wide180'
SAMPLES=40

def benchmark():
    cpu=None
    if hasattr(os,'sched_getaffinity'):
        try:
            allowed=os.sched_getaffinity(0)
            cpu=min(allowed);os.sched_setaffinity(0,{cpu})
        except OSError:cpu=None
    cases={
        'tiny':('fn main()->i32 {ret 17;}\n',17),
        'large-branch-6000':('fn main()->i32 {var x:i32=0;\n'+'x=x+1;\n'*6000+'if x>100 {x=x+7;} else {x=x-3;} ret x;}\n',6007),
        'large-loop-8000':('fn main()->i32 {var x:i32=0;\n'+'x=x+1;\n'*8000+'for j in 0..3 {x=x+2;} ret x;}\n',8006),
        'two-helpers-60000':('fn f(n:i32)->i32 {var x:i32=n;\n'+'x=x+1;\n'*10000+'if x>100 {x=x+7;} else {x=x-3;} ret x;}\n'
                             +'fn g(n:i32)->i32 {var y:i32=n;\n'+'y=y+1;\n'*10000+'if y>100 {y=y+7;} else {y=y-3;} ret y;}\n'
                             +'fn main()->i32 {ret g(f(3));}\n',20017),
    }
    results={'protocol':'40 interleaved samples, 5 warmups, compiler process start to exit, includes link and output write',
             'cpu_affinity':cpu,'host_os':os.uname().sysname, 'samples_per_configuration':SAMPLES,'cases':{}}
    rng=random.Random(244)
    with tempfile.TemporaryDirectory(prefix='kru-r244-bench-') as d:
        d=Path(d)
        for name,(source,answer) in cases.items():
            src=d/(name+'.kru');src.write_text(source)
            opts=[('R243 default',R243,()),('R244 default',R244,()),('R244 SSA-CFG',R244,('--ssa-cfg',))]
            def timed(label,binary,args):
                elf=d/(name+'-'+label.replace(' ','_')+'.elf');elf.unlink(missing_ok=True)
                start=time.perf_counter_ns()
                p=subprocess.run((str(binary),str(src),str(elf),*args),stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
                dt=(time.perf_counter_ns()-start)/1e6
                if p.returncode:raise RuntimeError((name,label,p.returncode,p.stderr[-500:]))
                rr=subprocess.run([str(elf)],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
                if rr.returncode!=answer%256:raise RuntimeError((name,label,'wrong answer',rr.returncode,answer%256))
                return dt,elf.stat().st_size
            # Correctness and warmup happen before samples.
            for label,binary,args in opts:
                for _ in range(5):timed(label,binary,args)
            data={label:[] for label,_,_ in opts};sizes={}
            for _ in range(SAMPLES):
                order=list(opts);rng.shuffle(order)
                for label,binary,args in order:
                    ms,size=timed(label,binary,args)
                    data[label].append(ms);sizes[label]=size
            results['cases'][name]={'source_bytes':len(source.encode()),'expected_exit':answer%256,'measurements':{}}
            for label,_,_ in opts:
                arr=sorted(data[label]);stat={'median_ms':round(statistics.median(arr),4),
                     'p95_ms':round(arr[int(len(arr)*0.95)-1],4),'min_ms':round(arr[0],4),
                     'elf_bytes':sizes[label],'samples_ms':[round(v,4) for v in data[label]]}
                results['cases'][name]['measurements'][label]=stat
                print(name,label,stat['median_ms'],'ms',sizes[label],'bytes',flush=True)
    outfile=ROOT/'benchmarks/r244/results.json'
    outfile.write_text(json.dumps(results,indent=2)+'\n')
    print('Results written to',outfile)

if __name__=='__main__':benchmark()
