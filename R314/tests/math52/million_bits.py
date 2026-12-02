#!/usr/bin/env python3
"""Compare full 262k/524k/1M-bit products, including odd-limb uneven partitions."""
import ctypes as C,random,sys,time
L=C.CDLL(sys.argv[1]);U=C.c_uint64
L.kru_mp52_mul.argtypes=[C.POINTER(U),C.POINTER(U),C.POINTER(U),C.c_size_t,C.POINTER(U),C.c_size_t]
L.kru_mp52_mul.restype=C.c_int
L.kru_mp52_scratch_limbs.argtypes=[C.c_size_t];L.kru_mp52_scratch_limbs.restype=C.c_size_t
r=random.Random(0xB16B00B5)
for n in (4096,8193,16384):
 a=r.getrandbits(64*n);b=r.getrandbits(64*n)
 aa=(U*n).from_buffer_copy(a.to_bytes(8*n,'little'))
 bb=(U*n).from_buffer_copy(b.to_bytes(8*n,'little'))
 o=(U*(2*n+1))();o[2*n]=0xd3ed1234
 req=L.kru_mp52_scratch_limbs(n);w=(U*(req+1))();w[req]=0x123456789abcdef0
 st=time.perf_counter()
 rc=L.kru_mp52_mul(aa,bb,o,n,w,req)
 assert rc==0 and w[req]==0x123456789abcdef0 and o[2*n]==0xd3ed1234
 got=int.from_bytes(C.string_at(C.addressof(o),16*n),'little')
 assert got==a*b,(n,'product differs')
 print(f'{64*n} bits exact, scratch {req*8/1048576:.2f} MiB, {time.perf_counter()-st:.3f}s')
