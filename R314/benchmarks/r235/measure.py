#!/usr/bin/env python3
"""Paired R234/R235 compiler, generated-code, size and memory measurements.

This is an OFFLINE Python measurement harness. Production compilation and
executables remain native freestanding Linux ELF. Results are host specific.
"""
from __future__ import annotations
import hashlib, json, os, pathlib, statistics, subprocess, tempfile, time
ROOT=pathlib.Path(__file__).resolve().parents[2]
BIN_NEW=ROOT/'kru-wide180'
BIN_OLD=ROOT/'tests/r235/r234-reference'
CPU=min(os.sched_getaffinity(0)) if hasattr(os,'sched_getaffinity') else None

def run(cmd, data=b'', timeout=20):
    begin=time.perf_counter_ns()
    p=subprocess.run([str(x) for x in cmd],input=data,capture_output=True,timeout=timeout,
                     preexec_fn=(lambda:os.sched_setaffinity(0,{CPU})) if CPU is not None else None)
    return (time.perf_counter_ns()-begin)/1_000_000,(p.returncode,p.stdout,p.stderr)

def source(lim):
    return ('fn main()->i32 {let b:buffer=buf(256);'
            +(f'let n:i32={lim};' if lim is not None else 'let n:i32=getc();')
            +'for i in 0..n {b[i]=113;}var x:i32=0;'
            +'for j in 0..n {x+=b[j];}ret x;}')

def pressure_src():
    s='fn main()->i32 {let n:i32=getc();var x:i32=7;'
    s+=''.join(f'var hold{i}:i32=n+{i+1};' for i in range(32))
    for i in range(24):
        s+=f'var j{i}:i32=0;while j{i}<n {{x=(x*5+13)<<4;x=x^j{i};j{i}+=1;}}'
    return s+'ret x'+''.join(f'+hold{i}' for i in range(32))+';}'

def summary(samples):
    return {'median_ms':statistics.median(samples),'min_ms':min(samples),
            'max_ms':max(samples),'samples_ms':[round(n,6) for n in samples]}

def paired(cmd1,cmd2, data, repetitions=40, warmups=5):
    results=[[],[]]
    for i in range(repetitions+warmups):
        for k in (0,1) if i%2==0 else (1,0):
            ms,result=run([cmd1,cmd2][k],data)
            if i==0:
                baseline=result
            else:
                assert result==baseline,(cmd1,cmd2, 'output mismatch',result,baseline)
            if i>=warmups: results[k].append(ms)
    return summary(results[0]),summary(results[1])

def main():
    report={'cpu':pathlib.Path('/proc/cpuinfo').read_text().split('model name')[1].split(':',1)[1].splitlines()[0].strip(),
            'affinity_cpu':CPU,'samples_per_executable':40,'warmups':5,
            'time_scope':'wall time including process creation and exit; interleaved order; CPU affinity',
            'benchmarks':{}}
    with tempfile.TemporaryDirectory(prefix='kru-r235-bench-') as td:
        t=pathlib.Path(td)
        sources={'short-bound-16':source(16),'long-bound-64':source(64),
                 'dynamic-bound':source(None),'spill-pressure-24':pressure_src()}
        for name,program in sources.items():
            input_data=bytes((127,)) if name in ('dynamic-bound','spill-pressure-24') else b''
            s=t/(name+'.kru');s.write_text(program)
            outputs=[]; compile_samples=[[],[]]
            for k,binary in enumerate((BIN_OLD,BIN_NEW)):
                outfile=t/(name+f'-{k}.elf')
                ms,result=run([binary,s,outfile,'--ssa-cfg','--baseline'])
                assert result[0]==0,(name,binary,result)
                outputs.append(outfile)
            for i in range(25):
                for k,binary in ([(0,BIN_OLD),(1,BIN_NEW)] if i%2==0 else [(1,BIN_NEW),(0,BIN_OLD)]):
                    outfile=t/(name+f'-compile-{k}.elf')
                    if outfile.exists():outfile.unlink()
                    ms,result=run([binary,s,outfile,'--ssa-cfg','--baseline'])
                    assert result[0]==0,(name,k,result)
                    if i>=5:compile_samples[k].append(ms)
            old,new=paired([outputs[0]],[outputs[1]],input_data)
            report['benchmarks'][name]={
                'R234':{'generated_elf_bytes':outputs[0].stat().st_size,'run':old,'compile':summary(compile_samples[0])},
                'R235':{'generated_elf_bytes':outputs[1].stat().st_size,'run':new,'compile':summary(compile_samples[1])},
                'generated_elf_identical': outputs[0].read_bytes()==outputs[1].read_bytes(),
                'input_hex':input_data.hex()}
    dest=pathlib.Path(__file__).with_name('results.json')
    dest.write_text(json.dumps(report,indent=2)+'\n')
    for name,entry in report['benchmarks'].items():
        a,b=entry['R234'],entry['R235']
        print(name, 'ELF:',a['generated_elf_bytes'],b['generated_elf_bytes'],
              'run medians ms:',round(a['run']['median_ms'],4),round(b['run']['median_ms'],4),
              'compile medians ms:',round(a['compile']['median_ms'],4),round(b['compile']['median_ms'],4))
    print('Saved paired sample values in',dest)
if __name__=='__main__':main()
