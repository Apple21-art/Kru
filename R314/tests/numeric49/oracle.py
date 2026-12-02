#!/usr/bin/env python3
"""Independent numerical oracle: runtime code is pure native assembly; Python/NumPy
and ml_dtypes are used here only for test/reference, never for Kru builds.
"""
import ctypes as C, numpy as np, ml_dtypes as ml, random, sys, time
from pathlib import Path
lib=C.CDLL(str(Path(sys.argv[1]).resolve()))
COUNT=150000
rng=np.random.default_rng(49)
inputs=rng.integers(0,2**32,size=COUNT,dtype=np.uint32).view(np.float32)
extra=np.array([0,1,-1,0.0,-0.0,np.inf,-np.inf,65504,65505,70000,448,449,57344,61440,2**-25,2**-24,2**-16,-2**-16,1.00390625],dtype=np.float32)
inputs=np.concatenate([inputs,extra]); n=inputs.size
ptr=lambda x: x.ctypes.data_as(C.c_void_p)
formats=[('f16',np.float16,np.uint16),('bf16',ml.bfloat16,np.uint16),('e4m3fn',ml.float8_e4m3fn,np.uint8),('e5m2',ml.float8_e5m2,np.uint8)]
for name,dtype,rawtype in formats:
 output=np.empty(n,dtype=rawtype)
 fn=getattr(lib,'kru_lp49_f32_to_'+name); fn.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];fn.restype=C.c_int
 st=fn(ptr(inputs),ptr(output),n); assert st==0,(name,st)
 expected=inputs.astype(dtype).view(rawtype)
 valid=np.isfinite(inputs)
 # f16 may saturate to infinity using IEEE while FP8 E4M3FN uses explicit SAT policy.
 if name=='e4m3fn': valid &= np.abs(inputs)<=448
 # NaNs: NaN payload canonicalization need not preserve payload across formats.
 not_nan=valid & ~np.isnan(inputs)
 unequal=(output!=expected)&not_nan
 if unequal.any():
  ix=np.flatnonzero(unequal)[:12];print(name,'ERROR count',unequal.sum(),[(hex(inputs.view(np.uint32)[i]),float(inputs[i]),hex(int(output[i])),hex(int(expected[i]))) for i in ix]);raise SystemExit(1)
 print(name,'encode correct',n,'finite valid',not_nan.sum())
 decoded=np.empty(n,dtype=np.float32)
 inv=getattr(lib,'kru_lp49_'+name+'_to_f32');inv.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];inv.restype=C.c_int
 assert inv(ptr(output),ptr(decoded),n)==0
 ref=output.view(dtype).astype(np.float32)
 mismatch=(decoded.view(np.uint32)!=ref.view(np.uint32)) & ~np.isnan(ref)
 if mismatch.any():
  ix=np.flatnonzero(mismatch)[:8]
  print(name,'DECODE ERROR',mismatch.sum(),[(hex(int(output[i])),float(decoded[i]),float(ref[i])) for i in ix]);raise SystemExit(1)
 # Decode all byte/word representations for entire FP8 space.
 if rawtype==np.uint8:
  codes=np.arange(256,dtype=np.uint8); dec=np.empty(256,dtype=np.float32)
  assert inv(ptr(codes),ptr(dec),256)==0
  ref=codes.view(dtype).astype(np.float32)
  bad=(dec.view(np.uint32)!=ref.view(np.uint32)) & ~np.isnan(ref)
  assert not bad.any(),(name,np.flatnonzero(bad))
 print(name,'decode correct')
 # overlap errors and pointer wrapping must not corrupt output.
 dst=np.full(10,0x55,dtype=np.uint8)
 assert fn(ptr(dst),ptr(dst),1)==-2
 assert np.all(dst==0x55)
 assert fn(None,None,0)==0
 assert fn(None,ptr(dst),1)==-1
 assert fn(C.c_void_p(0xffffffffffffffff),ptr(dst),1)==-1
 assert fn(ptr(dst),C.c_void_p(0xffffffffffffffff),1)==-1
 assert fn(ptr(dst),ptr(dst),0)==0
print('conversion oracle PASS')
for sign in ('i4','u4'):
 pack=getattr(lib,'kru_lp49_pack_'+sign); unpack=getattr(lib,'kru_lp49_unpack_'+sign)
 for f in (pack,unpack):f.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];f.restype=C.c_int
 for n in [0,1,2,3,17,255,256,65537]:
  low=-8 if sign=='i4' else 0
  high=8 if sign=='i4' else 16
  a=rng.integers(low,high,size=n,dtype=np.int8 if sign=='i4' else np.uint8)
  packed=np.full((n+1)//2,0xa5,dtype=np.uint8)
  restored=np.empty_like(a)
  assert pack(ptr(a),ptr(packed),n)==0
  assert unpack(ptr(packed),ptr(restored),n)==0
  assert np.array_equal(a,restored)
  if n&1:assert packed[-1]<16
 # failure prevalidation must not modify output
 a=np.array([0,1,5,22,3],dtype=np.int8); out=np.full(3,0xa5,dtype=np.uint8)
 assert pack(ptr(a),ptr(out),len(a))==-3
 assert np.all(out==0xa5)
 print(sign,'pack/unpack PASS')
print('ALL R49 ORACLE PASS')
