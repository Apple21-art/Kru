#!/usr/bin/env python3
"""All result bits + induction/predicate + effects + live-state preservation.
Varied typed IR, non-topological layouts, independent Python exact-byte
oracles, canonical SSA interpretation and frozen native compiler references.
"""
from pathlib import Path
import importlib.util,json,random,struct,subprocess,tempfile,time
from loop_packets import program
ROOT=Path(__file__).resolve().parents[2]
def module(name,path):
 s=importlib.util.spec_from_file_location(name,ROOT/path);m=importlib.util.module_from_spec(s);s.loader.exec_module(m);return m
v=module('proof298','tools/verification/verify_loop_summaries298.py');m=v.allocation
OLD=list((ROOT/'.kru-releases').glob('r296-*'));assert len(OLD)==1
R297=list((ROOT/'.kru-releases').glob('r297-*'));assert len(R297)==1
COUNT={'programs':0,'assertions':0,'executions':0,'oracle_bytes':0,'summary_plans_proved':0,'negative_cases':0,'backward_exit_layouts':0,'huge_trip_programs':0,'unit_stride_ssa_parity':0}

def check(c,msg):
 COUNT['assertions']+=1
 if not c:raise AssertionError(msg)

def case(d,name,packet,oracle,expected_plan=True,huge=False):
 src=d/(name+'.ir');src.write_bytes(packet);graph=d/(name+'.kssa');reg=d/(name+'.kreg');loop=d/(name+'.klop')
 for cmd,out in [('emit-cfg-ssa',graph),('emit-cfg-alloc',reg),('emit-cfg-loops',loop)]:
  p=m.base.run([ROOT/'kru',cmd,src,out]);check(p.returncode==0,(name,cmd,p.stderr))
 plans=v.verify(graph.read_bytes(),reg.read_bytes(),loop.read_bytes());COUNT['summary_plans_proved']+=len(plans)
 check(bool(plans)==expected_plan,(name,'summary policy',plans));COUNT['negative_cases']+=not expected_plan
 inputs=[b'\0'+bytes(range(1,25)),b'\1'+bytes(range(255,230,-1)),b'',b'\xff\0']
 g=m.base.parse_graph(graph.read_bytes())
 COUNT['backward_exit_layouts']+=any(bb[3]!=0xffffffff and bb[3]<i and g[0][bb[2]][2]==i for i,bb in enumerate(g[0]) if bb[2]!=0xffffffff)
 if not huge:
  for data in inputs:check(m.base.interpret(g,data)==oracle(data),(name,'canonical SSA oracle',data))
 else:COUNT['huge_trip_programs']+=1
 modes=['new','stack',*(['r296'] if not huge else []),*(['r297'] if not huge or all(p['stride']==1 for p in plans) else [])]
 new_bytes=None
 for mode in modes:
  exe=d/(name+'.'+mode+'.elf');cli=OLD[0]/'kru' if mode=='r296' else R297[0]/'kru' if mode=='r297' else ROOT/'kru'
  p=m.base.run([cli,'cfg-native',src,exe,*(['--stack-only'] if mode=='stack' else [])]);check(p.returncode==0,(name,mode,p.stderr))
  if mode=='new':new_bytes=exe.read_bytes()
  if mode=='r297' and plans and all(p['stride']==1 for p in plans):
   old_graph=d/(name+'.old.kssa');q=m.base.run([cli,'emit-cfg-ssa',src,old_graph]);check(q.returncode==0 and old_graph.read_bytes()==graph.read_bytes(),(name,'unit-stride SSA parity'));COUNT['unit_stride_ssa_parity']+=1
  for data in inputs:
   want=oracle(data);p=m.base.run([exe],data);check((p.returncode,p.stdout)==want,(name,mode,data,p.returncode,p.stdout.hex(),want));COUNT['executions']+=1;COUNT['oracle_bytes']+=len(want[1])
 COUNT['programs']+=1

