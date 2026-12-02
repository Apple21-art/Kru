#!/usr/bin/env python3
"""Host-only reproducible R249 end-to-end compilation timing; not a compiler dependency."""
import pathlib,subprocess,tempfile,time,statistics,random,csv,argparse,resource
ROOT=pathlib.Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser();parser.add_argument('--samples',type=int,default=60);parser.add_argument('--output',default='benchmarks/r249/timings.csv');args=parser.parse_args()
with tempfile.TemporaryDirectory(prefix='r249bench-') as t:
 d=pathlib.Path(t)
 samples={
  'tiny':'fn main()->i32 {ret 41;}\n',
  'recursive':'fn count(n:i32)->i32 {if n==0 {ret 0;} ret 1+count(n-1);}\nfn main()->i32 {ret count(70);}\n',
  'helpers501':'fn main()->i32 {ret f0(37);}\n'+''.join(f'fn f{i}(a:i32)->i32 {{ret '+(f'f{i+1}(a);' if i<499 else 'a;')+'}\n' for i in range(500))
 }
 modes=['wide-native','ssa-wide-native','build']
 data=[];rnd=random.Random(249)
 for name,src in samples.items():
  path=d/f'{name}.kru';path.write_text(src)
  # Warm per command before interleaved trials
  for mode in modes:
   for _ in range(5):
    out=d/f'{name}_{mode}.elf';out.unlink(missing_ok=True)
    p=subprocess.run([ROOT/'kru',mode,path,out],capture_output=True)
    if p.returncode: raise RuntimeError(f'{name}/{mode}: {p.stderr!r}')
  for i in range(args.samples):
   order=modes.copy();rnd.shuffle(order)
   for mode in order:
    out=d/f'{name}_{mode}.elf';out.unlink(missing_ok=True)
    start=time.perf_counter_ns()
    p=subprocess.run([ROOT/'kru',mode,path,out],capture_output=True)
    elapsed=time.perf_counter_ns()-start
    if p.returncode: raise RuntimeError(f'{name}/{mode}: {p.stderr!r}')
    data.append((name,mode,i,elapsed/1e6,out.stat().st_size))
  print(name,', '.join(f'{mode}: {statistics.median(x[3] for x in data if x[0]==name and x[1]==mode):.3f} ms' for mode in modes),flush=True)
 path=ROOT/args.output;path.parent.mkdir(parents=True,exist_ok=True)
 with path.open('w',newline='') as f:
  w=csv.writer(f);w.writerow(['workload','command','iteration','elapsed_ms','elf_bytes']);w.writerows(data)
 print('saved',path)
