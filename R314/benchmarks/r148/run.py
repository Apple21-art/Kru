from pathlib import Path
import subprocess as S,json,hashlib,csv,time,platform,ctypes as C
R=Path(__file__).resolve().parents[2];D=R/'build/r148';E=R/'evidence/r148';D.mkdir(parents=True,exist_ok=True);E.mkdir(parents=True,exist_ok=True)
cpu=lambda:next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name'))
boot=lambda:Path('/proc/sys/kernel/random/boot_id').read_text().strip()
old=json.loads((R/'evidence/r147/final-manifest.json').read_text())['shapes']
rect=[(8193,b) for b in [3,17,63,64,65,127,129,257,513,1025,4097]]+[(65537,b) for b in [63,64,65,127,129,257,513,1025,16385,32769]]+[(3*b+7,b) for b in [65,129,513,1025,4097,16385]]+[(b+1,b) for b in [64,65,129,257,512,513,1023]]
mul=list(dict.fromkeys(tuple(x) for x in old+rect))
div=[(2*b+3,b) for b in [1,2,3,7,16,31,33,63,64,65,127,129,255,257,511,513,1023,1025,2049,4097,8193,16385]]+[(8*b+7,b) for b in [3,65,129,513,1025,4097]]+[(b+1,b) for b in [65,513,4097]]+[(b+d,b) for b in [129,513,1025] for d in [1,b//4-1,b//4,b//4+1]]
div=list(dict.fromkeys(div));cases=[(0,a,b) for a,b in mul]+[(mode,a,b) for mode in [1,2] for a,b in div]
S.run(['gcc','-O2',R/'benchmarks/r148/paired.c','-ldl','/usr/lib/x86_64-linux-gnu/libgmp.so.10','-o',D/'paired-final'],check=True)
c=D/'bigint53-pinned.so';b=D/'r147-baseline.so'
S.run([R/'kru','bigint53-object',D/'bigint53-pinned.o'],check=True,capture_output=True);S.run(['ld','-shared','-o',c,D/'bigint53-pinned.o'],check=True)
b.with_suffix('.o').write_bytes(bytes.fromhex((R/'benchmarks/r148/r147-baseline.o.hex').read_text()));S.run(['ld','-shared','-o',b,b.with_suffix('.o')],check=True)
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
m=dict(cpu=cpu(),boot_id=boot(),platform=platform.platform(),cases=cases,seeds=5,trials=3,process_runs=2,target_ns=15000000,affinity=0,clock='CLOCK_MONOTONIC_RAW',ids={'0':'R147','1':'R148','2':'GMP','3':'R148 A/A'},candidate_sha256=sha(D/'bigint53-pinned.o'),baseline_sha256=sha(b.with_suffix('.o')),observer_sha256=sha(R/'benchmarks/r148/paired.c'),gmp_sha256=sha(Path('/usr/lib/x86_64-linux-gnu/libgmp.so.10')),gmp_version=C.c_char_p.in_dll(C.CDLL('/usr/lib/x86_64-linux-gnu/libgmp.so.10'),'__gmp_version').value.decode(),cold_class='warm process, allocated buffers, no hardware cache flush',energy='UNKNOWN',cycles='UNKNOWN',cache_misses='UNKNOWN',peak_rss='UNKNOWN',GMP_scratch='UNKNOWN',start=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime()))
p=E/'final-manifest.json'
if p.exists():
 prev=json.loads(p.read_text());assert all(prev[k]==m[k] for k in ['cpu','boot_id','candidate_sha256','baseline_sha256','observer_sha256','gmp_sha256','gmp_version','cases']),'refuse different host/artifact/matrix resume'
else:p.write_text(json.dumps(m,indent=2)+'\n')
valid={(str(s),str(t),str(k)) for s in range(5) for t in range(3) for k in range(4)}
for process in range(2):
 for mode,a,bb in cases if process==0 else reversed(cases):
  assert cpu()==m['cpu'] and boot()==m['boot_id']
  out=E/f'final-p{process}-{mode}-{a}-{bb}.csv'
  if out.exists():
   rows=list(csv.DictReader(out.open()))
   if len(rows)==60 and {(x['seed'],x['trial'],x['implementation']) for x in rows}==valid:continue
  with out.open('w') as f,out.with_suffix('.log').open('w') as g:S.run(['taskset','-c','0',D/'paired-final',c,b,str(mode),str(a),str(bb),'5','3','15000000'],check=True,stdout=f,stderr=g)
  assert cpu()==m['cpu'] and boot()==m['boot_id'] and len(list(csv.DictReader(out.open())))==60
  print('PASS',process,mode,a,bb,flush=True)
m['finish']=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime());p.write_text(json.dumps(m,indent=2)+'\n')
