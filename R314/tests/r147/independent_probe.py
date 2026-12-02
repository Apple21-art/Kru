import ctypes as C, pathlib, subprocess, random
R=pathlib.Path(str(__import__('pathlib').Path(__file__).resolve().parents[2])); D=pathlib.Path('/tmp/r147-review-independent');D.mkdir(exist_ok=True)
s=(R/'runtime/math52/ntt146.S').read_text().replace('.hidden kru_ntt146_', '#.hidden kru_ntt146_').replace('.hidden kru_ntt147_', '#.hidden kru_ntt147_')
(D/'kernels.S').write_text(s)
subprocess.run(['as','--64','-o',str(D/'kernels.o'),str(D/'kernels.S')],cwd=R,check=True)
subprocess.run(['ld','-shared','-o',str(D/'kernels.so'),str(D/'kernels.o')],check=True)
l=C.CDLL(str(D/'kernels.so'));U=C.c_uint32;P=C.POINTER(U);Z=C.c_size_t;Q=C.c_uint64
assert l.kru_ntt146_available()
root=l.kru_ntt146_roots;root.argtypes=[P,P,Z,P,U,U,U,Q]
slice=l.kru_ntt147_slice;slice.argtypes=[P,P,Z,Z,Z,P,P,U]
rng=random.Random(147990); checks=0
def ptr(a,k):return C.cast(C.byref(a,4*k),P)
for p,g in [(2130706433,3),(2113929217,5)]:
 for h in [8,16,32,128,256,512,1024,2048,8192]:
  rr=pow(g,(p-1)//(2*h),p);step=pow(rr,8,p)
  for groups in [1,2,5]:
   n=2*h*groups;v=[rng.randrange(p) for _ in range(n)];v2=[rng.randrange(p) for _ in range(n)]
   for inverse in [False,True]:
    a=(U*(n+2))(0xdeadbeef,*v,0xdeadbeef);b=(U*(n+2))(0xdeadbeef,*v2,0xdeadbeef)
    seed=(U*8)(*[pow(rr,i,p) for i in range(8)]);cap=min(h,512)
    w=(U*(cap+2))(*([0xbadcafe]*(cap+2)));sh=(U*(cap+2))(*([0xbadcafe]*(cap+2)))
    for j in range(0,h,cap):
     root(ptr(w,1),ptr(sh,1),cap,seed,step,(step<<32)//p,p,(1<<64)//p)
     assert list(w)[1:-1]==[pow(rr,j+i,p) for i in range(cap)]
     assert list(sh)[1:-1]==[(int(w[i+1])<<32)//p for i in range(cap)]
     assert list(seed)==[pow(rr,j+cap+i,p) for i in range(8)]
     slice(ptr(a,j+1),None if inverse else ptr(b,j+1),h,groups,cap,ptr(w,1),ptr(sh,1),p)
     assert w[0]==w[-1]==sh[0]==sh[-1]==0xbadcafe
    for buf,orig in [(a,v)]+([] if inverse else [(b,v2)]):
     expected=[]
     for base in range(0,n,2*h):
      lo=[];hi=[]
      for j in range(h):
       x,y=orig[base+j],orig[base+h+j];wj=pow(rr,j,p)
       if inverse:y=y*wj%p
       lo.append((x+y)%p);hi.append((x-y)*(1 if inverse else wj)%p)
      expected.extend(lo+hi)
     assert list(buf)[1:-1]==expected,(p,h,groups,inverse)
     assert buf[0]==buf[-1]==0xdeadbeef
     checks+=n
print('PASS independent seed progression + paired multi-group tiled forward/inverse;',checks,'checked data lanes; source /tmp/r147_review_probe.py')
# Read pinned query functions only; no products or artifact writes.
lib=C.CDLL(str(R/'build/r146/math52-pinned.so'))
compact=lib.kru_mp52_scratch_limbs;compact.argtypes=[Z];compact.restype=Z
speed=lib.kru_mp52_speed_scratch_limbs;speed.argtypes=[Z,Z];speed.restype=Z
low=lib.kru_mp52_lowmem_scratch_limbs;low.argtypes=[Z,Z];low.restype=Z
smallest=(999,None)
for n in range(1,2097153):
 c=compact(n);a=low(n,n);b=speed(n,n)
 assert a>=c and b>=c,(n,a,b,c)
 assert a<=b,(n,a,b)
print('PASS exhaustive balanced query fallback capacity and lowmem <= speed, 1..2097152 limbs')
