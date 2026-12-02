#!/usr/bin/env python3
"""Wrong carry, stride, swap, span, alias, capacity or write extent must fail."""
from pathlib import Path
import ctypes as C,json,random,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;MASK=(1<<64)-1

def main():
 rng=random.Random(143);products=errors=0
 with tempfile.TemporaryDirectory() as td:
  d=Path(td)
  for family in ('math52','bigint53'):
   obj=d/(family+'.o');so=d/(family+'.so');subprocess.run([ROOT/'kru','runtime','object',family,obj],check=True,capture_output=True);subprocess.run(['ld','-shared','-o',so,obj],check=True)
   lib=C.CDLL(str(so));assert hasattr(lib,'kru_mp52_mul_rect'),'native rectangular multiplication ABI is missing'
   f=lib.kru_mp52_mul_rect;f.argtypes=[P,Z,P,Z,P,Z];f.restype=C.c_int
   assert f(None,0,None,MASK,None,MASK)==0
   assert f(None,MASK,None,0,None,0)==0
   dims=[(n,m) for n in range(1,34) for m in (1,2,3,n)]+[(n,m) for n in (64,127,128,257,511,512,1024,4096) for m in (1,2,3,7,16)]
   for an,bn in dims:
    for mode in range(4):
     x=0 if mode==0 else (1<<(an*64))-1 if mode==1 else 1<<(an*64-1) if mode==2 else rng.getrandbits(an*64)
     y=(1<<(bn*64))-1 if mode==1 else rng.getrandbits(bn*64)
     a=(U*an)(*[(x>>(i*64))&MASK for i in range(an)]);b=(U*bn)(*[(y>>(i*64))&MASK for i in range(bn)])
     out=(U*(an+bn+4))(*([0xdecafbad12345678]*(an+bn+4)));p=C.cast(C.byref(out,8),P);before_a=bytes(a);before_b=bytes(b)
     for swap in (False,True):
      assert f(b,bn,a,an,p,an+bn+2)==0 if swap else f(a,an,b,bn,p,an+bn+2)==0
      want=x*y;assert all(p[i]==((want>>(i*64))&MASK) for i in range(an+bn)),(family,an,bn,mode,swap)
      assert out[0]==out[-1]==out[-2]==out[-3]==0xdecafbad12345678
      assert bytes(a)==before_a and bytes(b)==before_b;products+=1
     before=bytes(out)
     assert f(a,an,b,bn,p,an+bn-1)==-4 and bytes(out)==before;errors+=1
   a=(U*8)(*range(1,9));b=(U*8)(*range(11,19));out=(U*32)(*([77]*32));before=bytes(out)
   bad=[(None,1,b,1,out,2,-1),(a,1,None,1,out,2,-1),(a,1,b,1,None,2,-1),(a,MASK,b,1,out,32,-1),(a,1<<60,b,1<<60,out,32,-1),(a,1,b,1,out,MASK,-1),(C.cast(MASK-3,P),1,b,1,out,2,-1),(a,1,C.cast(MASK-3,P),1,out,2,-1),(a,1,b,1,C.cast(MASK-3,P),2,-1)]
   for *args,rc in bad:assert f(*args)==rc and bytes(out)==before;errors+=1
   for outp,cap in [(a,8),(C.cast(C.byref(a,8),P),8),(b,8)]:
    aa,bb=bytes(a),bytes(b);assert f(a,4,b,1,outp,cap)==-2;assert bytes(a)==aa and bytes(b)==bb;errors+=1
   tailinput=C.cast(C.byref(out,32),P)
   assert f(tailinput,1,b,1,out,8)==-2 and bytes(out)==before;errors+=1
   # Inputs can alias each other.
   assert f(a,4,a,4,out,8)==0
   v=sum(a[i]<<(64*i) for i in range(4));assert all(out[i]==((v*v)>>(64*i))&MASK for i in range(8));products+=1
   assert obj.stat().st_size<=49152 if family=='bigint53' else obj.stat().st_size<=22528
   assert not subprocess.check_output(['nm','-u',obj])
 result=dict(products=products,error_checks=errors,seed=143,failures=[]);(ROOT/'evidence/r143/oracle.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
