"""Native exact-query buffers, guard pages, old reservations and atomic errors."""
from pathlib import Path
import ctypes as C,mmap,subprocess as S,tempfile,random,json,os,hashlib
R=Path(__file__).resolve().parents[2];U=C.c_uint64;Z=C.c_size_t;P=C.POINTER(U)
pg=mmap.PAGESIZE;lc=C.CDLL(None);lc.mprotect.argtypes=[C.c_void_p,Z,C.c_int]
def guarded(n,end):
 size=(n*8+pg-1)//pg*pg;m=mmap.mmap(-1,size+2*pg,prot=3);a=C.addressof(C.c_char.from_buffer(m))
 assert lc.mprotect(a,pg,0)==lc.mprotect(a+pg+size,pg,0)==0
 return m,C.cast(a+pg+(size-n*8 if end else 0),P)
def close(m):
 assert lc.mprotect(C.addressof(C.c_char.from_buffer(m)),len(m),3)==0;m.close()
g=random.Random(1584);calls=errors=0;rows=[]
with tempfile.TemporaryDirectory() as td:
 d=Path(td);obj=Path(os.environ['KRU_BIG158_OBJECT']) if os.environ.get('KRU_BIG158_OBJECT') else d/'pinned.o'
 if not os.environ.get('KRU_BIG158_OBJECT'):S.run([R/'kru','bigint53-object',obj],check=True,capture_output=True)
 S.run(['ld','-shared','-z','noexecstack','-o',d/'native.so',obj],check=True)
 lib=C.CDLL(str(d/'native.so'));query=lib.kru_big53_fast_div_scratch_limbs;query.argtypes=[Z,Z];query.restype=Z
 f=lib.kru_big53_udivrem_compact;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
 # Budgets derived before the edit: remove at least the top-level3*n words.
 # The achieved recursive bound is stronger; expectations are not queried
 # from the code under test. Old literal reservations remain legal.
 cases=[(1029,513,89224,102280),(5121,4097,702616,807064),(32773,16385,2914520,3332312)]
 for an,bn,budget,old_bytes in cases:
  need=query(an,bn);assert 0<need*8<=budget,(an,bn,need*8,budget)
  rows.append(dict(an=an,bn=bn,scratch_bytes=need*8,budget_bytes=budget,old_reservation_bytes=old_bytes))
  for shift in [0,63]:
   a=g.getrandbits(64*an)|(1<<(64*an-1));b=(g.getrandbits(64*bn)|(1<<(64*bn-1)))>>shift
   expected=divmod(a,b);qn=an-bn+1;minimum=an+bn+1
   reservations=[need,old_bytes//8]+([minimum] if bn<=4097 else [])
   for end in [False,True]:
    for sc in sorted(set(reservations)):
     sizes=[an,bn,qn,bn,sc];pairs=[guarded(n,end) for n in sizes];aa,bb,q,r,w=[p for m,p in pairs]
     C.memmove(aa,a.to_bytes(an*8,'little'),an*8);C.memmove(bb,b.to_bytes(bn*8,'little'),bn*8)
     for p,n in zip([q,r,w],sizes[2:]):C.memset(p,0xa5,n*8)
     before=C.string_at(aa,an*8),C.string_at(bb,bn*8)
     assert f(aa,an,bb,bn,q,qn,r,bn,w,sc)==0,(an,bn,shift,sc)
     assert (int.from_bytes(C.string_at(q,qn*8),'little'),int.from_bytes(C.string_at(r,bn*8),'little'))==expected
     assert before==(C.string_at(aa,an*8),C.string_at(bb,bn*8));calls+=1
     # These are validation failures, not insufficient optional fast scratch.
     snapshot=[C.string_at(p,n*8) for (m,p),n in zip(pairs,sizes)]
     for args,code in [((aa,an,bb,bn,q,qn-1,r,bn,w,sc),-4),((aa,an,bb,bn,aa,qn,r,bn,w,sc),-2),((aa,an,bb,bn,q,qn,r,bn,w,minimum-1),-4)]:
      assert f(*args)==code and snapshot==[C.string_at(p,n*8) for (m,p),n in zip(pairs,sizes)];errors+=1
     for m,p in pairs:close(m)
 M=(1<<64)-1
 for an,bn in [(M,128),(M,M),(M,M//2),(128,129)]:assert query(an,bn)==0,(an,bn)
 print(json.dumps(dict(guarded_divisions=calls,atomic_errors=errors,overflow_queries=4,rows=rows,object_sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),scope='Actual native compact API; queried buffers and old/minimum reservations, normalization0/63, exact Python divmod, both guard edges. No peak RSS claim.')))
