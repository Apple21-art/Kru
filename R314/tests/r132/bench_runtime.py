#!/usr/bin/env python3
"""Measured matched scalar loops, not proof of universal runtime parity.
Host controls, CPU affinity and process starts are not fully standardized.
"""
from pathlib import Path
import argparse,json,random,statistics,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2]; MASK=(1<<64)-1

def program(kind,n):
    val=0
    if kind=='affine':
        for i in range(n):val=(val*3+5+i)&MASK
        k='t=t*3u64+5u64+i'
        c='t=t*3ULL+5ULL+i'
    elif kind=='division':
        for i in range(n):val=(val+(i//7))&MASK
        k='t+=i/7u64'
        c='t+=i/7ULL'
    elif kind=='branch':
        for i in range(n):
            if i&1:val=(val+3*i)&MASK
            else:val=(val^(i<<1))&MASK
        k='if i%2u64==1u64 {t+=3u64*i}else{t^=i<<1u64}'
        c='if((i&1ULL)!=0ULL){t+=3ULL*i;}else{t^=i<<1;}'
    elif kind=='xorshift':
        val=0x123456789ABCDEF
        for i in range(n):
            val^=(val<<13)&MASK;val^=val>>7;val^=(val<<17)&MASK
        k='t^=t<<13u64;t^=t>>7u64;t^=t<<17u64'
        c='t^=t<<13;t^=t>>7;t^=t<<17'
    else:raise ValueError(kind)
    init='81985529216486895u64' if kind=='xorshift' else '0u64'
    init_c='81985529216486895ULL' if kind=='xorshift' else '0ULL'
    suffix='\n' if kind=='branch' else ';'
    ksrc=f'''fn kernel(n:u64)->u64{{var i:=0u64;var t:={init};while i<n{{{k}{suffix}i+=1u64}}ret t}}
pub fn main()->i32{{assert_equal(kernel({n}u64),{val}u64);ret 0}}
'''
    csrc=f'''#include <stdint.h>\nstatic uint64_t kernel(uint64_t n){{uint64_t i=0,t={init_c};while(i<n){{{c};i++;}}return t;}}
int main(void){{return kernel({n}ULL)=={val}ULL?0:1;}}
'''
    return ksrc,csrc,val

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--runs',type=int,default=17)
    ap.add_argument('--iterations',type=int,default=400000)
    ap.add_argument('--output',type=Path,default=ROOT/'evidence/r132/bench_runtime.json');args=ap.parse_args()
    results=[]
    with tempfile.TemporaryDirectory(prefix='kru-r132-runtime-') as dirname:
        d=Path(dirname)
        for kind in ('affine','division','branch','xorshift'):
            k,c,value=program(kind,args.iterations)
            src=d/'program.kru';cs=d/'program.c';src.write_text(k);cs.write_text(c)
            exes={}
            for name,cmd in (
                ('kru-fast',[ROOT/'kru','fast-build',src,d/'kru-fast.elf']),
                ('kru-linked',[ROOT/'kru','build',src,d/'kru-linked.elf']),
                ('gcc-O2',['gcc','-O2','-std=c11',cs,'-o',d/'gcc-O2.elf']),
                ('clang-O2',['clang','-O2','-std=c11',cs,'-o',d/'clang-O2.elf'])):
                p=subprocess.run([str(x) for x in cmd],capture_output=True,timeout=30)
                assert p.returncode==0,(name,kind,p.stderr)
                exes[name]=Path(cmd[-1])
            durations={name:[] for name in exes}
            for name,exe in exes.items():
                p=subprocess.run([str(exe)],capture_output=True,timeout=30)
                assert (p.returncode,p.stdout,p.stderr)==(0,b'',b''),(kind,name,p.returncode,p.stderr)
            for r in range(args.runs):
                names=list(exes);random.Random(132*100+r).shuffle(names)
                for name in names:
                    start=time.perf_counter_ns()
                    p=subprocess.run([str(exes[name])],capture_output=True,timeout=30)
                    ms=(time.perf_counter_ns()-start)/1e6
                    assert (p.returncode,p.stdout,p.stderr)==(0,b'',b''),(kind,name,p.returncode,p.stderr)
                    durations[name].append(ms)
            results.append({'workload':kind,'iterations':args.iterations,'expected':value,
                            'medians_ms':{name:round(statistics.median(v),3) for name,v in durations.items()},
                            'runs_per_tool':args.runs,'mins_ms':{name:round(min(v),3) for name,v in durations.items()}})
    report={'environment':'shared virtualized host; no CPU pinning, idle-state controls or statistically stable runtime parity claim',
            'process_start_included':True,'results':results}
    args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(report,indent=2)+'\n')
    for x in results:print(x['workload'],x['medians_ms'])
if __name__=='__main__':main()
