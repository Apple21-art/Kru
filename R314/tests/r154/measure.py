"""Frozen R154/R153 paired native timing; persist raw samples after each case."""
import os
os.environ['OPENBLAS_NUM_THREADS']='1';os.environ['OPENBLAS_CORETYPE']='SKYLAKEX'
from pathlib import Path
import ctypes as C,subprocess as S,random,statistics as st,math,json,hashlib,platform,importlib.util
from tests.r152.test_matrix import View
R=Path(__file__).resolve().parents[2];D=R/'build/r154-bench';D.mkdir(parents=True,exist_ok=True);os.sched_setaffinity(0,{min(os.sched_getaffinity(0))})
validation=os.environ.get('KRU_LA154_STUDY')=='holdout';sources={'old':R/'tests/r154/baselines/r153.S','new':R/'runtime/linalg152/linalg152.S'};hashes={n:hashlib.sha256(p.read_bytes()).hexdigest() for n,p in sources.items()};assert hashes['new']=='d5f6c4759f776c7d5b6453ada38955a0c96b202eba454abf37ed189b7129c8d2'
libs={}
for era,p in sources.items():
 for cap in (0,1,2):
  n=era+str(cap);S.run(['as','--64','--defsym',f'LA153_MAX_ISA={cap}','-o',D/(n+'.o'),p],check=True,capture_output=True);S.run(['ld','-shared','-z','noexecstack','--build-id=none','-o',D/(n+'.so'),D/(n+'.o')],check=True,capture_output=True);libs[n]=C.CDLL(str(D/(n+'.so')))
S.run(['gcc','-O3','-shared','-fPIC','-o',D/'batch.so',R/'tests/r152/bench.c'],check=True,capture_output=True);h=C.CDLL(str(D/'batch.so'));vp=C.POINTER(View);h.batch.argtypes=[C.c_void_p,vp,vp,vp,C.c_void_p,C.c_size_t,C.c_uint,C.c_uint64];h.batch.restype=C.c_uint64;h.batch_blas.argtypes=[C.c_void_p,vp,vp,vp,C.c_uint64];h.batch_blas.restype=C.c_uint64
spec=importlib.util.find_spec('numpy');bp=next((Path(spec.origin).parent.parent/'numpy.libs').glob('*openblas*.so'));ob=C.CDLL(str(bp))
def sym(n):return getattr(ob,'scipy_'+n+'64_') if hasattr(ob,'scipy_'+n+'64_') else getattr(ob,n)
sym('openblas_set_num_threads')(1);sym('openblas_get_num_threads').restype=C.c_int;assert sym('openblas_get_num_threads')()==1
for n in ('config','corename'):sym('openblas_get_'+n).restype=C.c_char_p
bf=sym('cblas_dgemm')
main=[(1,1,1),(2,3,5),(8,16,8),(16,16,16),(31,33,17),(64,64,64),(127,129,65),(128,128,128),(257,129,193),(256,256,256),(512,512,512),(768,768,768),(1024,16,128),(16,1024,128),(256,17,257),(17,256,257)]
extra=[(3,5,19),(5,7,31),(7,9,33),(9,15,63),(15,17,65),(17,31,67),(23,47,97),(33,65,127),(65,63,129),(95,97,95),(129,127,131),(193,257,129),(63,7,257),(255,9,129),(65,15,513),(257,31,255),(127,33,257),(15,257,129),(31,511,65),(7,129,257),(3,1024,63),(1023,3,65),(128,129,128),(129,128,128)]
held=[(6,11,37),(11,19,73),(29,43,89),(37,67,101),(61,71,137),(97,139,173),(131,197,211),(257,263,127),(513,5,97),(129,11,383),(5,769,191),(23,521,37),(511,513,511),(1024,1024,1024)]
cases=held if validation else main+extra;methods=['old2','new2','aa','openblas'] if validation else ['old0','old1','old2','new0','new1','new2','aa','openblas'];pairs=[('wide','new2','old2'),('blas','new2','openblas'),('aa','aa','new2')]
if not validation:pairs=[('sse2','new0','old0'),('avx','new1','old1')]+pairs
raw=[];rows=[];rng=random.Random(154);out=R/('evidence/r154/holdout.json' if validation else 'evidence/r154/measure.json')
meta=dict(scope='Same physical host,five independent input seeds xfive randomized trials,target8ms native batches,max100000reps;full dyadic outputs checked. Studentt95% on5seed-block mean log ratios,df4,normality/independence assumptions,no multiplicity correction. No physical alternate-CPU timing.',history='Raw pre-cleanupR154samples lost. This is fresh retained replay on hash-identical code.40cases informed earlier tuning;14validation cases originally registered on frozen code and have caused no performance edits.',host=platform.platform(),cpu=next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),affinity=sorted(os.sched_getaffinity(0)),sources=hashes,blas_sha256=hashlib.sha256(bp.read_bytes()).hexdigest(),blas_config=sym('openblas_get_config')().decode(),blas_core=sym('openblas_get_corename')().decode(),blas_threads_observed=sym('openblas_get_num_threads')(),gcc=S.check_output(['gcc','--version'],text=True).splitlines()[0])
def save(status):
 out.write_text(json.dumps(dict(**meta,status=status,rows=rows,raw=raw),indent=2)+'\n')
