#!/usr/bin/env python3
"""Reproducible direct-compiler latency and peak RSS measurements.
Test harness requires Python and Linux /usr/bin/time; Kru runtime requires neither.
Compiler selection is developer configured using rebuild_r238_capacity.sh.
Usage: python3 benchmarks/r238_function_capacity.py [samples=5]
"""
import statistics, subprocess, tempfile, sys, time
from pathlib import Path
root=Path(__file__).resolve().parents[1]
counts=(100,250,500)
samples=int(sys.argv[1]) if len(sys.argv)>1 else 5
assert 1 <= samples <= 50
with tempfile.TemporaryDirectory(prefix="kru-r238-bench-") as directory:
 temp=Path(directory)
 print("helpers,total_functions,compile_ms_median,peak_rss_kib_median,executable_bytes")
 for helpers in counts:
  source=temp/f"{helpers}.kru"
  source.write_text("\n".join([f"fn f{i}(x:i32)->i32 {{ret x+1;}}" for i in range(helpers)] + ["fn main()->i32 {var x:i32=3;", *[f"x=f{i}(x);" for i in range(helpers)], "ret x%200;}"]) + "\n")
  durations=[]; peaks=[]; output=temp/f"{helpers}.elf"
  for j in range(samples+1):
   mem=temp/"time.txt"
   output.unlink(missing_ok=True) # native emitter deliberately uses exclusive output creation
   start=time.perf_counter_ns()
   cmd=subprocess.run(['/usr/bin/time','-f','%M','-o',str(mem),str(root/'kru-wide180'),str(source),str(output),'--baseline'],capture_output=True)
   elapsed=(time.perf_counter_ns()-start)/1e6
   if cmd.returncode:
    raise RuntimeError(f"{helpers} functions failed: {cmd.stderr.decode(errors='replace')}")
   run=subprocess.run([output],capture_output=True)
   assert run.returncode==(helpers+3)%200,(helpers,run.returncode)
   if j:
    durations.append(elapsed);peaks.append(int(mem.read_text().strip()))
  print(f"{helpers},{helpers+1},{statistics.median(durations):.3f},{statistics.median(peaks):.0f},{output.stat().st_size}")
