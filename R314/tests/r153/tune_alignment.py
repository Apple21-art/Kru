"""Replace4x4 with2x8: bounded forced-SSE2 schedule study on real host."""
from pathlib import Path
import ctypes as C,subprocess as S,random,json,statistics as st,math,sys,os,hashlib
cap=int(sys.argv[1]);variant=os.environ.get("KRU_PACK_VARIANT","final");candidate=Path(os.environ.get("KRU_PACK_SOURCE",str(Path(__file__).resolve().parents[2]/"runtime/linalg152/linalg152.S")))
from tests.r152.test_matrix import View
R=Path(__file__).resolve().parents[2];D=R/('build/r153-pack-'+variant+'-'+str(cap));D.mkdir(parents=True,exist_ok=True);libs={}
for name,src in [('old',R/'tests/r153/baselines/no-align.S'),('new',candidate)]:
 S.run(['as','--64','--defsym','LA153_MAX_ISA='+str(cap),'-o',D/f'{name}.o',src],check=True);S.run(['ld','-shared','-z','noexecstack','-o',D/f'{name}.so',D/f'{name}.o'],check=True);libs[name]=C.CDLL(str(D/f'{name}.so'))
S.run(['gcc','-O3','-shared','-fPIC','-o',D/'h.so',R/'tests/r152/bench.c'],check=True);h=C.CDLL(str(D/'h.so'));vp=C.POINTER(View);h.batch.argtypes=[C.c_void_p,vp,vp,vp,C.c_void_p,C.c_size_t,C.c_uint,C.c_uint64];h.batch.restype=C.c_uint64;rng=random.Random(153);rows=[];raw=[]
for m,n,k in [(2,8,3),(8,16,8),(31,33,17),(64,64,64),(127,129,65),(128,128,128),(256,256,256),(512,512,512),(1024,16,128),(16,1024,128),(256,17,257),(17,256,257)]:
 a=(C.c_double*(m*k))(*(1/8 for _ in range(m*k)));b=(C.c_double*(k*n))(*(1/4 for _ in range(k*n)));c=(C.c_double*(m*n))();av=View(C.addressof(a),len(a),0,m,k,k,1);bv=View(C.addressof(b),len(b),0,k,n,n,1);cv=View(C.addressof(c),len(c),0,m,n,n,1)
 w=C.create_string_buffer(16384)
 def call(name,reps):return h.batch(libs['new' if name=='aa' else name].kru_la_f64_matmul,C.byref(cv),C.byref(av),C.byref(bv),w,16384,1,reps)
 reps={}
 for name in ['old','new','aa']:
  t=call(name,1);assert t;assert all(x==k/32 for x in c);reps[name]=max(1,min(100000,int(8e6/t)))
 logs=[];aa=[]
 for seed in range(5):
  p=[];q=[]
  for trial in range(5):
   order=['old','new','aa'];rng.shuffle(order);block={}
   for name in order:
    t=call(name,reps[name])/reps[name];block[name]=t;raw.append(dict(shape=[m,n,k],seed=seed,trial=trial,method=name,ns=t))
   p.append(math.log(block['new']/block['old']));q.append(math.log(block['aa']/block['new']))
  logs.append(st.mean(p));aa.append(st.mean(q))
 def ci(v):
  d=2.7764451051977987*st.stdev(v)/math.sqrt(5);z=st.mean(v);return [math.exp(z-d),math.exp(z+d)]
 row=dict(shape=[m,n,k],ratio=math.exp(st.mean(logs)),interval95=ci(logs),aa_interval95=ci(aa));rows.append(row);print(row,flush=True)
(R/('evidence/r153/tune-alignment-'+variant+'-'+str(cap)+'.json')).write_text(json.dumps(dict(candidate_sha256=hashlib.sha256(candidate.read_bytes()).hexdigest(),scope=f'Same physical EPYC,pinnedCPU,forcedISA{cap}.5seedblocksx5trials,Studenttlogratio df4;8msbatches,alloutputschecked. Not Core2 physical timing.',rows=rows,raw=raw),indent=2)+'\n')