for ix,(m,n,k) in enumerate(cases):
 samples={x:[] for x in methods};blocks=[]
 for seed in range(5):
  g=random.Random(seed+154);a=(C.c_double*(m*k))(*(g.randrange(-8,9)/8 for _ in range(m*k)));b=(C.c_double*(k*n))(*(g.randrange(-8,9)/8 for _ in range(k*n)));c=(C.c_double*(m*n))();av=View(C.addressof(a),len(a),0,m,k,k,1);bv=View(C.addressof(b),len(b),0,k,n,n,1);cv=View(C.addressof(c),len(c),0,m,n,n,1);w=C.create_string_buffer(16384)
  def call(n,reps):
   if n=='openblas':return h.batch_blas(bf,C.byref(cv),C.byref(av),C.byref(bv),reps)
   return h.batch(libs['new2' if n=='aa' else n].kru_la_f64_matmul,C.byref(cv),C.byref(av),C.byref(bv),w,16384,1,reps)
  call('openblas',1);want=bytes(c);reps={};seedlogs={x:[] for x,_,_ in pairs}
  for n_ in methods:
   t=call(n_,1);assert t and bytes(c)==want,([m,n,k],n_);reps[n_]=max(1,min(100000,int(8e6/t)))
  for trial in range(5):
   order=methods.copy();rng.shuffle(order);q={}
   for n_ in order:
    ns=call(n_,reps[n_])/reps[n_];assert ns>0;q[n_]=ns;samples[n_].append(ns);raw.append(dict(shape=[m,n,k],seed=seed,trial=trial,method=n_,reps=reps[n_],ns=ns))
   for key,x,y in pairs:seedlogs[key].append(math.log(q[x]/q[y]))
  blocks.append({key:st.mean(v) for key,v in seedlogs.items()})
 med={key:st.median(v) for key,v in samples.items()};comp={}
 for key,x,y in pairs:
  v=[z[key] for z in blocks];mu=st.mean(v);delta=2.7764451051977987*st.stdev(v)/math.sqrt(5);comp[key]=dict(median_ratio=med[x]/med[y],paired_geomean=math.exp(mu),interval95=[math.exp(mu-delta),math.exp(mu+delta)])
 rows.append(dict(shape=[m,n,k],family='validation' if validation else ('main' if ix<16 else 'additional'),median_ns=med,comparisons=comp));save('IN_PROGRESS');print([m,n,k],{x:round(v['median_ratio'],3) for x,v in comp.items()},flush=True)
summary={}
for family in (('validation','all') if validation else ('main','additional','all')):
 selected=[x for x in rows if family=='all' or x['family']==family];summary[family]={}
 for key,_,_ in pairs:
  q=[x['comparisons'][key] for x in selected];summary[family][key]=dict(geometric_median_ratio=math.exp(st.mean(math.log(x['median_ratio']) for x in q)),lower_medians=sum(x['median_ratio']<1 for x in q),intervals_below_one=sum(x['interval95'][1]<1 for x in q),intervals_above_one=sum(x['interval95'][0]>1 for x in q),worst_median_ratio=max(x['median_ratio'] for x in q))
meta['summary']=summary;save('PASS');print(json.dumps(summary),flush=True)