def main():
 t=time.perf_counter();rng=random.Random(2981701)
 with tempfile.TemporaryDirectory(prefix='kru-r298-adversarial-') as td:
  d=Path(td)
  for tag in (1,2,3,4):
   w=64 if tag in (2,3) else 32;mask=(1<<w)-1
   for q in range(48):
    seeds=[rng.getrandbits(w),rng.choice([0,1,mask,1<<(w-1),rng.getrandbits(w)])]
    start=rng.choice([-2147483648,-19,-1,0,2147483600]);step=rng.choice([1,2,3,7,127,65535,2147483647]);N=min(rng.choice([0,1,2,3,7,31,32,33]),(2147483647-start)//step)
    end=start+(N-1)*step+rng.randrange(1,step+1) if N else max(-2147483648,start-rng.randrange(4))
    kind=['affine','bit','bit_tree','rot'][q%4]
    if kind=='affine':params=[rng.choice([0,1,mask,127,128,0x80000000,rng.getrandbits(w)]),rng.getrandbits(w)]
    elif kind in ('bit','bit_tree'):params=[rng.getrandbits(w),rng.getrandbits(w)]
    else:k=rng.randrange(1,w);params=[k,w-k]
    first=bool(q%2)
    packet,oracle=program(tag,seeds,start,end,kind,params,pressure=[0,9,16][q%3],exit_first=first,step=step,commute=bool(q//2%2))
    case(d,f'valid_{tag}_{q}',packet,oracle)
   # Every valid static rotate count, both joins, both operand orders,
   # all four declared integer types. Observe every output bit.
   for k in range(1,w):
    for join in ('|','^'):
     for reverse in (False,True):
      packet,oracle=program(tag,[1<<(w-1),mask^0x12345],-7,13,'rot',[k,w-k],pressure=9,exit_first=reverse,step=3,join=join,reverse=reverse)
      case(d,f'rotate_domain_{tag}_{k}_{ord(join)}_{int(reverse)}',packet,oracle)
   edges=[0,1,127,128,(-128)&mask,(-129)&mask,2147483647,2147483648,(-2147483648)&mask,4294967295,4294967296&mask,mask,1<<(w-1)]
   for j,M in enumerate(edges):
    A=edges[(j+5)%len(edges)]
    packet,oracle=program(tag,[mask,1<<(w-1)],-7,-1,'affine',[M,A],pressure=16,exit_first=bool(j%2),step=7)
    case(d,f'immediate_boundaries_{tag}_{j}',packet,oracle)
   for kind,params,step in [('nonlinear',[],1),('effect',[3],1),('bad_rotate',[w,0],1),('affine',[3,7],2),('bad_rotate',[1,w],1),('bad_rotate',[7,w-8],1)]:
    packet,oracle=program(tag,[mask,mask>>1],-3,4,kind,params,pressure=12,exit_first=True,step=step)
    case(d,f'reject_{tag}_{kind}_{len(params)}_{step}_{params}',packet,oracle,expected_plan=(kind=='affine' and step==2))
   for j,(start,end,step,accepted) in enumerate([(2147483644,2147483647,3,True),(-2147483648,2147483646,2147483647,True),(-2,0,2147483647,True),(2147483647,-2147483648,2147483647,True),(7,3,0,False),(7,3,-1,False)]):
    packet,oracle=program(tag,[mask,mask>>1],start,end,'affine',[3,7],pressure=12,exit_first=bool(j%2),step=step,commute=bool(j%3))
    case(d,f'stride_boundary_{tag}_{j}',packet,oracle,expected_plan=accepted)
   for stride in (1,3,7):
    end=2147483643 if stride==7 else 2147483647
    N=(end+2147483648+stride-1)//stride;final=-2147483648+N*stride
    for kind,params in [('affine',[3,7]),('bit',[mask^0xa7,0xb7]),('rot',[7,w-7])]:
     packet,oracle=program(tag,[mask,mask>>1],-2147483648,end,kind,params,pressure=12,exit_first=True,step=stride)
     if kind!='affine':
      # Independent finite-state cycle detection, not the native parity or
      # rotation-count formula. These maps have cycles of at most 64 states.
      def fast(data,kind=kind,params=params,w=w,mask=mask,N=N,final=final):
       x=[mask,mask>>1][(data[0] if data else -1)!=0];seen={};i=0
       def apply(x):return ((x<<params[0])|(x>>params[1]))&mask if kind=='rot' else (x&params[0])^params[1]
       while i<N and x not in seen:seen[x]=i;x=apply(x);i+=1
       if i<N:
        remaining=(N-i)%(i-seen[x])
        for _ in range(remaining):x=apply(x)
       rest=bytes(data[i+1] if i+1<len(data) else 255 for i in range(12))
       return 19,b'PQ'+x.to_bytes(w//8,'little')+(final&0xffffffff).to_bytes(4,'little')+b'\0'+rest
      oracle=fast
     case(d,f'huge_{tag}_{kind}_{stride}',packet,oracle,huge=True)
 print(json.dumps({'release':'R298','adversarial_loops':COUNT,'allocation_invariants':m.COUNTS,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
