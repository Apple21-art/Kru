#!/usr/bin/env python3
"""Build/run the developer C observer against frozen QR object and native LAPACK.
By default only validate numerical agreement; --run enables brief serial timing.
"""
import argparse,hashlib,json,os,pathlib,subprocess,tempfile,datetime
ROOT=pathlib.Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--run',action='store_true');p.add_argument('--iterations',type=int,default=100);p.add_argument('--samples',type=int,default=5);p.add_argument('--shapes',default='8x4,32x16,64x32,128x32');a=p.parse_args()
env=os.environ.copy()
for k in ['OPENBLAS_NUM_THREADS','OMP_NUM_THREADS','MKL_NUM_THREADS','BLIS_NUM_THREADS']:env[k]='1'
with tempfile.TemporaryDirectory() as d:
 d=pathlib.Path(d);obj=d/'qr.o';exe=d/'qr-benchmark';raw=bytes.fromhex((ROOT/'runtime/science164/libkru_science164.o.hex').read_text());obj.write_bytes(raw)
 command=['cc','-O2','-std=c11','-Wall','-Wextra','-Werror','-I'+str(ROOT/'include'),str(ROOT/'tests/r164/qr_benchmark.c'),str(obj),'-l:liblapack.so.3','-l:libblas.so.3','-lm','-o',str(exe)]
 subprocess.run(command,check=True)
 linkage=subprocess.check_output(['ldd',str(exe)],text=True)
 libraries={}
 for line in linkage.splitlines():
  words=line.split()
  if len(words)>2 and words[1]=='=>' and ('lapack' in words[0] or 'blas' in words[0]):
   path=pathlib.Path(words[2]).resolve();libraries[words[0]]={'path':str(path),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}
 results=[]
 for shape in a.shapes.split(','):
  m,n=map(int,shape.split('x'))
  results.append(json.loads(subprocess.check_output([str(exe),str(m),str(n),str(a.iterations if a.run else 0),str(a.samples)],text=True,env=env)))
 cpu=next((line.split(':',1)[1].strip() for line in pathlib.Path('/proc/cpuinfo').read_text().splitlines() if line.startswith('model name')),'unknown')
 print(json.dumps({'observer':'developer C direct native calls; C is not a production originator','utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),'cpu_model':cpu,'cpu_affinity':sorted(os.sched_getaffinity(0)),'object_sha256':hashlib.sha256(raw).hexdigest(),'observer_sha256':hashlib.sha256((ROOT/'tests/r164/qr_benchmark.c').read_bytes()).hexdigest(),'compiler':subprocess.check_output(['cc','--version'],text=True).splitlines()[0],'platform':subprocess.check_output(['uname','-m'],text=True).strip(),'threads':{k:env[k] for k in ['OPENBLAS_NUM_THREADS','OMP_NUM_THREADS','MKL_NUM_THREADS','BLIS_NUM_THREADS']},'libraries':libraries,'contract':'same input shape and dtype; preallocated workspace; input copy included for LAPACK destructive factor/thin-Q and b copy for apply/solve; native includes validation, full span checks, finite scans, workspace copy and atomic output commit; LAPACK uses column-major prepacked input/factors; layout packing excluded on both sides; apply/solve/thin-Q use identical compact factors; median alternating-order batches; no Python wrapper timed','results':results},indent=2))
