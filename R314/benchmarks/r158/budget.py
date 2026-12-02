"""Matched public scratch limits, same ctypes call path; Python oracle outside timing."""
from pathlib import Path
import ctypes as C,subprocess as S,random,time,json,csv,math,statistics as T,hashlib
R=Path(__file__).resolve().parents[2];D=R/'build/r158-budget';D.mkdir(parents=True,exist_ok=True);E=R/'evidence/r158'
cases=[(1029,513,96*1024),(2053,1025,192*1024),(4101,2049,384*1024),(8197,4097,768*1024),(16389,8193,1536*1024),(32773,16385,3*1024*1024),(5121,4097,768*1024),(11999,7777,1536*1024),(1029,513,64*1024),(1029,513,128*1024),(32773,16385,2*1024*1024),(32773,16385,4*1024*1024)]
U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
obj=D/'new.o';S.run([R/'kru','bigint53-object',obj],check=True,capture_output=True);old=R/'benchmarks/r158/r157-baseline.o'
manifest=dict(cpu=next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),core_sha256=sha(obj),baseline_sha256=sha(old),cases=[list(x) for x in cases],seeds=5,trials=3,clock='perf_counter_ns;ctypes overhead included',scope='Same common a/b/q/r/work addresses within each seed, one call per observation, fixed caller-provided scratch only. Python exact divmod outside timing. No GMP resource/peak-RSS/process-startup claim.')
out=E/'budget-raw.csv'
if out.exists():
 prior=json.loads((E/'budget-manifest.json').read_text());assert all(prior[k]==manifest[k] for k in ['core_sha256','baseline_sha256','cases']) and prior.get('complete'),'incomplete/different budget study';raise SystemExit(0)
libs=[];f=[];qf=[]
for name,p in [('old',old),('new',obj)]:
 so=D/(name+'.so');S.run(['ld','-shared','-z','noexecstack','-o',so,p],check=True);l=C.CDLL(str(so));libs.append(l)
 g=l.kru_big53_udivrem_compact;g.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];g.restype=C.c_int;f.append(g)
 query=l.kru_big53_fast_div_scratch_limbs;query.argtypes=[Z,Z];query.restype=Z;qf.append(query)
f.append(f[1]);rows=[];summary=[]
for an,bn,budget in cases:
 required=[qf[j](an,bn)*8 for j in [0,1]];assert budget//8>=an+bn+1
 rng=random.Random(1589+an+budget);case=[]
 for seed in range(5):
  a=rng.getrandbits(64*an)|(1<<(64*an-1));b=rng.getrandbits(64*bn)|(1<<(64*bn-1));expected=divmod(a,b)
  aa=(U*an).from_buffer_copy(a.to_bytes(an*8,'little'));bb=(U*bn).from_buffer_copy(b.to_bytes(bn*8,'little'));qn=an-bn+1;qo=(U*qn)();ro=(U*bn)();work=(U*(budget//8))();args=(aa,an,bb,bn,qo,qn,ro,bn,work,len(work))
  for fn in f[:2]:assert fn(*args)==0
  for trial in range(3):
   order=[0,1,2];rng.shuffle(order)
   for j in order:
    start=time.perf_counter_ns();rc=f[j](*args);elapsed=time.perf_counter_ns()-start
    assert rc==0 and (int.from_bytes(bytes(qo),'little'),int.from_bytes(bytes(ro),'little'))==expected,(an,bn,budget,seed,trial,j,rc)
    row=dict(an=an,bn=bn,budget_bytes=budget,seed=seed,trial=trial,implementation=j,wall_ns=elapsed);rows.append(row);case.append(row)
 def ratio(n,d):
  v=[]
  for seed in range(5):
   p={(x['trial'],x['implementation']):x['wall_ns'] for x in case if x['seed']==seed};v.append(T.mean(math.log(p[t,n]/p[t,d]) for t in range(3)))
  avg=T.mean(v);half=2.7764451051977987*T.stdev(v)/math.sqrt(5);return math.exp(avg),[math.exp(avg-half),math.exp(avg+half)]
 ratio_old,ci=ratio(1,0);aa,aci=ratio(2,1)
 summary.append(dict(an=an,bn=bn,budget_bytes=budget,required_query_bytes=required,recursive_fits=[bool(n and n<=budget) for n in required],new_old=ratio_old,ci95=ci,aa=aa,aa_ci95=aci));print(summary[-1],flush=True)
manifest['complete']=True

tmp=out.with_suffix('.pending')
with tmp.open('w') as h:
 w=csv.DictWriter(h,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
tmp.replace(out);(E/'budget-analysis.json').write_text(json.dumps(dict(scope=manifest['scope'],method='Student-t95% on5 seed mean paired-log-ratio blocks,df4,unadjusted, no family CI or physical replication',rows=summary),indent=2)+'\n')

(E/'budget-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
