"""Independent integer model, poison/canary memory and shape-dispatch checks."""
import ctypes as C,random,sys,json
from pathlib import Path
U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;rng=random.Random(148);MASK=(1<<64)-1;SENT=0xC148CAFE
l=C.CDLL(str(Path(sys.argv[1]).resolve()));counts={}
def buf(n,value=0):
 a=(U*(n+2))();a[0]=a[-1]=SENT
 for j in range(1,n+1):a[j]=value
 return a,C.cast(C.byref(a,8),P)
def inp(x,n):return(U*max(1,n)).from_buffer_copy(x.to_bytes(max(1,n)*8,'little'))
def val(p,n):return int.from_bytes(C.string_at(p,n*8),'little')
for profile in ([] if len(sys.argv)>2 and sys.argv[2]=='--division-only' else ['speed','lowmem']):
 q=getattr(l,'kru_mp52_'+profile+'_scratch_limbs');q.argtypes=[Z,Z];q.restype=Z
 f=getattr(l,'kru_mp52_mul_'+profile);f.argtypes=[P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
 assert f(None,0,None,MASK,None,0,None,0)==0
 compact=l.kru_mp52_scratch_limbs;compact.argtypes=[Z];compact.restype=Z
 for an,bn in [(66,65),(129,64),(65536,64)]:
  expected=2*bn+compact(bn)
  assert q(an,bn)==q(bn,an)==expected>0,(profile,an,bn,'blocked dispatch missing')
 checks=errors=0
 shapes=[(an,bn) for bn in [63,64,65,127,128,129,255,256,257,511,512,513] for an in [bn+1,bn+3,2*bn-1,2*bn,2*bn+1,3*bn-1,3*bn+1,8193,65537]]
 for an,bn in shapes:
  for mode in range(4):
   x=0 if mode==0 else (1<<(an*64))-1 if mode==1 else 1<<(an*64-1) if mode==2 else rng.getrandbits(an*64)
   y=(1<<(bn*64))-1 if mode in [1,2] else rng.getrandbits(bn*64)
   for swap in [False,True]:
    nn,mm,xx,yy=(bn,an,y,x) if swap else(an,bn,x,y);a,b=inp(xx,nn),inp(yy,mm);need=q(nn,mm);wo,wp=buf(need,SENT);o,op=buf(nn+mm+2,SENT)
    assert f(a,nn,b,mm,op,nn+mm+2,wp,need)==0
    assert val(op,nn+mm)==x*y and op[nn+mm]==op[nn+mm+1]==SENT
    assert wo[0]==wo[-1]==o[0]==o[-1]==SENT;checks+=1
    if mode==3 and not swap:
     snapshots=bytes(a),bytes(b),bytes(wo),bytes(o)
     bad=[(a,nn,b,mm,op,nn+mm-1,wp,need,-4),(a,nn,b,mm,a,nn+mm,wp,need,-2)]
     if need:bad +=[(a,nn,b,mm,op,nn+mm,wp,need-1,-4),(a,nn,b,mm,op,nn+mm+2,C.cast(C.byref(op.contents,(nn+mm)*8),P),need,-2)]
     for v in bad:assert f(*v[:-1])==v[-1] and (bytes(a),bytes(b),bytes(wo),bytes(o))==snapshots;errors+=1
 alias_checks=0
 for an,bn in [(66,65),(197,65),(513,512),(8193,129)]:
  x=rng.getrandbits(an*64);a=inp(x,an);need=q(an,bn);ww,wp=buf(need);oo,op=buf(an+bn)
  assert f(a,an,a,bn,op,an+bn,wp,need)==0 and val(op,an+bn)==x*(x% (1<<(bn*64)))
  assert ww[0]==ww[-1]==oo[0]==oo[-1]==SENT;alias_checks+=1
 for swap in [False,True]:
  an,bn=197,65;x=rng.getrandbits(an*64);a,b=inp(x,an),inp(0,bn);need=q(an,bn);ww,wp=buf(need,SENT);oo,op=buf(an+bn,SENT)
  assert (f(b,bn,a,an,op,an+bn,wp,need) if swap else f(a,an,b,bn,op,an+bn,wp,need))==0 and val(op,an+bn)==0
  assert ww[0]==ww[-1]==oo[0]==oo[-1]==SENT
 counts[profile]=dict(products=checks,atomic_errors=errors,aliased_inputs=alias_checks,zero_short_operand=2)
if hasattr(l,'kru_big53_udivrem_compact'):
 f=l.kru_big53_udivrem_compact;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;q=l.kru_big53_fast_div_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z;checks=expanded=errors=0
 for bn in list(range(1,34))+[63,64,65,127,128,129,255,256,257,511,512,513,1023,1024,1025]:
  for an in sorted(set([0,1,bn-1,bn,bn+1,bn+bn//4-1,bn+bn//4,bn+bn//4+1,bn+bn//2-1,bn+bn//2,bn+bn//2+1,2*bn+3,4*bn+1])):
   for mode in range(6):
    bv=rng.getrandbits(bn*64)|1<<(64*(bn-1))
    if mode==0:bv|=1<<(bn*64-1)
    if mode==1:bv=(bv&((1<<(64*(bn-1)))-1))|1<<(64*(bn-1))
    if mode==2:bv=(1<<(bn*64))-1
    if mode==3:bv=(rng.getrandbits(32)|1)<<(64*(bn-1))
    if mode==4:bv=1<<(64*(bn-1)+rng.randrange(64))
    av=rng.getrandbits(an*64) if mode!=5 else (1<<(an*64))-1;a,b=inp(av,an),inp(bv,bn)
    for need in sorted(set([an+bn+1,max(an+bn+1,q(an,bn))])):
     oo,op=buf(an+1,SENT);rr,rp=buf(bn,SENT);ww,wp=buf(need,SENT)
     assert f(a,an,b,bn,op,an+1,rp,bn,wp,need)==0
     assert (val(op,an+1),val(rp,bn))==divmod(av,bv),(an,bn,mode,need)
     assert all(v[0]==v[-1]==SENT for v in [oo,rr,ww]);checks+=1;expanded+=need>an+bn+1
 for bn in [128,129,255,256,257,511,512,513,1023,1024,1025,4097,16385]:
  for d in [0,1,bn//2-1,bn//2,bn//2+1,bn]:assert(q(bn+d,bn)==0)==(d<max(bn//4,min(bn//2,512)))
 for bn in [2,3,63,65,129,513]:
  an=3*bn+1;a=inp((1<<(an*64))-17,an);b=inp((1<<(bn*64))-19,bn);n=an+bn+1;oo,op=buf(an+1,SENT);rr,rp=buf(bn,SENT);ww,wp=buf(n,SENT);snapshot=bytes(oo),bytes(rr),bytes(ww)
  bad=[(a,an,inp(0,bn),bn,op,an+1,rp,bn,wp,n,-3),(a,an,b,bn,op,1,rp,bn,wp,n,-4),(a,an,b,bn,op,an+1,rp,bn,wp,n-1,-4),(a,an,b,bn,op,an+1,op,bn,wp,n,-2)]
  for v in bad:assert f(*v[:-1])==v[-1] and (bytes(oo),bytes(rr),bytes(ww))==snapshot;errors+=1
 trimmed=0
 for bn in [128,129,257,513,1025]:
  an=4*bn+1
  for actual in [0,1,bn-1,bn,bn+1,bn+bn//4-1,bn+bn//4,bn+bn//4+1]:
   av=rng.getrandbits(actual*64);bv=rng.getrandbits(bn*64)|1<<(bn*64-1);a,b=inp(av,an),inp(bv,bn)
   for need in sorted(set([an+bn+1,max(an+bn+1,q(an,bn))])):
    oo,op=buf(an+1);rr,rp=buf(bn);ww,wp=buf(need)
    assert f(a,an,b,bn,op,an+1,rp,bn,wp,need)==0 and (val(op,an+1),val(rp,bn))==divmod(av,bv);trimmed+=1
 counts['division']=dict(exact_divmod=checks,expanded_scratch=expanded,atomic_errors=errors,dispatch_queries=78,trimmed=trimmed)
print(json.dumps(counts))
