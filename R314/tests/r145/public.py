#!/usr/bin/env python3
"""Public native ABI vs prior release, Python products and portable GCC/Clang.
Checks exact scratch reservations, poisoned outputs, input aliasing and whole
output preservation on errors. No exit-byte oracle is used.
"""
from pathlib import Path
import argparse,ctypes as C,json,random,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;MASK=(1<<64)-1

def load(path):
 lib=C.CDLL(str(path));lib.kru_mp52_scratch_limbs.argtypes=[Z];lib.kru_mp52_scratch_limbs.restype=Z;lib.kru_mp52_mul.argtypes=[P,P,P,Z,P,Z];lib.kru_mp52_mul.restype=C.c_int;return lib

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,required=True);ap.add_argument('--candidate-so-dir',type=Path);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r145/public.json');a=ap.parse_args();rng=random.Random(14053140);checks=errors=queries=0;profiles=[]
 with tempfile.TemporaryDirectory(prefix='kru-r140-public-') as td:
  d=Path(td)
  for family in ('math52','bigint53'):
   libs={};sizes={}
   for tag,root in (('R144',a.baseline_root),('R145',ROOT)):
    obj=d/(family+tag+'.o');so=d/(family+tag+'.so')
    if tag=='R145' and a.candidate_so_dir:
     obj=a.candidate_so_dir/(family+'-candidate.o');so=obj.with_suffix('.so')
    else:
     subprocess.run([root/'kru','runtime','object',family,obj],capture_output=True,check=True);subprocess.run(['gcc','-shared','-nostdlib',obj,'-o',so],capture_output=True,check=True)
    libs[tag]=load(so.resolve());sizes[tag]=obj.stat().st_size
   for cc in ('gcc','clang'):
    src=ROOT/('runtime/math52/toom52.c' if family=='math52' else 'runtime/bigint53/kru_bigint53.c');so=d/(family+cc+'.so');cmd=[cc,'-O2','-shared','-fPIC',src,'-o',so]
    if family=='math52':cmd+=['-DKRU_MP52_SUM_PROFILE']
    subprocess.run(cmd,capture_output=True,check=True);libs[cc]=load(so)
   for n in list(range(300))+[511,512,513,1023,1024,1025,4095,4096,4097,8191,8192,8193,16384,65535,(1<<60)-17,(1<<60)-1,1<<60,(1<<64)-1]:
    vals={k:l.kru_mp52_scratch_limbs(n) for k,l in libs.items()};assert vals['R145']==vals['gcc']==vals['clang'] and vals['R145']<=vals['R144'],(family,n,vals);queries+=len(vals)
   ns=list(range(1,66))+[79,127,128,129,255,256,257,511,512,513,777,1023,1024,1025,1537,2047,2048,2049,4095,4096,4097,8191,8192,8193]
   for n in ns:
    for mode in range(4 if n<300 else 1):
     mask=(1<<(64*n))-1;x=mask if mode==0 else 0 if mode==1 else 1<<(64*n-1) if mode==2 else rng.getrandbits(64*n);y=mask if mode==0 else rng.getrandbits(64*n)
     aa=(U*(2*n+2))(*[(x>>(64*i))&MASK for i in range(n)]);bb=(U*n)(*[(y>>(64*i))&MASK for i in range(n)]);want=x*y
     for tag,l in libs.items():
      need=l.kru_mp52_scratch_limbs(n);scratch=(U*(max(need,1)+1))();scratch[need]=0x123456789abcdef0;out=(U*(2*n+2))(*([0xd00d111122223333]*(2*n+2)));ptr=C.cast(C.byref(out,8),P)
      rc=l.kru_mp52_mul(aa,bb,ptr,n,scratch,need);assert rc==0,(family,tag,n,mode,rc)
      assert all(ptr[i]==((want>>(64*i))&MASK) for i in range(2*n)),(family,tag,n,mode,'product');assert out[0]==out[-1]==0xd00d111122223333 and scratch[need]==0x123456789abcdef0;checks+=1
      if n<=65:
       l.kru_mp52_mul(aa,aa,ptr,n,scratch,need);assert all(ptr[i]==(((x*x)>>(64*i))&MASK) for i in range(2*n));checks+=1
      before=bytes(out);input_before=bytes(aa)
      assert l.kru_mp52_mul(aa,bb,aa,n,scratch,need)==-2 and bytes(aa)==input_before;errors+=1
      if need:
       for workspace,capacity,status in ((scratch,need-1,-4),(aa,need,-2)):
        assert l.kru_mp52_mul(aa,bb,ptr,n,workspace,capacity)==status and bytes(out)==before,(family,tag,n,'error writes output');errors+=1
   for tag,l in libs.items():
    assert l.kru_mp52_mul(None,None,None,0,None,0)==0;assert l.kru_mp52_mul(None,None,None,(1<<64)-1,None,0)==-1;errors+=2
   profiles.append(dict(family=family,object_bytes=sizes,reference_compilers=['gcc-O2 portable C','clang-O2 portable C']))
 result=dict(full_product_comparisons=checks,error_atomicity_checks=errors,scratch_query_comparisons=queries,profiles=profiles,seed=14053140,failures=[])
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
