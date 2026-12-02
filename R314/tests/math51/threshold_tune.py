import ctypes as c,sys,random,time,statistics
L=c.c_uint64;P=c.POINTER(L);N=c.c_size_t
fns={}
for item in sys.argv[1:]:
 name,path=item.split('=');lib=c.CDLL(path); f=lib.kru_mp51_mul;f.argtypes=[P,P,P,N,P,N];f.restype=c.c_int
 g=lib.kru_mp51_scratch_limbs;g.argtypes=[N];g.restype=N
 fns[name]=(f,g)
r=random.Random(55)
for n in (33,48,64,96,128,256,512,1024,2048,4096):
 a=(L*n)(*(r.getrandbits(64) for _ in range(n)));b=(L*n)(*(r.getrandbits(64) for _ in range(n)))
 fdata={}
 for k,(f,g) in fns.items():
  sn=g(n);out=(L*(2*n))();sc=(L*max(1,sn))()
  assert f(a,b,out,n,sc,sn)==0
  fdata[k]=(f,sn,out,sc,[])
 loops=150 if n<=128 else 40 if n<=512 else 8 if n<=2048 else 4
 for turn in range(7):
  names=list(fdata);r.shuffle(names)
  for k in names:
   f,sn,out,sc,tt=fdata[k]
   t=time.perf_counter_ns()
   for _ in range(loops):f(a,b,out,n,sc,sn)
   tt.append((time.perf_counter_ns()-t)/loops)
 med={k:round(statistics.median(data[-1])/1000,2) for k,data in fdata.items()}
 print(n,med,'best',min(med,key=med.get),flush=True)
