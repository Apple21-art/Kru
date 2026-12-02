import ctypes as C,sys
from pathlib import Path
l=C.CDLL(str(Path(sys.argv[1]).resolve()));q=l.kru_mp52_speed_scratch_limbs;q.argtypes=[C.c_size_t,C.c_size_t];q.restype=C.c_size_t
ql=l.kru_mp52_lowmem_scratch_limbs;ql.argtypes=q.argtypes;ql.restype=q.restype
assert ql(65536,65536)*8<=6310000,(q(65536,65536)*8,'whole-size root tables remain')
assert q(21505,21505)*8<2100000,'padding still doubles a transform at21505 limbs'
assert q(86017,86017)*8<=8388608,'coefficient bound still forces doubled transform at86017'
print('PASS capped-root workspace at65536 limbs')
