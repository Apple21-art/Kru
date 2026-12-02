"""Whole-call operation counts on readable development originators;not cycle estimates."""
from pathlib import Path
import tempfile,ctypes as C,random,json
from tests.r156.model import load,R,U,P,Z
rows=[];g=random.Random(1563)
with tempfile.TemporaryDirectory() as td:
 d=Path(td);libs=[]
 for root in [R.parent/'Kru-R155',R]:
  out=d/root.name;out.mkdir();libs.append(load(root,out))
 for an,bn in [(1029,513),(2053,1025),(8197,4097),(32773,16385),(3072,2049),(5121,4097),(8207,1025)]:
  a=g.getrandbits(an*64)|(1<<(an*64-1));b=g.getrandbits(bn*64)|(1<<(bn*64-1));aa=(U*an).from_buffer_copy(a.to_bytes(an*8,'little'));bb=(U*bn).from_buffer_copy(b.to_bytes(bn*8,'little'));counts=[]
  for l in libs:
   f=l.kru_big53_udivrem_compact;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;query=l.kru_big53_fast_div_scratch_limbs;query.argtypes=[Z,Z];query.restype=Z;sc=max(an+bn+1,query(an,bn));q=(U*(an-bn+1))();r=(U*bn)();w=(U*sc)();stat=(C.c_ulong*3).in_dll(l,'stat156');stat[0]=stat[1]=stat[2]=0;assert f(aa,an,bb,bn,q,len(q),r,bn,w,sc)==0;assert (int.from_bytes(bytes(q),'little'),int.from_bytes(bytes(r),'little'))==divmod(a,b);counts.append(dict(multiply_calls=stat[0],quotient_digit_steps=stat[1],recursive_2n_calls=stat[2],scratch_bytes=sc*8))
  row=dict(an=an,bn=bn,baseline=counts[0],candidate=counts[1]);rows.append(row)
print(json.dumps(dict(scope='Instrumented portable development C,exact Python outputs. Counts are not timings,ISA proofs or CPU/memory counters.',rows=rows)))
