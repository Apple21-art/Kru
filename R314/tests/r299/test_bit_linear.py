#!/usr/bin/env python3
"""Whole-state bit-linear native execution with independent direct iteration,
row-based proof, typed SSA interpretation and frozen native references.
"""
from pathlib import Path
import importlib.util,json,random,shutil,struct,sys,tempfile,time
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r298'))
from loop_packets import program
s=importlib.util.spec_from_file_location('proof299',ROOT/'tools/verification/verify_loop_summaries298.py');v=importlib.util.module_from_spec(s);s.loader.exec_module(v);m=v.allocation
OLD=list((ROOT/'.kru-releases').glob('r298-*'));assert len(OLD)==1
C={'programs':0,'assertions':0,'executions':0,'exact_bytes':0,'matrix_plans':0,'compact_plans':0,'declined_loops':0,'backward_exits':0,'huge_trip_cases':0,'unchanged_declined_ssa':0}

def check(c,why):
 C['assertions']+=1
 if not c:raise AssertionError(why)

def _case(d,name,raw,oracle,policy=None,huge=False):
 src=d/(name+'.ir');src.write_bytes(raw);blobs=[]
 for mode in ('emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
  out=d/(name+'.'+mode);p=m.base.run([ROOT/'kru',mode,src,out]);check(p.returncode==0,(name,mode,p.stderr));blobs.append(out.read_bytes())
 plans=v.verify(*blobs);check(len(plans)<=1,(name,'plan count'))
 if policy is True:check(len(plans)==1,(name,'required summary missing'))
 if policy is False:check(not plans,(name,'unsafe/unprofitable summary'))
 C['matrix_plans']+=sum(p['kind']==3 for p in plans);C['compact_plans']+=sum(p['kind']!=3 for p in plans);C['declined_loops']+=not plans
 g=m.base.parse_graph(blobs[0]);C['backward_exits']+=any(bb[3]!=0xffffffff and bb[3]<i and g[0][bb[2]][2]==i for i,bb in enumerate(g[0]) if bb[2]!=0xffffffff)
 inputs=[b'\0'+bytes(range(1,25)),b'\1'+bytes(range(255,230,-1)),b'',b'\xff\0']
 if not huge:
  for data in inputs:check(m.base.interpret(g,data)==oracle(data),(name,'SSA/direct oracle',data))
 else:C['huge_trip_cases']+=1
 new_bytes=None
 for mode in ('new','stack',*(['r298'] if not huge else [])):
  exe=d/(name+'.'+mode);cli=OLD[0]/'kru' if mode=='r298' else ROOT/'kru';p=m.base.run([cli,'cfg-native',src,exe,*(['--stack-only'] if mode=='stack' else [])]);check(p.returncode==0,(name,mode,p.stderr))
  if mode=='new':new_bytes=exe.read_bytes()
  if mode=='r298' and not plans:
   old_graph=d/(name+'.old.kssa');q=m.base.run([cli,'emit-cfg-ssa',src,old_graph]);check(q.returncode==0 and old_graph.read_bytes()==blobs[0],(name,'declined canonical SSA changed'));C['unchanged_declined_ssa']+=1
  for data in inputs:
   want=oracle(data);p=m.base.run([exe],data);check((p.returncode,p.stdout)==want,(name,mode,data,p.returncode,p.stdout.hex(),want));C['executions']+=1;C['exact_bytes']+=len(want[1])
 C['programs']+=1
 return blobs

def case(d,name,raw,oracle,policy=None,huge=False):
 try:return _case(d,name,raw,oracle,policy,huge)
 except Exception as error:
  saved=ROOT/'evidence/r299/failures'/name;saved.mkdir(parents=True,exist_ok=True)
  for p in d.glob(name+'.*'):
   if p.is_file():shutil.copyfile(p,saved/p.name)
  (saved/'input.ir').write_bytes(raw)
  (saved/'failure.json').write_text(json.dumps({'error':repr(error),'policy':policy,'huge':huge,'inputs_hex':['00'+bytes(range(1,25)).hex(),'01'+bytes(range(255,230,-1)).hex(),'','ff00']},indent=2)+'\n')
  raise

def main():
 t=time.perf_counter();rng=random.Random(2991701)
 with tempfile.TemporaryDirectory(prefix='kru-r299-bit-linear-') as td:
  d=Path(td)
  for tag in (1,2,3,4):
   w=64 if tag in (2,3) else 32;mask=(1<<w)-1
   for j in range(24):
    n=[0,1,2,31,127,128,129,257][j%8];params=[rng.randrange(1,w) for _ in range(3)];kind='xorshift_const' if j%2 else 'xorshift'
    if kind.endswith('_const'):params.append(rng.getrandbits(w))
    seeds=[rng.getrandbits(w),rng.choice([0,mask,1<<(w-1),rng.getrandbits(w)])]
    raw,oracle=program(tag,seeds,-17,-17+n*3,kind,params,step=3,pressure=[0,9,16][j%3],exit_first=bool(j%2),commute=bool(j//2%2))
    # General matrices are suppressed below 128 iterations; compact reduced
    # maps (including zero-trip identity) remain legal.
    blobs=case(d,f'random_{tag}_{j}',raw,oracle,policy=True if n==0 or n>=128 else None)
    if n<128:
     num=struct.unpack_from('<I',blobs[2],20)[0]
     for i in range(num):check(struct.unpack_from('<I',blobs[2],24+72*i+24)[0]!=3,'matrix profitability floor')
   # Every valid count, logical shift exhaustion and signed-bit replication.
   for k in range(w):
    for kind in ('shift','sarxor'):
     raw,oracle=program(tag,[mask,1<<(w-1)],0,257,kind,[k],pressure=9,exit_first=bool(k%2))
     case(d,f'shift_{tag}_{kind}_{k}',raw,oracle,policy=True)
   if w==64:
    for n in (128,217,218):
     raw,oracle=program(tag,[mask,1<<(w-1)],0,n,'sarxor',[1],pressure=16,exit_first=True)
     case(d,f'cost_boundary_{tag}_{n}',raw,oracle,policy=(n>=218))
   # Poisoned OR overlap: biases are part of possible support. An OR with
   # two variable maps must not be silently treated as XOR.
   raw,oracle=program(tag,[mask,0],0,129,'or_bias',[255,1<<(w-1),mask^255],pressure=16,exit_first=True)
   case(d,f'or_bias_reject_{tag}',raw,oracle,policy=None) # primary per-bit pass may prove this form
   for kind,params in [('or_overlap',[255,1<<(w-1),mask^255]),('or_nonlinear',[1]),('and_nonlinear',[1])]:
    raw,oracle=program(tag,[mask,1<<(w-1)],0,129,kind,params,pressure=16,exit_first=True)
    case(d,f'nonlinear_or_and_{tag}_{kind}',raw,oracle,policy=False)
   for k in (w,w+1,mask):
    raw,oracle=program(tag,[mask,0],0,129,'xorshift',[k,1,1],pressure=9)
    case(d,f'invalid_shift_{tag}_{k}',raw,oracle,policy=False)
   for j in range(16):
    k=rng.randrange(1,w);lo=(1<<(w-k))-1;hi=mask^lo
    # Disjoint OR recombination, affine bias, dense mixing in different
    # source record order and widths.
    params=[lo,k,hi,w-k,rng.getrandbits(w)]
    raw,oracle=program(tag,[rng.getrandbits(w),mask],-3,384,'masked_mix',params,step=3,pressure=16,exit_first=bool(j%2))
    case(d,f'disjoint_{tag}_{j}',raw,oracle,policy=True)
 print(json.dumps({'release':'R299','bit_linear':C,'allocation_invariants':m.COUNTS,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
