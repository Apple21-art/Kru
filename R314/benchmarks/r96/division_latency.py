import ctypes as C,random,time,statistics,sys
U=C.c_uint64;Z=C.c_size_t;P=C.POINTER(U);fn={}
for tag,p in [('r95',sys.argv[1]),('r96',sys.argv[2])]:
 f=C.CDLL(p).kru_big53_udivrem;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;fn[tag]=f
r=random.Random(33231)
for bn,an in [(1537,3074),(2049,4098),(3000,6000),(4096,8192),(8192,16384)]:
 a=(r.getrandbits(64*an-1)|(1<<(64*an-1)));b=r.getrandbits(64*bn-1)|(1<<(64*bn-1))
 A=(U*an)(*(a>>(64*i)&((1<<64)-1) for i in range(an)))
 B=(U*bn)(*(b>>(64*i)&((1<<64)-1) for i in range(bn)))
 Q=(U*an)();R=(U*bn)();S=(U*(an+64*(1<<(bn-1).bit_length())+32))()
 res={t:[] for t in fn}
 for i in range(5):
  for tag in (('r96','r95') if i%2 else ('r95','r96')):
   t=time.perf_counter_ns();rc=fn[tag](A,an,B,bn,Q,an,R,bn,S,len(S));ms=(time.perf_counter_ns()-t)/1e6
   assert rc==0,(tag,rc)
   assert sum(int(Q[k])<<(64*k) for k in range(an))==a//b
   assert sum(int(R[k])<<(64*k) for k in range(bn))==a%b
   res[tag].append(ms)
 print(an*64,bn*64,{tag:round(statistics.median(x),3) for tag,x in res.items()},flush=True)
