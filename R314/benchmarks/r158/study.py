"""Private fixed paired study; full-output checks, warm buffers, no CPU simulation timing."""
from pathlib import Path
import subprocess as S,csv,json,hashlib,time,os,platform,ctypes as C
R=Path(__file__).resolve().parents[2];D=R/'build/r158';D.mkdir(parents=True,exist_ok=True);E=R/os.environ.get('KRU_BENCH158_EVIDENCE','evidence/r158');E.mkdir(parents=True,exist_ok=True);sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
S.run(['gcc','-O2',R/'benchmarks/r158/paired.c','-ldl','/usr/lib/x86_64-linux-gnu/libgmp.so.10','-o',D/'paired-study'],check=True)
cases=json.loads((R/'benchmarks/r158/cases.json').read_text())
manifest=dict(address_policy='same output/remainder/scratch addresses for all implementations;5 seed-dependent cacheline offsets',batch_policy='old,new,A/A same max calibrated batch;GMP calibrated separately',additional_clock='CLOCK_THREAD_CPUTIME_ID',observer_binary_sha256=sha(D/'paired-study'),observer_compiler=S.check_output(['gcc','--version'],text=True).splitlines()[0],observer_flags=['-O2','-ldl'],candidate='R158',baseline='R157',cpu=next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),platform=platform.platform(),boot_id=Path('/proc/sys/kernel/random/boot_id').read_text().strip(),candidate_sha256=sha(D/'pinned.o'),baseline_sha256=sha(D/'baseline.o'),observer_sha256=sha(R/'benchmarks/r158/paired.c'),gmp_sha256=sha(Path('/usr/lib/x86_64-linux-gnu/libgmp.so.10')),gmp_version=C.c_char_p.in_dll(C.CDLL('/usr/lib/x86_64-linux-gnu/libgmp.so.10'),'__gmp_version').value.decode(),cases=cases,seeds=5,trials=5,calibration_rounds=2,target_batch_ns=20000000,affinity=0,clock='CLOCK_MONOTONIC_RAW',order='random rotation and forward/reverse per trial',cold_class='warm process; preallocated buffers; no physical cache flush',unknown=['cycles','instructions','cache_misses','energy','peak_rss','GMP_private_scratch'],scope='Kru checked ABI versus GMP mpn valid-input API, identical exact operation and full outputs',start=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime()))
p=E/'study-manifest.json'
if p.exists():
 old=json.loads(p.read_text());assert all(old[k]==manifest[k] for k in manifest if k!='start'),'different experiment cannot resume'
else:p.write_text(json.dumps(manifest,indent=2)+'\n')
for mode,a,b,sh in cases:
 assert sha(D/'pinned.o')==manifest['candidate_sha256'] and sha(D/'baseline.o')==manifest['baseline_sha256']
 out=E/f'study-{mode}-{a}-{b}-s{sh}.csv'
 if out.exists() and len(list(csv.DictReader(out.open())))==100:continue
 env=os.environ.copy();env['KRU_BENCH155_SHIFT']=str(sh)
 p1=S.run(['taskset','-c','0',D/'paired-study',D/'pinned.so',D/'baseline.so',str(mode),str(a),str(b),'5','5','20000000'],check=True,capture_output=True,env=env)
 assert len(list(csv.DictReader(p1.stdout.decode().splitlines())))==100
 tmp=out.with_suffix('.pending');tmp.write_bytes(p1.stdout);tmp.replace(out);out.with_suffix('.log').write_bytes(p1.stderr)
 assert len(list(csv.DictReader(out.open())))==100
 print('PASS',mode,a,b,sh,flush=True)
manifest['finish']=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime());p.write_text(json.dumps(manifest,indent=2)+'\n')
