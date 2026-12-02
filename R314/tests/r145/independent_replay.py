# Portable path adaptation of independent-check-original.py; arithmetic/test body unchanged.
from pathlib import Path
import ctypes as C, mmap, random, subprocess, tempfile, hashlib, json
ROOT=Path(__file__).resolve().parents[2]
import argparse
ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,default=ROOT.with_name('Kru-R144'));args=ap.parse_args()
BASE=args.baseline_root.resolve()
U=C.c_uint64; P=C.POINTER(U); Z=C.c_size_t; M=(1<<64)-1
rng=random.Random(9145145); counts={}
libc=C.CDLL(None); libc.mprotect.argtypes=[C.c_void_p,Z,C.c_int]
def guarded(count,end):
 page=mmap.PAGESIZE; payload=((count*8+page-1)//page)*page
 mm=mmap.mmap(-1,payload+2*page,prot=3); addr=C.addressof(C.c_char.from_buffer(mm))
 assert libc.mprotect(addr,page,0)==0
 assert libc.mprotect(addr+page+payload,page,0)==0
 return mm,C.cast(addr+page+(payload-count*8 if end else 0),P)
def close(mm):
 addr=C.addressof(C.c_char.from_buffer(mm)); assert libc.mprotect(addr,len(mm),3)==0; mm.close()
def model(n,t):
 if n<=16:return 0
 if n<512:q=n-n//2+1;return 4*q+model(q,t)
 if n<t:e=(n+2)//3+2;return 12*e+model(e,t)
 e=(n+3)//4+2;p=2*e+2;return max(7*p+4*e+model(e,t),11*p)
def wanted(n,t):
 if n<=32 or n>M//16-16:return 0
 w=model(n,t);return w if w<=M//8 else 0
def load(root,family,d):
 blob=bytes.fromhex((root/'runtime'/family/('libkru_mp52.o.hex' if family=='math52' else 'libkru_bigint53.o.hex')).read_text())
 name=family+root.name;obj=d/(name+'.o');so=d/(name+'.so');obj.write_bytes(blob)
 subprocess.run(['ld','-shared','-o',so,obj],check=True)
 l=C.CDLL(str(so));q=l.kru_mp52_scratch_limbs;q.argtypes=[Z];q.restype=Z
 f=l.kru_mp52_mul;f.argtypes=[P,P,P,Z,P,Z];f.restype=C.c_int
 return l,hashlib.sha256(blob).hexdigest()
with tempfile.TemporaryDirectory(prefix='r145-review-') as td:
 d=Path(td)
 wrapper='''
.global observe
.type observe,@function
observe:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 sub rsp,8
 movabs rbx,0x1a2b3c4d5e6f7890
 mov rbp,rbx
 mov r12,rbx
 mov r13,rbx
 mov r14,rbx
 mov r15,rbx
 call kru_eval3_145
 movabs r10,0x1a2b3c4d5e6f7890
 cmp rbx,r10
 jne 1f
 cmp rbp,r10
 jne 1f
 cmp r12,r10
 jne 1f
 cmp r13,r10
 jne 1f
 cmp r14,r10
 jne 1f
 cmp r15,r10
 jne 1f
 pushfq
 pop r10
 test r10,1024
 jz 2f
1: or eax,256
2: add rsp,8
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret
.size observe,.-observe
.section .note.GNU-stack,"",@progbits
'''
 s=d/'helper.S';obj=d/'helper.o';so=d/'helper.so'
 s.write_text((ROOT/'runtime/math52/eval145.S').read_text()+wrapper)
 subprocess.run(['as','--64','-o',obj,s],check=True);subprocess.run(['ld','-shared','-o',so,obj],check=True)
 l=C.CDLL(str(so));f=l.observe;f.argtypes=[P,Z,Z,P,C.c_int];f.restype=C.c_int
 checks=negative=0
 for k in list(range(1,33))+[63,64,65,170,171,172,341,342,1024]:
  for n in sorted(set([2*k,3*k,3*k-1,max(2*k,3*k-2)])):
   for mode in range(5):
    v=0 if mode==0 else (1<<(64*n))-1 if mode==1 else ((1<<(64*k))-1)<<(64*k) if mode==2 else rng.getrandbits(64*n)
    parts=[(v>>(64*k*i))&((1<<(64*k))-1) for i in range(3)]
    for end in [False,True]:
     am,a=guarded(n,end);om,o=guarded(k+2,end);raw=v.to_bytes(8*n,'little');C.memmove(a,raw,len(raw))
     for pt in [-1,1,2]:
      C.memset(o,0xa5,8*(k+2));want=parts[0]+pt*parts[1]+pt*pt*parts[2]
      rc=f(a,n,k,o,pt);assert rc==int(want<0),(k,n,pt,mode,'ABI/sign',rc)
      assert int.from_bytes(C.string_at(o,8*(k+2)),'little')==abs(want),(k,n,pt,mode)
      assert C.string_at(a,8*n)==raw
      checks+=1;negative+=want<0
     close(am);close(om)
 counts['helper_guarded_exact_abi']=checks;counts['helper_negative_returns_abi']=negative
 for family,t in [('math52',M),('bigint53',4096)]:
  l,digest=load(ROOT,family,d);b,_=load(BASE,family,d)
  q=l.kru_mp52_scratch_limbs;f=l.kru_mp52_mul
  lo=33;hi=M//16-16
  while lo<hi:
   mid=(lo+hi+1)//2
   if wanted(mid,t):lo=mid
   else:hi=mid-1
  samples=list(range(600))+[rng.randrange(1<<60) for _ in range(2000)]+list(range(lo-32,lo+33))+[1<<59,(1<<60)-17,M]
  for n in samples:assert q(n)==wanted(n,t),(family,n,q(n),wanted(n,t))
  out=(U*16)(*([77]*16));before=bytes(out);bogus=C.cast(1,P)
  for n in [lo+1,lo+2,1<<59,(1<<60)-17,M]:
   assert q(n)==0 and f(bogus,bogus,out,n,bogus,M)==-1 and bytes(out)==before
  products=errors=0
  for n in [1,16,17,32,33,127,255,256,257,511,512,513,514,777,1024,1537,2047,2048,4095,4096,4097,8191,8192,8193,16385]:
   for mode in range(3):
    x=(1<<(64*n))-1 if mode==0 else rng.getrandbits(64*n)
    y=(((1<<(64*n))-1) if mode==0 else rng.getrandbits(64*n))
    if mode==2:x=(((1<<(64*((n+2)//3)))-1)<<((n+2)//3*64)) if n>=512 else x
    ar=x.to_bytes(8*n,'little');br=y.to_bytes(8*n,'little');expect=(x*y).to_bytes(16*n,'little')
    for end in [False,True]:
     need=q(n);mem=[];ptr=[]
     for count in [n,n,2*n,max(need,1)]:
      mm,p=guarded(count,end);mem.append(mm);ptr.append(p)
     a,bp,o,s=ptr;C.memmove(a,ar,len(ar));C.memmove(bp,br,len(br))
     assert f(a,bp,o,n,s,need)==0 and C.string_at(o,16*n)==expect,(family,n,mode,end)
     assert C.string_at(a,8*n)==ar and C.string_at(bp,8*n)==br
     products+=1;outbefore=C.string_at(o,16*n)
     assert f(a,bp,a,n,s,need)==-2 and C.string_at(a,8*n)==ar;errors+=1
     if need:
      assert f(a,bp,o,n,s,need-1)==-4 and C.string_at(o,16*n)==outbefore;errors+=1
      assert f(a,bp,o,n,None,need)==-1 and C.string_at(o,16*n)==outbefore;errors+=1
     for mm in mem:close(mm)
    oldneed=b.kru_mp52_scratch_limbs(n);oa=(U*n).from_buffer_copy(ar);ob=(U*n).from_buffer_copy(br);oo=(U*(2*n))();ss=(U*max(oldneed,1))()
    assert f(oa,ob,oo,n,ss,oldneed)==0 and bytes(oo)==expect;products+=1
  counts[family]=dict(sha256=digest,query_cases=len(samples),last_accepted_count=lo,huge_atomic_checks=5,guarded_and_legacy_products=products,error_atomicity=errors)
(ROOT/'evidence/r145/independent-replay.json').write_text(json.dumps(counts,indent=2)+'\n')
print(json.dumps(counts,indent=2))
