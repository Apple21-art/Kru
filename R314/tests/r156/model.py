"""Development-only counters around real arithmetic; no production instrumentation."""
from pathlib import Path
import subprocess as S,ctypes as C,os
U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t
R=Path(__file__).resolve().parents[2]
def load(root,d):
 bz=Path(os.environ.get('KRU_BZ156_SOURCE',root/'runtime/bigint53/bz_div.c')).read_text();assert bz.count(' if(n<=KRU_BZ_LEAF){')==1;assert bz.count(' size_t need=kru_mp52_scratch_limbs(n);')==1;bz=bz.replace(' if(n<=KRU_BZ_LEAF){',' stat156[2]++;\n if(n<=KRU_BZ_LEAF){',1);bz=bz.replace(' size_t need=kru_mp52_scratch_limbs(n);',' stat156[0]++;\n size_t need=kru_mp52_scratch_limbs(n);',1);(d/'bz.c').write_text(bz)
 src=(root/'runtime/bigint53/kru_bigint53.c').read_text().replace('#include "../math52/toom52.c"','#include "'+str(root/'runtime/math52/toom52.c')+'"').replace('#include "bz_div.c"','#include "'+str(d/'bz.c')+'"');src=src.replace(' for(size_t j=qn;j--;){',' for(size_t j=qn;j--;){stat156[1]++;')
 assert src.count('for(size_t j=qn;j--;){stat156[1]++;')==1
 src='unsigned long stat156[3];\n'+src+'\nint probe2(const limb*a,const limb*b,size_t n,limb*q,limb*r,limb*w,size_t cap){return bz_2n(a,b,n,q,r,w,cap);}\nint probe3(const limb*a,const limb*b,size_t n,limb*q,limb*r,limb*w,size_t cap){return bz_3n(a,b,n,q,r,w,cap);}\n';(d/'a.c').write_text(src);S.run(['gcc','-O2','-march=x86-64','-shared','-fPIC','-DKRU_BZ_STRICT',d/'a.c','-o',d/'a.so'],check=True,capture_output=True);l=C.CDLL(str(d/'a.so'))
 for f in [l.probe2,l.probe3]:f.argtypes=[P,P,Z,P,P,P,Z];f.restype=C.c_int
 return l
def call(l,kind,a,b,n):
 an,bn=(2*n,n) if kind==2 else (3*n,2*n);aa=(U*an).from_buffer_copy(a.to_bytes(an*8,'little'));bb=(U*bn).from_buffer_copy(b.to_bytes(bn*8,'little'));q=(U*n)(*[0x156]*n);r=(U*bn)(*[0x156]*bn);w=(U*(128*n+2))();w[0]=w[-1]=0x156;wp=C.cast(C.byref(w,8),P);counts=(C.c_ulong*3).in_dll(l,'stat156');counts[0]=counts[1]=counts[2]=0;before=bytes(aa),bytes(bb);rc=getattr(l,'probe'+str(kind))(aa,bb,n,q,r,wp,len(w)-2);assert rc==0,(kind,n,rc);assert (int.from_bytes(bytes(q),'little'),int.from_bytes(bytes(r),'little'))==divmod(a,b);assert before==(bytes(aa),bytes(bb)) and w[0]==w[-1]==0x156;return list(counts)
