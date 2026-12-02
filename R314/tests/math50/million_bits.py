#!/usr/bin/env python3
"""Exact 1,048,576-bit add/sub/div-u64 (no internal allocation)."""
import ctypes as C, os, sys
U=C.c_uint64; N=16384
lib=C.CDLL(sys.argv[1]); P=C.POINTER(U)
for name in ('add','sub'):
 f=getattr(lib,'kru_mp50_'+name);f.argtypes=[P,P,P,C.c_size_t];f.restype=C.c_int
f=lib.kru_mp50_div_word;f.argtypes=[P,P,C.c_size_t,U,P];f.restype=C.c_int
raw_a=os.urandom(8*N);raw_b=os.urandom(8*N)
a=(U*N).from_buffer_copy(raw_a);b=(U*N).from_buffer_copy(raw_b)
x=int.from_bytes(raw_a,'little');y=int.from_bytes(raw_b,'little'); mask=(1<<(64*N))-1
out=(U*N)()
assert lib.kru_mp50_add(a,b,out,N)==int(x+y>mask)
assert bytes(out)==((x+y)&mask).to_bytes(8*N,'little')
assert lib.kru_mp50_sub(a,b,out,N)==int(x<y)
assert bytes(out)==((x-y)&mask).to_bytes(8*N,'little')
rem=U()
assert lib.kru_mp50_div_word(a,out,N,10,C.byref(rem)) ==0
assert bytes(out)==(x//10).to_bytes(8*N,'little') and rem.value==x%10
print('R50 1,048,576-bit arithmetic: three full-width comparisons passed')
