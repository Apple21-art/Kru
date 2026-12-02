#!/usr/bin/env python3
"""Reproducible R242/R243 compile latency and generated ELF size probes."""
from pathlib import Path
import os,statistics,json,subprocess,tempfile,time,platform,shutil
ROOT=Path(__file__).resolve().parents[2]
NEW=ROOT/'kru-wide180'
OLD=ROOT/'tests/r243/r242-reference'
COUNT=int(os.environ.get('KRU_BENCH_SAMPLES','40'))
WARMUP=int(os.environ.get('KRU_BENCH_WARMUPS','5'))

def make(n):return 'fn main()->i32 {var x:i32=0;\n'+'x=x+1;\n'*n+'ret x;}\n'
def run_compile(binary,src,out):
    out.unlink(missing_ok=True)
    start=time.perf_counter_ns()
    p=subprocess.run([str(binary),str(src),str(out)],capture_output=True)
    end=time.perf_counter_ns()
    if p.returncode: raise RuntimeError((str(binary),p.returncode,p.stderr[-1000:]))
    return (end-start)/1e6,out.stat().st_size

def main():
    report={'environment':{'platform':platform.platform(),'cpu':next((s.split(':',1)[1].strip() for s in Path('/proc/cpuinfo').read_text().splitlines() if s.startswith('model name')), 'unknown')},'warmups':WARMUP,'samples':COUNT,'workloads':{}}
    with tempfile.TemporaryDirectory(prefix='kru-r243-bench-') as td:
        t=Path(td)
        for name,source,binaries in [('tiny','fn main()->i32 {ret 19;}\n',[('R242',OLD),('R243',NEW)]),('5300_assignments',make(5300),[('R242',OLD),('R243',NEW)]),('6000_assignments',make(6000),[('R243',NEW)]),('10000_assignments',make(10000),[('R243',NEW)])]:
            src=t/(name+'.kru');src.write_text(source)
            data={label:[] for label,_ in binaries};sizes={}
            for i in range(WARMUP+COUNT):
                order=binaries if i%2==0 else list(reversed(binaries))
                for label,binary in order:
                    ms,size=run_compile(binary,src,t/(label+'.elf'))
                    if i>=WARMUP: data[label].append(ms)
                    sizes[label]=size
            report['workloads'][name]={label:{'median_ms':round(statistics.median(samples),4),'p95_ms':round(sorted(samples)[int((len(samples)-1)*.95)],4),'minimum_ms':round(min(samples),4),'elf_bytes':sizes[label],'samples_ms':[round(x,4) for x in samples]} for label,samples in data.items()}
            print(name,' '.join(f'{v}: {statistics.median(data[v]):.3f} ms / {sizes[v]} B' for v in data),flush=True)
    dest=ROOT/'benchmarks/r243/results.json'
    dest.write_text(json.dumps(report,indent=2)+'\n')
if __name__=='__main__':main()
