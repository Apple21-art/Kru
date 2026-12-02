#!/usr/bin/env python3
"""Independent final C-ledger regeneration, GMP comparator and CSV audit.
No timed workloads are run. Requires final retained dataset files.
"""
from pathlib import Path
import subprocess,tempfile,ctypes as C,random,json,csv,collections,statistics,math
r=Path(__file__).resolve().parents[2];E=r/'evidence/r144'
flags=['-O3','-march=x86-64','-mtune=generic','-fno-ident','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fPIC','-DKRU_NATIVE_BASE140','-DKRU_RADIX144'];result={};counts=collections.Counter()
with tempfile.TemporaryDirectory() as td:
 d=Path(td)
 for folder,name,source in [('math52','kru_mp52','toom52.c'),('bigint53','kru_bigint53','kru_bigint53.c')]:
  s=d/(name+'.S');subprocess.run(['gcc',*flags,*(['-DKRU_MP52_SUM_PROFILE'] if folder=='math52' else []),'-S',r/'runtime'/folder/source,'-o',s],check=True)
  generated=s.read_text()+'\n.include "runtime/math52/native_base140.S"\n.include "runtime/math52/radix144.S"\n.section .note.GNU-stack,"",@progbits\n'
  assert generated==(r/'runtime'/folder/(name+'.S')).read_text()
 result['fresh_gcc13_3_c_to_assembly_exact']=['math52','bigint53']
 for tag,extra in [('mul-neg',[]),('submul',['-DGMP_SUBMUL'])]:
  so=d/(tag+'.so');subprocess.run(['gcc','-O2','-shared','-fPIC',*extra,r/'benchmarks/r144/gmp_same_identity.c','/lib/x86_64-linux-gnu/libgmp.so.10','-o',so],check=True)
  U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;lib=C.CDLL(str(so));f=lib.kru_mp52_mul;f.argtypes=[P,P,P,Z,P,Z];f.restype=C.c_int;M=(1<<64)-1;rand=random.Random(1442027)
  def arr(v,n):return (U*n).from_buffer_copy(v.to_bytes(n*8,'little'))
  for n in list(range(2,18))+[31,32,33,63,64,65,511,512,513,777,4097]:
   R=1<<(64*n)
   for c in [1,2,3,4,17,1<<32,1<<63,M,rand.randrange(1,1<<64)]:
    aa=arr(R-c,n)
    for b in [0,1,R-1,R//2,1<<(64*(n-1)),rand.getrandbits(64*n)]:
     bb=arr(b,n)
     for swap in [False,True]:
      a1,b1=(bb,aa) if swap else (aa,bb);out=(U*(2*n+2))(*([0xfedcba9876543210]*(2*n+2)));p=C.cast(C.byref(out,8),P)
      assert f(a1,b1,p,n,None,0)==0
      assert C.string_at(p,n*16)==((R-c)*b).to_bytes(n*16,'little')
      assert out[0]==out[-1]==0xfedcba9876543210;counts['same_identity_'+tag+'_full_products']+=1
allrows=[]
files=['retained-structured-'+c for c in ['1','2','3','17','18446744073709551615','random']]+['fixed-dense']+['retained-same-identity-'+c for c in ['1','random']]+['retained-equal-batches-'+c for c in ['1','random']]+['retained-submul-random']
for name in files:
 raw=list(csv.DictReader((E/(name+'-raw.csv')).open()));bins=collections.Counter()
 for row in raw:
  bins[(row['operation'],row['dividend_limbs'],row['divisor_limbs'],row['seed'],row['bank'])]+=1
  assert abs(float(row['ns'])-int(row['total_ns'])/int(row['batch']))<0.000001
 assert set(bins.values())=={5};counts['retained_csv_raw_rows_audited']+=len(raw)
 for row in csv.DictReader((E/(name+'.csv')).open()):
  logs=[[],[]]
  for seed in range(5):
   rr=[q for q in raw if q['operation']==row['operation'] and q['dividend_limbs']==row['dividend_limbs'] and q['divisor_limbs']==row['divisor_limbs'] and int(q['seed'])==seed]
   med=[statistics.median(float(q['ns']) for q in rr if int(q['bank'])==bank) for bank in range(3)]
   for j,den in enumerate([0,2]):logs[j].append(math.log(med[1]/med[den]))
  item={'dataset':name,'operation':row['operation'],'n':int(row['dividend_limbs']),'baseline_ns':float(row['baseline_ns']),'candidate_ns':float(row['candidate_ns']),'gmp_ns':float(row['gmp_ns'])}
  for seq,key in zip(logs,['baseline','generic_gmp']):
   rr=random.Random(144);boot=sorted(statistics.mean(rr.choices(seq,k=5)) for _ in range(5000));item[key+'_ratio']=math.exp(statistics.mean(seq));item[key+'_ci95']=[math.exp(boot[125]),math.exp(boot[4874])]
  allrows.append(item)
result['additional_counts']=dict(counts);result['final_dataset_summaries']=allrows
(E/'independent-final-supplemental-checks.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps({'source_regeneration':'exact both families','counts':dict(counts),'case_summaries':len(allrows)},indent=2))
for prefix in ['retained-same-identity','retained-submul','retained-equal-batches']:
 for c in ['1','random']:
  rows=[row for row in allrows if row['dataset']==prefix+'-'+c]
  if rows:print(prefix,c,'geo',math.exp(statistics.mean(math.log(row['baseline_ratio']) for row in rows)),'details',[(row['n'],round(row['baseline_ratio'],6),[round(v,6) for v in row['baseline_ci95']]) for row in rows])
print('dense confirmed regressions',[(row['operation'],row['n'],row['baseline_ratio'],row['baseline_ci95']) for row in allrows if row['dataset']=='fixed-dense' and row['baseline_ci95'][0]>1.05])
