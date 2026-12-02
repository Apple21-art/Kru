from pathlib import Path
import subprocess as S,ctypes as C,hashlib,json,random,os
D=Path(__file__).resolve().parent;R=D.parent/'Kru-R159';B=D.parent/'Kru-R158';U=C.c_uint64;Z=C.c_size_t;P=C.POINTER(U)
flags=['-O3','-march=x86-64','-mtune=generic','-fno-ident','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fPIC','-DKRU_NATIVE_BASE140','-DKRU_RADIX144','-DKRU_NATIVE_EVAL145','-DKRU_NTT146','-DKRU_NATIVE_SUBMUL148','-DKRU_NATIVE_DIV155']
def run(args): S.run([str(x) for x in args],check=True,capture_output=True)
run(['gcc',*flags,'-S',R/'runtime/bigint53/kru_bigint53.c','-o',D/'origin.S'])
includes='\n.include "runtime/math52/native_base140.S"\n.include "runtime/math52/radix144.S"\n.include "runtime/math52/eval145.S"\n.include "runtime/math52/ntt146.S"\n.section .note.GNU-stack,"",@progbits\n\n.include "runtime/bigint53/submul148.S"\n.include "runtime/bigint53/submul157.S"\n.include "runtime/bigint53/div155.S"\n'
p=D/'origin.S';p.write_text(p.read_text()+includes)
assert p.read_bytes()==(R/'runtime/bigint53/kru_bigint53.S').read_bytes(),'origin assembly mismatch'
run(['as','--64','-I',R,'-o',D/'origin.o',p]);run(['strip','--strip-unneeded',D/'origin.o'])
pin=bytes.fromhex((R/'runtime/bigint53/libkru_bigint53.o.hex').read_text());assert pin==(D/'origin.o').read_bytes()
assert hashlib.sha256(pin).hexdigest()=='1c4fc676daef636393b7ef8060c19dbfc981784190117a8082ae03263eddfb4e'
bundle=bytes.fromhex((R/'runtime/bigint53/libkru_bigint53.bundle.hex').read_text());assert bundle[64:]==pin
assert not S.check_output(['nm','-u',D/'origin.o'])
run(['ld','-shared','-z','noexecstack','-o',D/'native.so',D/'origin.o'])
# A strict, native-helper build exposing private entry points; all output files stay here.
src=('#include "'+str(R/'runtime/bigint53/kru_bigint53.c')+'"\nint probe2(const limb*a,const limb*b,size_t n,limb*q,limb*r,limb*w,size_t c){return bz_2n(a,b,n,q,r,w,c);}\nint probe3(const limb*a,const limb*b,size_t n,limb*q,limb*r,limb*w,size_t c){return bz_3n(a,b,n,q,r,w,c);}\n')
(D/'probe.c').write_text(src);run(['gcc',*flags,'-DKRU_BZ_STRICT','-S',D/'probe.c','-o',D/'probe.S']);p=D/'probe.S';p.write_text(p.read_text()+includes);run(['as','--64','-I',R,'-o',D/'probe.o',p]);run(['ld','-shared','-z','noexecstack','-o',D/'probe.so',D/'probe.o'])
l=C.CDLL(str(D/'probe.so'));native=C.CDLL(str(D/'native.so'))
for x in [l,native]:
 x.kru_mp52_scratch_limbs.argtypes=[Z];x.kru_mp52_scratch_limbs.restype=Z
 x.kru_big53_fast_div_scratch_limbs.argtypes=[Z,Z];x.kru_big53_fast_div_scratch_limbs.restype=Z
for f in [l.probe2,l.probe3]:f.argtypes=[P,P,Z,P,P,P,Z];f.restype=C.c_int

def w2(n):return 2*n+1 if n<=32 else 9*n//2+2+max(w2(n//2),l.kru_mp52_scratch_limbs(n//2))
def w3(n):return 6*n+2+max(w2(n),l.kru_mp52_scratch_limbs(n))
g=random.Random(159159);counts={2:0,3:0};nested=0

