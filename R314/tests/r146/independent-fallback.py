import ctypes as C, subprocess as S, tempfile, pathlib,random
R=pathlib.Path(__file__).resolve().parents[2];rng=random.Random(146031)
U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t
with tempfile.TemporaryDirectory(prefix='r146-fallback-') as td:
 d=pathlib.Path(td)
 for family,name in [('math52','kru_mp52'),('bigint53','kru_bigint53')]:
  obj=d/(family+'.o');so=d/(family+'.so')
  S.run(['as','--64','--defsym','KRU_NTT146_TEST_EXPORT=1','-I',R,'-o',obj,R/'runtime'/family/(name+'.S')],check=True)
  S.run(['ld','-shared','-o',so,obj],check=True);l=C.CDLL(str(so));cap=C.c_int.in_dll(l,'kru_ntt146_test_cap');cap.value=0
  f=l.kru_mp52_mul_speed;f.argtypes=[P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
  q=l.kru_mp52_speed_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z
  oq=l.kru_mp52_scratch_limbs;oq.argtypes=[Z];oq.restype=Z
  for a,b in [(1024,1024),(1025,1025),(4097,4097),(21504,21504),(1023,2048),(4095,4096),(2048,1023)]:
   aa=(U*a).from_buffer_copy(rng.randbytes(a*8));bb=(U*b).from_buffer_copy(rng.randbytes(b*8));need=q(a,b);ss=(U*(need+2))();ss[0]=ss[-1]=0xbad;out=(U*(a+b+2))();out[0]=out[-1]=0xbad
   assert a!=b or need>=oq(a)
   assert f(aa,a,bb,b,C.cast(C.byref(out,8),P),a+b,C.cast(C.byref(ss,8),P),need)==0
   assert int.from_bytes(C.string_at(C.byref(out,8),(a+b)*8),'little')==int.from_bytes(bytes(aa),'little')*int.from_bytes(bytes(bb),'little')
   assert out[0]==out[-1]==ss[0]==ss[-1]==0xbad
  print('PASS forced scalar fallback from current pinned assembly:',family,'7 products')
