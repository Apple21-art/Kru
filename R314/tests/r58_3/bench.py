#!/usr/bin/env python3
"""Optional *development-only* Kru vs GCC -O2 scalar microbenchmark.
Python and GCC are not used in the normal Kru build path.
"""
from pathlib import Path
import statistics, subprocess, tempfile, time
root=Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory(prefix='kru-r583-bench-') as temp:
 d=Path(temp)
 x=123456789
 for i in range(5_000_000): x=(x*1664525+1013904223)&0xffffffff
 assert x==808390229
 (d/'bench.kru').write_text(f'pub fn main()->i32{{var x:=123456789u32;var i:=0u32;while i<5000000u32{{x=x*1664525u32+1013904223u32;i+=1u32}}if x=={x}u32{{ret 42}}ret 1}}\n')
 (d/'bench.c').write_text(f'#include <stdint.h>\nint main(void){{uint32_t x=123456789u,i=0;while(i<5000000u){{x=x*1664525u+1013904223u;i++;}}return x=={x}u ? 42 : 1;}}\n')
 subprocess.run([str(root/'kru'),'build',str(d/'bench.kru'),str(d/'kru.elf')],cwd=root,check=True)
 subprocess.run(['gcc','-O2','-fno-lto','-o',str(d/'gcc.elf'),str(d/'bench.c')],check=True)
 for tag,path in [('Kru native',d/'kru.elf'),('GCC -O2',d/'gcc.elf')]:
  timings=[]
  for i in range(11):
   t=time.perf_counter_ns();p=subprocess.run([str(path)],capture_output=True)
   assert p.returncode==42,(tag,p.returncode,p.stderr)
   if i:timings.append((time.perf_counter_ns()-t)/1e6)
  print(f'{tag}: median of 10 runs: {statistics.median(timings):.3f} ms')
 print('Single LCG microbenchmark only; no global speed-parity claim.')
