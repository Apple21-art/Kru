#!/usr/bin/env python3
"""Independent canonical-SSA execution, full-width source oracles, native
loop-plan inspection, physical-location proof, retained compiler differential.
Host verification only: production compiler remains syscall-only assembly.
"""
from pathlib import Path
import concurrent.futures,importlib.util,json,random,struct,tempfile,time
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('alloc',ROOT/'tests/r295/test_register_allocation.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
proof_spec=importlib.util.spec_from_file_location('proof298',ROOT/'tools/verification/verify_loop_summaries298.py');proof=importlib.util.module_from_spec(proof_spec);proof_spec.loader.exec_module(proof)
OLD=list((ROOT/'.kru-releases').glob('r296-*'));assert len(OLD)==1
COUNT={'cases':0,'assertions':0,'accepted_plans':0,'rejected_candidates':0,'r296_executions':0,'huge_trip_cases':0}

def check(c,why='loop assertion'):
 COUNT['assertions']+=1
 if not c:raise AssertionError(why)

def plans(d,name,src,g):
 out=d/(name+'.klop');p=m.base.run([ROOT/'kru','emit-cfg-loops',src,out]);check(p.returncode==0,(name,p.stderr))
 b=out.read_bytes();magic,ver,n,B,num=struct.unpack_from('<8s4I',b)
 check(magic==b'KLOP297!' and ver in (1,2) and (n,B)==(len(g[1]),len(g[0])),'loop header')
 check(len(b)==24+72*num and not out.stat().st_mode&0o111,'loop size/mode')
 ps=[struct.unpack_from('<8I5Q',b,24+72*i) for i in range(num)]
 for h,body,e,iv,a,cmp,kind,w,N,fin,x,y,reserved in ps:
  check(g[0][h][2:4]==(body,e) and g[0][body][2:4]==(h,0xffffffff),'loop shape')
  check(kind in (1,2,5) and w in (32,64) and reserved==0,'plan type')
  check(g[5][iv]==1 and g[5][a] in ((1,4) if w==32 else (2,3)),'plan SSA types')
  check(N<=4294967295 and fin<=0xffffffff and x<(1<<w) and y<(1<<w),'plan domain')
  COUNT['accepted_plans']+=1
 reg=d/(name+'.reg.kreg')
 if not reg.exists():
  p=m.base.run([ROOT/'kru','emit-cfg-alloc',src,reg]);check(p.returncode==0,(name,p.stderr))
 graph=d/(name+'.kssa');check(len(proof.verify(graph.read_bytes(),reg.read_bytes(),b))==num,'independent plan proof')
 return ps

def case(d,name,code,want=19,inputs=(b'\0',b'\1'),kind=None,huge=False,raw=False):
 if huge:
  src=d/(name+'.kru');src.write_text(code);exe=d/(name+'.elf');graph=d/(name+'.kssa')
  p=m.base.run([ROOT/'kru','cfg-native',src,exe]);check(p.returncode==0,(name,p.stderr))
  p=m.base.run([ROOT/'kru','emit-cfg-ssa',src,graph]);check(p.returncode==0,(name,p.stderr))
  g=m.base.parse_graph(graph.read_bytes());COUNT['huge_trip_cases']+=1
  for data in inputs:
   p=m.base.run([exe],data);check((p.returncode,p.stdout)==(want,b''),(name,p.returncode,p.stdout))
  stack=d/(name+'.stack.elf');p=m.base.run([ROOT/'kru','cfg-native',src,stack,'--stack-only']);check(p.returncode==0,(name,p.stderr))
  for data in inputs:
   p=m.base.run([stack],data);check((p.returncode,p.stdout)==(want,b''),(name,'huge stack',p.returncode,p.stdout))
  # Frozen baseline would execute billions of iterations; do not run it.
 else:
  src,exe,graph,g=m.audited_case(d,name,code,want,inputs,raw=raw,legacy=not raw)
  old=d/(name+'.r296.elf');p=m.base.run([OLD[0]/'kru','cfg-native',src,old]);check(p.returncode==0,(name,p.stderr))
  wants=want if isinstance(want,list) else [want]*len(inputs)
  for data,w in zip(inputs,wants):
   w=(w,b'') if isinstance(w,int) else w
   p=m.base.run([old],data);check((p.returncode,p.stdout)==w,(name,'R296',p.returncode,p.stdout,w));COUNT['r296_executions']+=1
 ps=plans(d,name,src,g)
 if kind is None:check(not ps,(name,'unsafe or unsupported loop summarized',ps));COUNT['rejected_candidates']+=1
 else:check(len(ps)==1 and ps[0][6]==kind,(name,'missing expected summary',kind,ps))
 COUNT['cases']+=1
 return ps

def literal(x,w,signed):
 x&=(1<<w)-1
 return str(x-(1<<w) if signed and x>=(1<<(w-1)) else x)

def oracle_affine(x,m,a,n,w):
 # Independent 2x2 matrix exponentiation, modulo the declared width.
 mask=(1<<w)-1
 def mul(a,b):return tuple(sum(a[i*2+k]*b[k*2+j] for k in range(2))&mask for i in range(2) for j in range(2))
 z=(1,0,0,1);p=(m&mask,a&mask,0,1)
 while n:
  if n&1:z=mul(z,p)
  p=mul(p,p);n>>=1
 return (z[0]*x+z[1])&mask

def source(ty,w,sgn,seeds,start,end,body,step=None,affine=None):
 N=max(end-start,0);mask=(1<<w)-1;want=[]
 for x in seeds:
  if affine:x=oracle_affine(x,*affine,N,w)
  else:
   for _ in range(N):x=step(x)&mask
  want.append(literal(x,w,sgn))
 return f'fn main()->i32{{let a:i32=getc();var x:{ty}={literal(seeds[0],w,sgn)};if a>0{{x={literal(seeds[1],w,sgn)};}}for i in {start}..{end}{{{body}}}if a>0{{if x=={want[1]}{{ret 19;}}}}else{{if x=={want[0]}{{ret 19;}}}}ret 7;}}'

def main():
 t=time.perf_counter();rng=random.Random(297771)
 with tempfile.TemporaryDirectory(prefix='kru-r297-loop-') as td:
  d=Path(td)
  for ty,w,sgn in [('i32',32,True),('u32',32,False),('i64',64,True),('u64',64,False)]:
   seeds=[rng.getrandbits(w),rng.getrandbits(w)]
   for j,(mul,add) in enumerate([(0,7),(1,0),(1,3),(-1,127),(3,-7),(1664525,1013904223),(0x80000001,0xffffffff),(rng.getrandbits(w),rng.getrandbits(w))]):
    for n in (0,1,2,17,63):
     body=f'x=x*{literal(mul,w,sgn)}+{literal(add,w,sgn)};'
     # Even zero multipliers retain a canonical loop PHI in this profile.
     code=source(ty,w,sgn,seeds,0,n,body,affine=(mul,add))
     expected=1
     ps=case(d,f'aff_{ty}_{j}_{n}',code,kind=expected)
     if ps:
      M,A=ps[0][10:12]
      for x in seeds:check((M*x+A)&((1<<w)-1)==oracle_affine(x,mul,add,n,w),'matrix/plan mismatch')
   for j,(keep,toggle) in enumerate([(0xf0f0f0f0,0xdeadbeef),((1<<w)-1,0xa7), (0,0x5a)]):
    for n in (0,1,2,3,32,33):
     code=source(ty,w,sgn,seeds,-3,n-3,f'x=(x&{literal(keep,w,sgn)})^{literal(toggle,w,sgn)};',step=lambda x:(x&keep)^toggle)
     case(d,f'bit_{ty}_{j}_{n}',code,kind=2 if n else 1)
   if not sgn:
    for k in (1,7,w-1):
     for n in (0,1,2,33):
      for join in ('|','^'):
       body=f'x=(x<<{k}){join}(x>>{w-k});'
       code=source(ty,w,sgn,seeds,0,n,body,step=lambda x:((x<<k)|(x>>(w-k))))
       ps=case(d,f'rot_{ty}_{k}_{n}_{ord(join)}',code,kind=5)
       check(ps[0][10]==(k*n)%w,'rotate count')
   # A negative trip interval and the full signed-i32 induction span.
   code=source(ty,w,sgn,seeds,7,-9,'x=x*3+7;',affine=(3,7))
   case(d,f'negative_trip_{ty}',code,kind=1)
   code=source(ty,w,sgn,seeds,-2147483648,2147483647,'x=x*3+7;',affine=(3,7))
   ps=case(d,f'huge_{ty}',code,kind=1,huge=True);check(ps[0][8:10]==(4294967295,2147483647),'huge induction')
  for j in range(48):
   w=rng.choice((32,64));sgn=bool(rng.randrange(2));ty=('i' if sgn else 'u')+str(w);mask=(1<<w)-1
   P,Q,A,B=[rng.getrandbits(w) for _ in range(4)];seeds=[rng.getrandbits(w),rng.getrandbits(w)]
   n=rng.randrange(1,64);body=f'x=(x*{literal(P,w,sgn)}+{literal(A,w,sgn)})-(x*{literal(Q,w,sgn)}-{literal(B,w,sgn)});'
   code=source(ty,w,sgn,seeds,-11,n-11,body,affine=(P-Q,A+B))
   case(d,'random_affine_tree'+str(j),code,kind=1)
  case(d,'zero_trip_effect','fn main()->i32{var x:i32=1;for i in 5..3{putc(65);x=x+3;}ret 7;}',7)
  case(d,'zero_trip_invalid_shift','fn main()->i32{var x:u32=1;for i in 5..3{x=(x<<32)|(x>>0);}ret 7;}',7)
  case(d,'output_effect','fn main()->i32{var x:i32=1;for i in 0..3{putc(65);x=x+3;}ret x;}',(10,b'AAA'))
  case(d,'input_effect','fn main()->i32{var x:i32=0;for i in 0..2{x=getc();}ret x;}',[66,68],inputs=[b'AB',b'CD'])
  case(d,'invalid_shift','fn main()->i32{var x:u32=1;for i in 0..2{x=(x<<32)|(x>>0);}ret 7;}',101)
  case(d,'signed_shift','fn main()->i32{var x:i32=-123456;for i in 0..3{x=(x<<7)|(x>>25);}if x==-1{ret 19;}ret 7;}',19)
  case(d,'nonlinear','fn main()->i32{var x:u32=3;for i in 0..4{x=x*x;}if x==43046721{ret 19;}ret 7;}',19)
  case(d,'extra_recurrence','fn main()->i32{var x:i32=1;var y:i32=2;for i in 0..3{x=x+3;y=y+5;}ret x+y;}',27)
  case(d,'induction_escape','fn main()->i32{var x:i32=1;var y:i32=0;for i in 0..3{x=x+3;y=i+7;}ret x+y;}',19)
  case(d,'accumulation_depends_counter','fn main()->i32{var x:i32=0;for i in 0..8{x=x+i;}ret x;}',28)
  case(d,'body_cfg','fn main()->i32{var x:i32=0;for i in 0..8{if i<4{x=x+1;}else{x=x+3;}}ret x;}',16)
  case(d,'unknown_bound','fn main()->i32{let n:i32=getc();var x:i32=0;for i in 0..n{x=x+3;}ret x;}',[0,3])
  for w in (32,64):
   mask=(1<<w)-1;seeds=[rng.getrandbits(w),rng.getrandbits(w)];ty='u'+str(w)
   code=source(ty,w,False,seeds,0,17,'x=(x&252645135)|(x^2779096485);',step=lambda x:(x&252645135)|(x^2779096485))
   case(d,'bit_composition'+str(w),code,kind=2)
   k1,k2=7,3
   rot=lambda x,k:((x<<k)|(x>>(w-k)))&mask
   code=source(ty,w,False,seeds,0,17,f'x=(x<<{k1})|(x>>{w-k1});x=(x<<{k2})|(x>>{w-k2});',step=lambda x:rot(rot(x,k1),k2))
   case(d,'rotate_composition'+str(w),code,kind=5)
  decl=''.join(f'let a{i}:i32=getc();' for i in range(12));summ='+'.join(f'a{i}' for i in range(12))
  code=f'fn main()->i32{{{decl}var x:i32=1;for i in 0..17{{x=x*3+7;}}ret x+{summ};}}'
  want=(oracle_affine(1,3,7,17,32)+sum(range(1,13)))%256
  case(d,'pressure_summary',code,want,inputs=[bytes(range(1,13))],kind=1)
  # A header comparison that escapes the loop must become false at exit;
  # both the final counter and accumulator remain observable.
  rs=[(1,0,0,0,0),(43,1,0,0,0),(1,2,0,0,3),(1,3,0,0,1),
      (12,4,0,2,0),(8,0,4,0,9),(2,1,1,3,0),(2,0,0,3,0),(7,0,0,0,4),
      (2,5,0,4,0),(2,6,1,5,0),(6,6,0,0,0)]
  case(d,'materialized_exit_cmp',m.base.ir_packet(rs,[1]*7),[6,7],kind=1,raw=True)
  changed=rs[:];changed[3]=(1,3,0,0,2)
  case(d,'positive_non_unit_step',m.base.ir_packet(changed,[1]*7),[8,9],kind=1,raw=True)
  # New audit output shares the anonymous-inode publisher, including its
  # no-overwrite race and umask contract.
  src=d/'publication.kru';src.write_text('fn main()->i32{var x:i32=1;for i in 0..5{x=x*3+7;}ret x;}')
  target=d/'race.klop'
  with concurrent.futures.ThreadPoolExecutor(max_workers=24) as pool:
   futures=[pool.submit(m.base.run,[ROOT/'kru','emit-cfg-loops',src,target]) for _ in range(24)]
   outcomes=[f.result() for f in futures]
  check(sum(p.returncode==0 for p in outcomes)==1,'loop report simultaneous publishers')
  original=target.read_bytes();check(m.base.run([ROOT/'kru','emit-cfg-loops',src,target]).returncode!=0 and target.read_bytes()==original,'loop report overwrite')
  private=d/'private.klop'
  import subprocess
  p=subprocess.run([str(ROOT/'kru'),'emit-cfg-loops',str(src),str(private)],capture_output=True,umask=0o077)
  check(p.returncode==0 and private.stat().st_mode&0o777==0o600,'loop report umask')
  for flags in [('--cfg-loops','--cfg-native'),('--cfg-loops','--stack-only'),('--cfg-loops','--debug')]:
   out=d/'bad.klop';p=m.base.run([ROOT/'kru-wide180',src,out,*flags]);check(p.returncode!=0 and not out.exists(),('audit option conflict',flags))
  # Two consecutive eligible loops must each preserve their entry values.
  code='fn main()->i32{var x:u32=3;for i in 0..17{x=x*3+7;}for j in 0..33{x=(x<<7)|(x>>25);}if x=='+str(((lambda x:((x<<7)|(x>>25))&0xffffffff)(oracle_affine(3,3,7,17,32))))+'{ret 19;}ret 7;}'
  # 33 rotates by 7 equal one rotate by 7 modulo 32.
  src,exe,graph,g=m.audited_case(d,'two_loops',code,19,[b'']);ps=plans(d,'two_loops',src,g);check(len(ps)==2,'two summaries');COUNT['cases']+=1
 print(json.dumps({'release':'R297','loop_checks':COUNT,'allocation_checks':m.COUNTS,'canonical_ssa_checks':m.base.COUNT,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
