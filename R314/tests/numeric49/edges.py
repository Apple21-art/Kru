#!/usr/bin/env python3
"""Bit-level low-precision corner conformance for every small destination code.
Independent test dependencies are not used by Kru's normal compiler.
"""
import ctypes as C, sys, numpy as np, ml_dtypes as ml
from pathlib import Path
lib=C.CDLL(str(Path(sys.argv[1]).resolve()))
ptr=lambda x:x.ctypes.data_as(C.c_void_p)
formats=[('f16',np.float16,np.uint16,65536),('bf16',ml.bfloat16,np.uint16,65536),('e4m3fn',ml.float8_e4m3fn,np.uint8,256),('e5m2',ml.float8_e5m2,np.uint8,256)]
for name,dtype,rt,limit in formats:
 codes=np.arange(limit,dtype=rt)
 values=np.empty(limit,dtype=np.float32)
 f=getattr(lib,'kru_lp49_'+name+'_to_f32');f.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];f.restype=C.c_int
 assert f(ptr(codes),ptr(values),limit)==0
 expected=codes.view(dtype).astype(np.float32)
 check=~np.isnan(expected)
 assert np.array_equal(values.view(np.uint32)[check],expected.view(np.uint32)[check]),name
 print(f'{name}: all {limit} decode encodings pass (excluding NaN payload identity)')
 # Every adjacent finite destination FP8 representable pair has an exact
 # midpoint in f32. Test predecessor, tie, successor for round-to-even.
 if rt!=np.uint8:continue
 pos=codes[:limit//2]
 decoded=expected[:limit//2]
 if name=='e4m3fn': decoded=decoded[:127]
 else: decoded=decoded[:124]
 mids=((decoded[:-1].astype(np.float64)+decoded[1:].astype(np.float64))/2).astype(np.float32)
 probes=np.concatenate([np.nextafter(mids,np.float32(-np.inf)),mids,np.nextafter(mids,np.float32(np.inf))])
 signs=np.concatenate([probes,-probes]).astype(np.float32)
 output=np.empty(len(signs),dtype=rt)
 g=getattr(lib,'kru_lp49_f32_to_'+name);g.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];g.restype=C.c_int
 assert g(ptr(signs),ptr(output),len(signs))==0
 reference=signs.astype(dtype).view(rt)
 if not np.array_equal(output,reference):
  i=np.flatnonzero(output!=reference)[:5]
  print(name,'midpoint mismatch',[(float(signs[k]),hex(int(output[k])),hex(int(reference[k]))) for k in i]);raise SystemExit(1)
 print(f'{name}: {len(signs)} midpoint/nextafter cases pass')
# Explicit infinity/NaN policy, signed zero, underflow and saturation.
special=np.array([0.,-0.,np.inf,-np.inf,np.nan,449.,-449.,70000.,61440.,-61440.,2.0**-25,-2.0**-25],dtype=np.float32)
for name,expected in [('f16',[0,0x8000,0x7c00,0xfc00,None,None,None,0x7c00,None,None,0,0x8000]),('e4m3fn',[0,0x80,0x7e,0xfe,0x7f,0x7e,0xfe,0x7e,0x7e,0xfe,0,0x80]),('e5m2',[0,0x80,0x7c,0xfc,0x7e,None,None,0x7c,0x7c,0xfc,0,0x80])]:
 dt=np.uint16 if name=='f16' else np.uint8
 out=np.empty(len(special),dtype=dt);f=getattr(lib,'kru_lp49_f32_to_'+name);f.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];f.restype=C.c_int
 assert f(ptr(special),ptr(out),len(special))==0
 for k,e in enumerate(expected):
  if e is not None: assert out[k]==e,(name,k,hex(int(out[k])),hex(e))
 print(name,'special values validated')
# Force the scalar software fallback despite availability of F16C hardware,
# then compare it against NumPy for each chunk; F16C path triggers only n>=128.
raw=np.random.default_rng(491).integers(0,2**32,size=16384,dtype=np.uint32).view(np.float32)
half=np.empty(len(raw),dtype=np.uint16)
enc=lib.kru_lp49_f32_to_f16;dec=lib.kru_lp49_f16_to_f32
enc.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];enc.restype=C.c_int
dec.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];dec.restype=C.c_int
for off in range(0,len(raw),127):
 sl=raw[off:off+127];dest=half[off:off+127]
 assert enc(ptr(sl),ptr(dest),len(sl))==0
with np.errstate(all='ignore'):reference=raw.astype(np.float16).view(np.uint16)
valid=~np.isnan(raw)
assert np.array_equal(half[valid],reference[valid]), 'fallback half encoder'
print('f16 scalar fallback:',len(raw),'random raw f32 values pass')
# Decode every half bit pattern through <128-element fallback chunks.
allhalf=np.arange(65536,dtype=np.uint16)
back=np.empty(65536,dtype=np.float32)
for off in range(0,len(allhalf),127):
 sl=allhalf[off:off+127];dest=back[off:off+127]
 assert dec(ptr(sl),ptr(dest),len(sl))==0
reference=allhalf.view(np.float16).astype(np.float32)
finite=~np.isnan(reference)
assert np.array_equal(back.view(np.uint32)[finite],reference.view(np.uint32)[finite]),'fallback half decode'
print('f16 scalar fallback: all 65,536 decode patterns pass')

print('EXHAUSTIVE/EDGE R49 PASS')
