#!/usr/bin/env python3
"""Development-only paired R46 -> R47 vs GCC -O2, includes raw timing samples.

Reference GCC is for comparison only; not involved in Kru build or release runtime.
Same source logic, same i32 modular semantics, same Linux exit syscall.
"""
import argparse, hashlib, json, os, platform, random, statistics, subprocess, tempfile, time
from pathlib import Path
R=Path(__file__).resolve().parents[2]
P=argparse.ArgumentParser(); P.add_argument('--trials',type=int,default=17)
P.add_argument('--out',type=Path,default=R/'evidence/r47/paired.json')
a=P.parse_args()
if not 3<=a.trials<=201:raise SystemExit('invalid --trials')

def cmd(argv,**kw):
    p=subprocess.run([str(x) for x in argv],capture_output=True,**kw)
    if p.returncode:raise RuntimeError(f'{argv} failed: {p.stderr[:500]!r}')
    return p.stdout

def gcc_program(n):
    return ('#include <stdint.h>\n'
      '__attribute__((noinline)) static uint32_t compute(void){uint32_t x=1u;'
      f'for(int i=0;i<{n};i++){{if(x&1u)x+=3u;else x=x*5u+1u;}}return x;}}\n'
      '__attribute__((noreturn)) void _start(void){uint32_t r=compute();'
      '__asm__ __volatile__("mov $60, %%eax; mov %0, %%edi; syscall"'
      ' : : "r"(r) : "rax","rdi","rcx","r11","memory");__builtin_unreachable();}\n')

def kru_program(n):
    return (f'pub fn main()->i32{{var x:=1;var i:=0;while i<{n}{{'
    'if (x & 1) == 1{x=x+3;}else{x=x*5+1;}i=i+1;}ret x;}\n')

def ns(exe):
    t=time.perf_counter_ns()
    p=subprocess.run([str(exe)],stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
    d=time.perf_counter_ns()-t
    if p.returncode<0:raise AssertionError((exe,p.returncode,p.stderr))
    return d/1e6,p.returncode

def meta():
    cgroup=Path('/sys/fs/cgroup/cpu.max')
    cpu='unknown'
    p=Path('/proc/cpuinfo')
    if p.exists():
        for line in p.read_text(errors='replace').splitlines():
            if line.startswith('model name'):
                cpu=line.split(':',1)[1].strip();break
    return {'machine':platform.machine(),'platform':platform.platform(),'cpu_model':cpu,
       'affinity_cpus':sorted(os.sched_getaffinity(0)) if hasattr(os,'sched_getaffinity') else None,
       'cpu_max':cgroup.read_text().strip() if cgroup.exists() else None,
       'gcc':subprocess.run(['gcc','--version'],capture_output=True,text=True).stdout.splitlines()[0]}

result={'metadata':meta(),'workloads':{}}
with tempfile.TemporaryDirectory(prefix='kru-r47-paired-') as d:
    d=Path(d);old=d/'r46-machine.elf'
    cmd([R/'kru','seed-build',R/'tests/r47/r46_machine37.elf.hex',old]);old.chmod(0o700)
    for label,n in [('even_8000000',8_000_000),('odd_8000001',8_000_001)]:
        src=d/'case.kru';mach=d/'case.kmach'; c=d/'case.c'
        src.write_text(kru_program(n));c.write_text(gcc_program(n))
        cmd([R/'kru','source-machine',src,mach])
        payload=mach.read_bytes()
        binaries={'R46':d/'r46.elf','R47':d/'r47.elf','GCC_O2':d/'gcc.elf'}
        binaries['R46'].write_bytes(cmd([old],input=payload))
        binaries['R47'].write_bytes(cmd([R/'build/bootstrap/kru-machine37.elf'],input=payload))
        cmd(['gcc','-O2','-fwrapv','-fno-stack-protector','-nostdlib','-static','-no-pie','-o',binaries['GCC_O2'],c])
        for x in binaries.values():x.chmod(0o700)
        for x in binaries.values():ns(x) # warmup
        samples={k:[] for k in binaries};returns={k:[] for k in binaries}
        rng=random.Random(4700+n)
        for trial in range(a.trials):
            order=list(binaries);rng.shuffle(order)
            for k in order:
                ms,rc=ns(binaries[k]);samples[k].append(ms);returns[k].append(rc)
        if len({returns[k][0] for k in returns})!=1:raise AssertionError(f'{label} exit mismatch: {returns}')
        med={k:statistics.median(v) for k,v in samples.items()}
        result['workloads'][label]={
          'n':n,'samples_ms':samples,'median_ms':med,
          'mad_ms':{k:statistics.median(abs(z-med[k]) for z in v) for k,v in samples.items()},
          'elf_bytes':{k:x.stat().st_size for k,x in binaries.items()},
          'exit_status':{k:returns[k][0] for k in returns}}
        print(f'{label}: '+ ' '.join(f'{k}={v:.3f}ms' for k,v in med.items()),flush=True)
a.out.parent.mkdir(parents=True,exist_ok=True)
a.out.write_text(json.dumps(result,indent=2)+'\n')
