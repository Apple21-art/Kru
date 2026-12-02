"""Instrumented readable BZ originator: copies/leaf widths, never CPU counters."""
from pathlib import Path
import sys,ctypes as C,tempfile,subprocess as S,random,json,hashlib
R=Path(__file__).resolve().parents[2];root=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else R
U=C.c_uint64;Z=C.c_size_t;P=C.POINTER(U);g=random.Random(1583);rows=[]
with tempfile.TemporaryDirectory() as td:
 d=Path(td);bz=(root/'runtime/bigint53/bz_div.c').read_text()
 for a,b in [
 ('static void bz_copy(limb *p,const limb *src,size_t n){','static void bz_copy(limb *p,const limb *src,size_t n){trace158[0]+=n;'),
 ('static void bz_zero(limb *p,size_t n){','static void bz_zero(limb *p,size_t n){trace158[1]+=n;'),
 (' size_t need=kru_mp52_scratch_limbs(n);',' trace158[2]++;\n size_t need=kru_mp52_scratch_limbs(n);'),
 (' if(n<=KRU_BZ_LEAF){',' trace158[3]++;\n if(n<=KRU_BZ_LEAF){trace158[4+n]++;')]:
  assert bz.count(a)==1,(a,bz.count(a));bz=bz.replace(a,b,1)
 (d/'bz.c').write_text(bz)
 src=(root/'runtime/bigint53/kru_bigint53.c').read_text().replace('#include "../math52/toom52.c"','#include "'+str(root/'runtime/math52/toom52.c')+'"').replace('#include "bz_div.c"','#include "'+str(d/'bz.c')+'"')
 src='unsigned long trace158[40];\n'+src;(d/'trace.c').write_text(src)
 S.run(['gcc','-O2','-march=x86-64','-shared','-fPIC','-DKRU_BZ_STRICT',d/'trace.c','-o',d/'trace.so'],check=True,capture_output=True)
 l=C.CDLL(str(d/'trace.so'));f=l.kru_big53_udivrem_compact;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
 query=l.kru_big53_fast_div_scratch_limbs;query.argtypes=[Z,Z];query.restype=Z;st=(C.c_ulong*40).in_dll(l,'trace158')
 for an,bn in [(1029,513),(2053,1025),(8197,4097),(5121,4097),(32773,16385),(3072,2049),(8207,1025)]:
  a=g.getrandbits(an*64)|(1<<(an*64-1));b=g.getrandbits(bn*64)|(1<<(bn*64-1));aa=(U*an).from_buffer_copy(a.to_bytes(an*8,'little'));bb=(U*bn).from_buffer_copy(b.to_bytes(bn*8,'little'))
  sc=max(an+bn+1,query(an,bn));q=(U*(an-bn+1))();r=(U*bn)();w=(U*sc)()
  for i in range(40):st[i]=0
  assert f(aa,an,bb,bn,q,len(q),r,bn,w,sc)==0
  assert (int.from_bytes(bytes(q),'little'),int.from_bytes(bytes(r),'little'))==divmod(a,b)
  rows.append(dict(an=an,bn=bn,bz_copied_limbs=st[0],bz_zeroed_limbs=st[1],bz_multiply_calls=st[2],recursive_2n_calls=st[3],leaf_width_calls={n:st[4+n] for n in range(1,33) if st[4+n]},scratch_bytes=sc*8))
print(json.dumps(dict(scope='Instrumented portable development C, exact Python outputs. Counts exclude non-BZ copying and are not native instruction,traffic or cycle measurements.',source_sha256=hashlib.sha256((root/'runtime/bigint53/bz_div.c').read_bytes()).hexdigest(),rows=rows)))
