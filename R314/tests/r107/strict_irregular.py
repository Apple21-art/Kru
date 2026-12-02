import ctypes as C,random,sys
lib=C.CDLL(sys.argv[1]); U=C.c_uint64;Z=C.c_size_t;P=C.POINTER(U)
f=lib.kru_big53_udivrem;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
sz=lib.kru_big53_fast_div_scratch_limbs;sz.argtypes=[Z,Z];sz.restype=Z
R=random.Random(9033);mask=(1<<64)-1

def make(x,n):return (U*n)(*(x>>(64*i)&mask for i in range(n)))
def val(a,n):return sum(int(a[i])<<(64*i) for i in range(n))
count=0
for bn in [65,66,85,100,127,129,191,200,255,257,301,509,511,512,513,700,999]:
 for an in [bn,bn+1,2*bn,2*bn+1]:
  for j in range(15):
   a=R.getrandbits(64*an);b=R.getrandbits(64*bn)|(1<<(64*(bn-1)))
   aa=make(a,an);bb=make(b,bn);q=make(0,an);r=make(0,bn)
   need=max(sz(an,bn),an+bn+1)
   s=make(0,need)
   rc=f(aa,an,bb,bn,q,an,r,bn,s,need)
   if(rc or val(q,an)!=a//b or val(r,bn)!=a%b):
    print('FAIL',bn,an,j,rc);sys.exit(1)
   count+=1
 print('pass',bn,flush=True)
print('TOTAL',count)
