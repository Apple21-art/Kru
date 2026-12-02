import ctypes as C,sys,random
l=C.CDLL(sys.argv[1]);U=C.c_uint64;P=C.POINTER(U);f=l.probe;f.argtypes=[P,P,C.c_size_t,U];f.restype=C.c_int;r=random.Random(148)
for n in range(1,36):
 for mode in range(8):
  q=[0,1,(1<<64)-1,r.getrandbits(64)][mode%4];v=(1<<(64*n))-1 if mode<4 else r.getrandbits(n*64);x=[0,(1<<(64*(n+1)))-1,r.getrandbits((n+1)*64)][mode%3]
  a=(U*(n+1)).from_buffer_copy(x.to_bytes((n+1)*8,'little'));b=(U*n).from_buffer_copy(v.to_bytes(n*8,'little'));rc=f(a,b,n,q)
  assert rc==int(x<q*v) and int.from_bytes(bytes(a),'little')==(x-q*v)%(1<<(64*(n+1)))
