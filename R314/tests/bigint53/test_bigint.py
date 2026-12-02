#!/usr/bin/env python3
import ctypes as C, random, sys, time
sys.set_int_max_str_digits(1000000)
D='/tmp/r53_test.so'
lib=C.CDLL(sys.argv[1] if len(sys.argv)>1 else D)
U=C.c_uint64; P=C.POINTER(U); Z=C.c_size_t; I=C.c_int
lib.kru_big53_udivrem.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];lib.kru_big53_udivrem.restype=I
lib.kru_big53_sdivrem.argtypes=[P,Z,I,P,Z,I,P,Z,C.POINTER(I),P,Z,C.POINTER(I),P,Z];lib.kru_big53_sdivrem.restype=I
lib.kru_big53_add.argtypes=[P,Z,I,P,Z,I,P,Z,C.POINTER(I)];lib.kru_big53_add.restype=I
lib.kru_big53_mul.argtypes=[P,Z,I,P,Z,I,P,Z,C.POINTER(I),P,Z];lib.kru_big53_mul.restype=I
lib.kru_mp52_scratch_limbs.argtypes=[Z];lib.kru_mp52_scratch_limbs.restype=Z
MASK=(1<<64)-1
rng=random.Random(5328)
def arr(x,n):return (U*max(n,1))(*[(x>>(64*i))&MASK for i in range(n)])
def num(a,n):return sum(int(a[i])<<(64*i) for i in range(n))
start=time.time()
tests=0
for n in [1,2,3,4,8,15,16,17,31,32,33,64,65,128,129,256,512,1024,2048]:
 for _ in range(50 if n<=129 else 8):
  an=rng.randint(1,n);bn=rng.randint(1,n)
  a=rng.getrandbits(64*an);b=rng.getrandbits(64*bn) or 1
  aa=arr(a,an);bb=arr(b,bn)
  q=arr(0,an);rem=arr(0,bn);scratch=arr(0,an+bn+1)
  st=lib.kru_big53_udivrem(aa,an,bb,bn,q,an,rem,bn,scratch,an+bn+1)
  assert st==0,(n,st)
  assert (num(q,an),num(rem,bn))==divmod(a,b),(n,an,bn,'div')
  sa=rng.choice([-1,1]);sb=rng.choice([-1,1]);qs=I(888);rs=I(888)
  st=lib.kru_big53_sdivrem(aa,an,sa,bb,bn,sb,q,an,C.byref(qs),rem,bn,C.byref(rs),scratch,an+bn+1)
  assert st==0,(st,n)
  signed_a=sa*a;signed_b=sb*b
  eq=abs(signed_a)//abs(signed_b)*(sa*sb)
  er=signed_a-eq*signed_b
  assert (num(q,an)*(qs.value or 1),num(rem,bn)*(rs.value or 1))==(eq,er),('signed div',n)
  oo=arr(0,max(an,bn)+1);sg=I(77)
  st=lib.kru_big53_add(aa,an,sa,bb,bn,sb,oo,max(an,bn)+1,C.byref(sg))
  assert st==0,(st,n)
  assert num(oo,max(an,bn)+1)*(sg.value or 1)==signed_a+signed_b,('add',n)
  tests+=3
for n in [1,2,4,16,32,33,64,256,512,1024]:
 for _ in range(12 if n<256 else 3):
  a=rng.getrandbits(64*n);b=rng.getrandbits(64*n)
  aa=arr(a,n);bb=arr(b,n);out=arr(0,2*n)
  sn=lib.kru_mp52_scratch_limbs(n);scratch=arr(0,sn);os=I(-44)
  st=lib.kru_big53_mul(aa,n,-1,bb,n,1,out,2*n,C.byref(os),scratch,sn)
  assert st==0,(st,n)
  assert -num(out,2*n)==-(a*b) and os.value==-1,('mul',n)
  tests+=1
# Output safety: zero divisor, insufficient scratch, output/input alias.
for n in [1,2,17,100]:
 a=arr((1<<(64*n))-1,n);b=arr(0,n);q=arr(0xdeadbeef,n);r=arr(0xfeedface,n);scratch=arr(0,2*n+1)
 snap=(list(q),list(r))
 assert lib.kru_big53_udivrem(a,n,b,n,q,n,r,n,scratch,2*n+1)==-3
 assert (list(q),list(r))==snap
 b=arr(123,n)
 assert lib.kru_big53_udivrem(a,n,b,n,q,n,r,n,scratch,2*n)==-4
 assert (list(q),list(r))==snap
 assert lib.kru_big53_udivrem(a,n,b,n,a,n,r,n,scratch,2*n+1)==-2
 assert list(a)==[MASK]*n
 tests+=3
print('R53 Python full-width arithmetic oracle PASS',tests,'cases,',round(time.time()-start,2),'s')
lib.kru_big53_parse.argtypes=[C.c_char_p,Z,P,Z,C.POINTER(I),P,Z];lib.kru_big53_parse.restype=I
lib.kru_big53_format.argtypes=[P,Z,I,C.c_void_p,Z,C.POINTER(Z),P,Z];lib.kru_big53_format.restype=I
for bits in [0,1,32,64,128,255,256,512,1000,2048,8192,65536]:
 for _ in range(12 if bits<=2048 else 2):
  magnitude=rng.getrandbits(bits)
  s=rng.choice([-1,1]) if magnitude else 0
  whole=magnitude*s
  formatted=str(whole).encode();cap=max(1,(bits+63)//64)
  output=arr(0,cap);scratch=arr(0,cap);sig=I(111)
  st=lib.kru_big53_parse(formatted,len(formatted),output,cap,C.byref(sig),scratch,cap)
  assert st==0,('parse',bits,st)
  assert num(output,cap)*(sig.value or 1)==whole
  buf=C.create_string_buffer(len(formatted)+3);w=Z(999)
  st=lib.kru_big53_format(output,cap,sig.value,buf,len(buf),C.byref(w),scratch,cap)
  assert st==0 and w.value==len(formatted) and buf.raw[:w.value]==formatted,('format',bits,st)
  tests+=2
for broken in [b'',b'-',b'2__3',b'_3',b'3_',b'7.8',b'2e3',b'\n3',b'3 4',b'--1']:
 output=(U*2)(0xdeadbeef,0xdeadbeef);scratch=arr(0,2);sign=I(88)
 st=lib.kru_big53_parse(broken,len(broken),output,2,C.byref(sign),scratch,2)
 assert st!=0 and list(output)==[0xdeadbeef]*2 and sign.value==88,(broken,st)
 tests+=1
print('R53 decimal parse/format oracle PASS',tests,'total cases')