def chk(kind,n,a,b,inside=False):
 global nested
 ac,bc=(2*n,n) if kind==2 else (3*n,2*n);cap=w2(n) if kind==2 else w3(n)
 aa=(U*ac).from_buffer_copy(a.to_bytes(ac*8,'little'));bb=(U*bc).from_buffer_copy(b.to_bytes(bc*8,'little'));qq=(U*(n+2))(*([0x159]*(n+2)));rr=(U*(bc+2))(*([0x159]*(bc+2)))
 # Model the second child: A occupies the parent's scratch prefix, while its
 # own work begins exactly after A. Outputs, divisor and work stay disjoint.
 prefix=ac if inside else 0;ww=(U*(prefix+cap+2))(*([0xa159]*(prefix+cap+2)))
 ap=C.cast(C.byref(ww,8),P) if inside else aa
 if inside:C.memmove(ap,aa,ac*8);nested+=1
 wp=C.cast(C.byref(ww,8*(prefix+1)),P);qp=C.cast(C.byref(qq,8),P);rp=C.cast(C.byref(rr,8),P)
 before=C.string_at(ap,ac*8),bytes(bb)
 rc=getattr(l,'probe'+str(kind))(ap,bb,n,qp,rp,wp,cap)
 assert rc==0,(kind,n,inside,rc)
 assert (int.from_bytes(C.string_at(qp,n*8),'little'),int.from_bytes(C.string_at(rp,bc*8),'little'))==divmod(a,b),(kind,n,inside)
 assert before==(C.string_at(ap,ac*8),bytes(bb))
 assert qq[0]==qq[-1]==rr[0]==rr[-1]==0x159 and ww[0]==ww[-1]==0xa159
 counts[kind]+=1
for n in [1,2,7,16,31,32,34,48,64,68,96,128,136,256]:
 d=1<<(64*n)
 for j in range(12):
  b=g.randrange(d//2,d);q=[0,1,d-1,g.randrange(d)][j%4];r=[0,b-1,g.randrange(b)][j%3]
  chk(2,n,b*q+r,b,j%2==0)
 for hi in [d//2,d//2+1,d-1]:
  for lo in [1,d//2,d-1]:
   b=hi*d+lo
   for a1 in [0,lo-1]:
    for a0 in [0,d-1]:chk(3,n,hi*d*d+a1*d+a0,b,True)
   # Non-saturated A2<B1, including zero and maximal quotient.
   for q in [0,1,d-1,g.randrange(d)]:chk(3,n,b*q+g.randrange(b),b,False)
# Independent smooth rounding by finite candidate enumeration.
M=(1<<64)-1

def expected(an,bn):
 gate=max(bn//4,min(bn//2,512))
 if bn<128 or an<bn or an-bn<gate:return 0
 candidates=[k*(1<<p) for p in range(65) for k in range(1,33) if bn<=k*(1<<p)<=M]
 if not candidates:return 0
 n=min(candidates)
 if n>M//32:return 0
 v=an+(n-bn)+5*n+1+w2(n)
 return v if v<=M else 0
query_count=0
for bn in list(range(1,4100))+[2**k+t for k in range(13,64) for t in [-1,0,1]]+[M,M//2]:
 for an in [max(0,bn-1),bn,min(M,bn+max(bn//4,min(bn//2,512))-1),min(M,bn+max(bn//4,min(bn//2,512))),min(M,2*bn+5),M]:
  want=expected(an,bn)
  assert native.kru_big53_fast_div_scratch_limbs(an,bn)==want,(an,bn,want)
  query_count+=1
report={'source_assembly_equal':True,'source_pin_equal':True,'pin_sha256':hashlib.sha256(pin).hexdigest(),'pin_bytes':len(pin),'bundle_payload_equal':True,'private_strict_exact_divisions':counts,'nested_parent_scratch_input_checks':nested,'independent_query_comparisons':query_count,'literal_W2_64':w2(64),'literal_W3_32':w3(32),'scope':'One CPU; no benchmark or full-project gate judgment.'}
(D/'result.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
