import ctypes as C,random,sys,time
p=sys.argv[1];lib=C.CDLL(p);U=C.c_uint64;Z=C.c_size_t;P=C.POINTER(U)
fn=lib.kru_big53_udivrem;fn.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];fn.restype=C.c_int
sz=lib.kru_big53_fast_div_scratch_limbs;sz.argtypes=[Z,Z];sz.restype=Z
rng=random.Random(919)
def arr(v,n):return (U*n)(*(v>>(64*i)&((1<<64)-1) for i in range(n)))
def num(v,n):return sum(int(v[i])<<(64*i) for i in range(n))
count=0;fallback=0
for bn in [64,128,256]:
 for an in [bn,bn+1,bn*2,bn*2+1,bn*3]:
  for j in range(20):
   a=rng.getrandbits(64*an)
   b=rng.getrandbits(64*bn-1)|(1<<(64*(bn-1)))
   aA=arr(a,an);bA=arr(b,bn);q=arr(0,an);r=arr(0,bn)
   capacity=max(sz(an,bn),an+bn+1)
   scratch=arr(0,capacity)
   rc=fn(aA,an,bA,bn,q,an,r,bn,scratch,capacity)
   if (rc,num(q,an),num(r,bn))!=(0,*divmod(a,b)):
    print('FAIL',bn,an,j,rc,'q',num(q,an)==a//b,'r',num(r,bn)==a%b);sys.exit(1)
   count+=1
 print('PASS n',bn,count,flush=True)
print('PASS total',count)
