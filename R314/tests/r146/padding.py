#!/usr/bin/env python3
"""One extra input limb must not double transform workspace at these boundaries.
Fixed16-digit padding caused this observed regime regression; adaptation fixes it.
"""
import ctypes as C,sys
from pathlib import Path
l=C.CDLL(str(Path(sys.argv[1]).resolve()));q=l.kru_mp52_speed_scratch_limbs
q.argtypes=[C.c_size_t,C.c_size_t];q.restype=C.c_size_t
for n in [16384,32768,65536,131072,262144]:
 assert q(n+1,n+1)<=q(n,n),(n,q(n,n),q(n+1,n+1))
print('PASS adaptive digit padding at five observed boundaries')
