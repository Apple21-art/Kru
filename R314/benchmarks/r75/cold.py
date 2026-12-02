#!/usr/bin/env python3
"""Development-only cache/release recovery timings; OS page cache remains warm."""
from pathlib import Path
import hashlib,json,statistics,subprocess,tempfile,time,shutil,platform
root=Path(__file__).resolve().parents[2]
source=root/'tests/conformance/fixtures/l0_modular.kru'
res={'note':'These are warm-OS-page-cache recovery trials, NOT physical cold-disk start or worst-case guarantees. R0 is first-party native; repair may use Bash/coreutils on exceptional missing release images.','machine':platform.machine(),'trials':{},'times_ms':{}}
with tempfile.TemporaryDirectory(prefix='r75-cold-') as d:
 base=Path(d)/'checkout';base.mkdir()
 for dir in ['compiler','tools']:
  shutil.copytree(root/dir,base/dir)
 shutil.copy2(root/'kru',base/'kru');(base/'kru').chmod(0o755)
 out=Path(d)/'program'
 cmd=[str(base/'kru'),'fast-build',str(source),str(out)]
 def call(args):
  t=time.perf_counter_ns()
  p=subprocess.run(args,cwd=base,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
  elapsed=(time.perf_counter_ns()-t)/1e6
  if p.returncode:raise RuntimeError(f'{args}: {p.returncode} {p.stderr.decode(errors="replace")[-500:]}')
  return elapsed
 baseline=call(cmd);gold=hashlib.sha256(out.read_bytes()).hexdigest()
 def check():
  if hashlib.sha256(out.read_bytes()).hexdigest()!=gold: raise AssertionError('Changed artifact')
 for scenario,n in [('warm',12),('no_reconstructed_cache',12),('missing_fused_image',9),('missing_native_driver',7)]:
  times=[]
  for _ in range(n):
   if scenario=='no_reconstructed_cache': shutil.rmtree(base/'build/bootstrap',ignore_errors=True)
   if scenario=='missing_fused_image': (base/'compiler/prebuilt/kru-fused74.elf').unlink(missing_ok=True)
   if scenario=='missing_native_driver': (base/'kru').unlink(missing_ok=True)
   start=time.perf_counter_ns()
   if scenario=='missing_native_driver':
    call(['bash',str(base/'tools/cli/recover-native75.sh')])
   result=call(cmd)
   elapsed=(time.perf_counter_ns()-start)/1e6
   check();times.append(elapsed if scenario=='missing_native_driver' else result)
  res['times_ms'][scenario]=times
  res['trials'][scenario]=n
  print(scenario,'median',round(statistics.median(times),3),'ms','range',round(min(times),3),round(max(times),3),flush=True)
 path=root/'benchmarks/results/r75/cold-recovery.json'
 path.write_text(json.dumps(res,indent=2)+'\n')
 print(path)
