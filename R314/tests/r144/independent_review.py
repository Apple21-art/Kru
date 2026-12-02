#!/usr/bin/env python3
"""Independent native probes and retained-image/CSV identity audit; no timing run.
Requires sibling immutable Kru-R143 and retained build/r144 candidate objects.
"""
from pathlib import Path
import ctypes as C, tempfile, subprocess, random, hashlib, json, csv, collections
root=Path(__file__).resolve().parents[2]; old=root.parent/'Kru-R143'
U=C.c_uint64; P=C.POINTER(U); Z=C.c_size_t; M=(1<<64)-1; rng=random.Random(1442026)
counts=collections.Counter(); result={'seed':1442026,'counts':counts,'images':[],'failures':[]}
def arr(v,n): return (U*n).from_buffer_copy(v.to_bytes(n*8,'little'))
def check(f,n,c,b):
 R=1<<(64*n);a=R-c;aa=arr(a,n);bb=arr(b,n)
 for swap in [False,True]:
  out=(U*(2*n+2))(*([0xdeadbeef87654321]*(2*n+2)));p=C.cast(C.byref(out,8),P)
  assert f(bb,aa,p,n) == 1 if swap else f(aa,bb,p,n) == 1
  assert C.string_at(p,n*16)==(a*b).to_bytes(n*16,'little'),(n,c,b,swap)
  assert out[0]==out[-1]==0xdeadbeef87654321
  counts['helper_full_products']+=1
with tempfile.TemporaryDirectory(prefix='r144-review-') as td:
 d=Path(td);asm=d/'helper.S';asm.write_text((root/'runtime/math52/radix144.S').read_text().replace('.hidden kru_radix144',''))
 subprocess.run(['as','--64','-o',d/'helper.o',asm],check=True);subprocess.run(['ld','-shared','-o',d/'helper.so',d/'helper.o'],check=True)
 lib=C.CDLL(str(d/'helper.so'));f=lib.kru_radix144;f.argtypes=[P,P,P,Z];f.restype=C.c_int
 for n in [0,1]: assert f(None,None,None,n)==0;counts['helper_short_no_read']+=1
 for n in list(range(2,40))+[63,64,65,511,512,513,777,1024,4097,16385]:
  R=1<<(64*n)
  for c in [1,2,3,1<<32,1<<63,M-1,M]+[rng.randrange(1,1<<64) for _ in range(5)]:
   for b in [0,1,R-1,1<<(64*(n-1)),R//2,rng.getrandbits(64*n)]: check(f,n,c,b)
  # Every transition from a zero prefix; nonzero bits followed by zero limbs.
  if n<=65:
   for index in range(n):
    for c in [1,2,3,1<<63,M]:
     for low in [1,1<<63,M]: check(f,n,c,low<<(64*index))
  for index in sorted({0,1,n//2,n-1}):
   for swap in [False,True]:
    aa=arr(R-1,n);bb=arr(0,n);aa[index]=0
    out=(U*(2*n))(*([12345]*(2*n)));before=bytes(out)
    assert f(bb,aa,out,n)==0 if swap else f(aa,bb,out,n)==0
    assert bytes(out)==before;counts['helper_predicate_no_write']+=1
 for family,stem in [('math52','kru_mp52'),('bigint53','kru_bigint53')]:
  obj=d/(family+'.o');subprocess.run([root/'kru','runtime','object',family,obj],check=True,capture_output=True)
  frozen=bytes.fromhex((root/'runtime'/family/('lib'+stem+'.o.hex')).read_text());assert obj.read_bytes()==frozen
  assembled=d/(family+'-assembled.o');subprocess.run(['as','--64','-I',root,'-o',assembled,root/'runtime'/family/(stem+'.S')],check=True)
  assert assembled.read_bytes()==frozen
  oldbytes=bytes.fromhex((old/'runtime'/family/('lib'+stem+'.o.hex')).read_text())
  symbols=subprocess.check_output(['nm',obj],text=True);assert 'kru_radix144' in symbols
  assert all(name not in symbols for name in ['kru_add144','kru_sub144','kru_sum144'])
  assert not subprocess.check_output(['nm','-u',obj])
  sha=hashlib.sha256(frozen).hexdigest();result['images'].append({'family':family,'sha256':sha,'bytes':len(frozen),'growth_bytes':len(frozen)-len(oldbytes),'normal_reconstruction_equals_image_and_assembled_ledger':True,'no_imports':True,'no_experimental_chain_symbols':True})
  so=d/(family+'.so');subprocess.run(['ld','-shared','-o',so,obj],check=True);lib=C.CDLL(str(so));mul=lib.kru_mp52_mul;mul.argtypes=[P,P,P,Z,P,Z];mul.restype=C.c_int;q=lib.kru_mp52_scratch_limbs;q.argtypes=[Z];q.restype=Z
  for n in [511,512,513,777,1024,4097,16385]:
   R=1<<(64*n);need=q(n);s=(U*(need+2))(*([0x123456789abcdef0]*(need+2)));sb=bytes(s)
   for c in [1,2,3,1<<63,M,rng.randrange(1,1<<64)]:
    aa=arr(R-c,n)
    for b in [0,1,R-1,1<<(64*(n-1)),rng.getrandbits(64*n)]:
     bb=arr(b,n)
     for swap in [False,True]:
      a1,b1=(bb,aa) if swap else (aa,bb);out=(U*(2*n+2))(*([0xf00dbaadbada1234]*(2*n+2)));p=C.cast(C.byref(out,8),P)
      assert mul(a1,b1,p,n,s,need)==0
      assert C.string_at(p,n*16)==((R-c)*b).to_bytes(n*16,'little')
      assert out[0]==out[-1]==0xf00dbaadbada1234 and s[need]==s[need+1]==0x123456789abcdef0
      if n>=512: assert bytes(s)==sb
      counts['public_full_products']+=1
      before=bytes(out)
      for sp,cap,expected in [(s,need-1,-4),(None,need,-1),(aa,need,-2),(p,need,-2)]:
       assert mul(a1,b1,p,n,sp,cap)==expected
       assert bytes(out)==before;counts['public_error_atomicity']+=1
  if family=='bigint53':
   for name in ['fixed.o']:
    data=(root/'build/r144'/name).read_bytes();assert data==frozen
   result['bench_candidate_equals_frozen_bigint53']=True
   result['matching_benchmark_object']='build/r144/fixed.o'
# Independently audit CSV completeness/batch normalization; no timing rerun.
for name in ['retained-structured-'+c for c in ['1','2','3','17','18446744073709551615','random']]+['fixed-dense']+['retained-same-identity-'+c for c in ['1','random']]+['retained-equal-batches-'+c for c in ['1','random']]+['retained-submul-random']:
 rows=list(csv.DictReader((root/'evidence/r144'/(name+'-raw.csv')).open()));bins=collections.Counter()
 for r in rows:
  bins[(r['operation'],r['dividend_limbs'],r['divisor_limbs'],r['seed'],r['bank'])]+=1
  assert abs(float(r['ns'])-int(r['total_ns'])/int(r['batch']))<0.000001
 assert set(bins.values())=={5}
 counts['csv_raw_rows_audited']+=len(rows)
result['counts']=dict(counts)
(root/'evidence/r144/independent-review-checks.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
