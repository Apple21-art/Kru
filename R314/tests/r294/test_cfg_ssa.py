#!/usr/bin/env python3
"""Independent SSA graph verifier/interpreter, source oracle and native execution.
Host-side only; Python is never used by Kru's compilation/runtime path.
"""
from pathlib import Path
import json,os,random,struct,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/'kru'
COUNT={'source_cases':0,'raw_cases':0,'executions':0,'graphs':0,'assertions':0,'mutation_rejects':0,'mutation_accepts':0}

def check(c,m='assertion'):
 COUNT['assertions']+=1
 if not c:raise AssertionError(m)

def run(args,data=b'',timeout=8):
 return subprocess.run([str(x) for x in args],input=data,capture_output=True,timeout=timeout,cwd=ROOT)

def parse_graph(data):
 magic,version,n,v,b,slots,ret,phis,edges=struct.unpack_from('<8s8I',data)
 check((magic,version)==(b'KSSA294!',1))
 check(len(data)==40+b*20+n*20+2*b*v*4+v+slots+1)
 off=40
 blocks=[struct.unpack_from('<5I',data,off+i*20) for i in range(b)];off+=b*20
 inst=[struct.unpack_from('<5I',data,off+i*20) for i in range(n)];off+=n*20
 phi=[list(struct.unpack_from('<'+str(v)+'I',data,off+i*v*4)) for i in range(b)];off+=b*v*4
 outs=[list(struct.unpack_from('<'+str(v)+'I',data,off+i*v*4)) for i in range(b)];off+=b*v*4
 tags=data[off:off+v];stag=data[off+v:]
 check(sum(bool(x) for row in phi for x in row)==phis)
 check(sum(s!=0xffffffff for q in blocks if q[4] for s in q[2:4])==edges)
 reachable={i for i,x in enumerate(blocks) if x[4]}
 preds={i:set() for i in reachable}
 for i in reachable:
  for s in blocks[i][2:4]:
   if s!=0xffffffff:check(s in reachable);preds[s].add(i)
 # Independent iterative dominators; native implementation uses liveness,
 # not this algorithm. Verify every ordinary and PHI use against them.
 dom={i:({0} if i==0 else set(reachable)) for i in reachable}
 while True:
  new={i:({0} if i==0 else {i}|set.intersection(*(dom[p] for p in preds[i]))) for i in reachable}
  if new==dom:break
  dom=new
 defs={};types={}
 for i in reachable:
  for var,s in enumerate(phi[i]):
   if s:check(s not in defs);defs[s]=(i,-1);types[s]=tags[var]
  for j in range(blocks[i][0],blocks[i][1]):
   op,d,a,c,imm=inst[j]
   if d:
    check(d==j+1 and d not in defs);defs[d]=(i,j)
    # Original variable type is verified separately from raw input by native.
 for i in reachable:
  for j in range(blocks[i][0],blocks[i][1]):
   op,d,a,c,imm=inst[j]
   for s in (a,c):
    if s:
     check(s in defs,('missing SSA',i,j,s))
     db,di=defs[s];check(db in dom[i] and (db!=i or di<j),('dominance',i,j,s))
  for var,s in enumerate(phi[i]):
   if s:
    for p in preds[i]:
     x=outs[p][var];check(x in defs,('undefined phi input',i,p,var,x))
     check(defs[x][0] in dom[p],('phi edge dominance',i,p,var,x))
 check(slots>=max(defs,default=0))
 COUNT['graphs']+=1
 return blocks,inst,phi,outs,tags,stag

def interpret(g,inp):
 blocks,inst,phi,outs,tags,stag=g
 values={};block=0;pred=None;cursor=0;stdout=bytearray();steps=0
 while steps<1000000:
  steps+=1
  if pred is not None:
   updates={s:values[outs[pred][v]] for v,s in enumerate(phi[block]) if s}
   values.update(updates)
  nextblock=blocks[block][2]
  for pc in range(blocks[block][0],blocks[block][1]):
   steps+=1
   op,d,a,b,imm=inst[pc]
   x=values.get(a,0);y=values.get(b,0)
   width=64 if stag[d or a] in (2,3) else 32
   mask=(1<<width)-1
   if op==6:return x%256,bytes(stdout)
   if op==7:nextblock=blocks[block][2];break
   if op==8:nextblock=blocks[block][3 if x==0 else 2];break
   if op==1:z=imm if width==32 or imm<2**31 else imm-2**32
   elif op==25:z=imm<<32
   elif op==11:z=x
   elif op==2:z=x+y
   elif op==3:z=x-y
   elif op==4:z=x*y
   elif op in (19,26):z=x&y
   elif op in (20,27):z=x^y
   elif op in (21,28):z=x|y
   elif op in (9,14):z=int(x==y)
   elif op in (12,24):
    sw=64 if op==24 else 32
    signed=lambda q:q if q<2**(sw-1) else q-2**sw
    z=int(signed(x)<signed(y))
   elif op in (33,37):z=int(x<y)
   elif op in (22,23,41,29,30,34):
    if y>=width:return 101,bytes(stdout)
    if op in (22,29):z=x<<y
    elif op in (23,30):z=(x if x<2**(width-1) else x-2**width)>>y
    else:z=x>>y
   elif op==43:
    z=inp[cursor] if cursor<len(inp) else -1
    cursor+=1
   elif op==38:
    if x>255:return 101,bytes(stdout)
    stdout.append(x);z=1
   else:raise AssertionError(('unknown SSA opcode',op))
   values[d]=z&mask
  if nextblock==0xffffffff:raise AssertionError('interpreter fallthrough')
  pred,block=block,nextblock
 raise AssertionError('SSA interpreter instruction budget')

def ir_packet(records,tags,ret=1):
 n=len(records)
 return b'KRMIR242'+struct.pack('<6I',1,n,0,n,0,0)+b''.join(struct.pack('<BBH4I',op,0,0,d,a,b,imm&0xffffffff) for op,d,a,b,imm in records)+b'KRMTYP42'+struct.pack('<II',1,n)+bytes([ret])+bytes(16)+struct.pack('<I',len(tags))+bytes(tags)+b'\0'

def case(d,name,code,want,inputs=(b'',),raw=False,legacy=True):
 src=d/(name+('.ir' if raw else '.kru'))
 if raw:src.write_bytes(code);COUNT['raw_cases']+=1
 else:src.write_text(code);COUNT['source_cases']+=1
 new=d/(name+'.elf');graph=d/(name+'.kssa')
 c=run([CLI,'cfg-native',src,new]);check(c.returncode==0,(name,c.returncode,c.stderr))
 c=run([CLI,'emit-cfg-ssa',src,graph]);check(c.returncode==0,(name,'graph',c.stderr))
 check(graph.stat().st_mode&0o111==0,'SSA is executable')
 g=parse_graph(graph.read_bytes())
 check(new.read_bytes()[:4]==b'\x7fELF')
 old=d/(name+'.old.elf')
 if legacy:
  c=run([CLI,'wide-native',src,old]);check(c.returncode==0,(name,'reference compile',c.stderr))
 wants=want if isinstance(want,list) else [want]*len(inputs)
 for inp,w in zip(inputs,wants):
  w=(w,b'') if isinstance(w,int) else w
  check(interpret(g,inp)==w,(name,'SSA interpreter',interpret(g,inp),w))
  p=run([new],inp);COUNT['executions']+=1
  check((p.returncode,p.stdout)==w,(name,inp,'new',p.returncode,p.stdout,w))
  if legacy:
   p=run([old],inp);COUNT['executions']+=1
   check((p.returncode,p.stdout)==w,(name,inp,'reference',p.returncode,p.stdout,w))
 return src,new,graph,g

def main():
 t0=time.perf_counter();rng=random.Random(2946007)
 with tempfile.TemporaryDirectory(prefix='kru-r294-cfg-') as tmp:
  d=Path(tmp)
  case(d,'nested','fn main()->i64{var x:i64=0;for i in 0..4{if i>1{x=x+3;}else{x=x+2;}}ret x;}',10)
  case(d,'early','fn main()->i32{let a:i32=getc();if a<3{ret 7;}if a>6{ret 11;}ret 9;}',[7,7,9,11],inputs=[b'',b'\x02',b'\x05',b'\x07'])
  case(d,'read_loop','fn main()->i32{var s:i32=0;for i in 0..3{let a:i32=getc();if a<0{s=s+7;}else{s=s+a;}}ret s;}',[21,12,15],inputs=[b'',bytes([1,2,9]),bytes([1])])
  case(d,'putc_loop','fn main()->i32{for i in 0..3{putc(65+i);}ret 17;}',(17,b'ABC'))
  case(d,'shift_trap','fn main()->i32{let n:i32=getc();ret 1<<n;}',[2,101,101],inputs=[b'\1',b'\x20',b''])
  case(d,'putc_trap','fn main()->i32{putc(256);ret 0;}',101)
  case(d,'nested_while','fn main()->i32{var s:i32=0;var i:i32=0;while i<7{var j:i32=0;while j<5{if j==i{s=s+3;}else{if j<i{s=s+2;}else{s=s+1;}}j=j+1;}i=i+1;}ret s;}',65)
  case(d,'width_i32','fn main()->i32{var x:i32=2147483647;for i in 0..3{x=x+1;}if x<0{ret 91;}ret 8;}',91)
  case(d,'width_u64','fn main()->i32{var x:u64=18446744073709551615;for i in 0..2{x=x+1;}if x>0{ret 71;}ret 8;}',71)
  case(d,'width_i64','fn main()->i64{var x:i64=9223372036854775807;for i in 0..3{x=x+1;}if x<0{ret 44;}ret 8;}',44)
  case(d,'width_u32','fn main()->i32{var x:u32=4294967295;for i in 0..2{x=x+1;}if x>0{ret 83;}ret 8;}',83)
  # Pure branch loops with independent integer oracles, all scalar widths.
  for q in range(180):
   n=rng.randrange(1,17);m=rng.randrange(1,9);a=rng.randrange(-40,41);k=rng.randrange(1,12);ty=['i32','i64'][q%2]
   val=a
   for i in range(n):
    for j in range(m):
     val=val+k if i<j else val-j
   code=f'fn main()->{ty}{{var x:{ty}={a};for i in 0..{n}{{for j in 0..{m}{{if i<j{{x=x+{k};}}else{{x=x-j;}}}}}}ret x;}}'
   # i32 induction values cannot be implicitly used as i64 operands.
   if ty=='i64':
    code=f'fn main()->i64{{var x:i64={a};for i in 0..{n}{{for j in 0..{m}{{if i<j{{x=x+{k};}}else{{x=x-3;}}}}}}ret x;}}'
    val=a+sum(k if i<j else -3 for i in range(n) for j in range(m))
   case(d,f'random{q}',code,val%256)
  # Hand-authored CFGs exercise joins not tied to source parser templates.
  # Parallel-copy cycle: loop swaps a,b through an explicit temporary.
  rs=[(1,0,0,0,3),(1,1,0,0,7),(1,2,0,0,0),(1,3,0,0,5),(1,4,0,0,1),
      (12,5,2,3,0),(8,0,5,0,14),(11,6,0,0,0),(11,0,1,0,0),(11,1,6,0,0),
      (2,2,2,4,0),(7,0,0,0,5),(1,7,0,0,0),(6,7,0,0,0),
      (1,7,0,0,10),(4,7,0,7,0),(2,7,7,1,0),(6,7,0,0,0)]
  case(d,'phi_swap',ir_packet(rs,[1]*8),73,raw=True,legacy=False)
  # Irreducible strongly connected region with two entries (1 and 4).
  rs=[(1,0,0,0,0),(1,1,0,0,1),(1,2,0,0,6),(43,3,0,0,0),(8,0,3,0,9),
      (2,0,0,1,0),(12,4,0,2,0),(8,0,4,0,13),(7,0,0,0,9),
      (2,0,0,1,0),(12,4,0,2,0),(8,0,4,0,13),(7,0,0,0,5),(6,0,0,0,0)]
  case(d,'irreducible',ir_packet(rs,[1]*5),6,inputs=[b'\0',b'\1',b''],raw=True,legacy=False)
  # A value defined only along one reachable predecessor must fail.
  bad=ir_packet([(43,0,0,0,0),(8,0,0,0,4),(1,1,0,0,9),(7,0,0,0,5),(7,0,0,0,5),(6,1,0,0,0)],[1,1])
  f=d/'undefined.ir';f.write_bytes(bad)
  for mode in ['cfg-native','emit-cfg-ssa']:
   out=d/(mode+'.bad');p=run([CLI,mode,f,out]);check(p.returncode>0 and not out.exists(),('undefined accepted',mode))
  # Unsupported source must reject instead of silently selecting mature codegen.
  for i,code in enumerate(['fn f(n:f64)->f64{ret n;}fn main()->i32{ret f(float64(3))>float64(2);}',
     'fn main()->i32{own b:buffer=buf(4);ret b[0];}',
     'fn main()->i32{let a:f64=float64(4);ret a>float64(3);}']):
   f=d/f'unsupported{i}.kru';f.write_text(code);out=d/f'unsupported{i}.elf'
   p=run([CLI,'cfg-native',f,out]);check(p.returncode>0 and not out.exists(),('fallback',i))
  # Explicit resource boundaries (accepted maximum and first rejected).
  for name,packet,accepted in [
    ('records_max',ir_packet([(1,0,0,0,3)]*1023+[(6,0,0,0,0)],[1]),True),
    ('records_over',ir_packet([(1,0,0,0,3)]*1024+[(6,0,0,0,0)],[1]),False),
    ('vregs_max',ir_packet([(1,255,0,0,3),(6,255,0,0,0)],[1]*256),True),
    ('vregs_257',ir_packet([(1,256,0,0,3),(6,256,0,0,0)],[1]*257),True),
    ('vregs_over',ir_packet([(1,1024,0,0,3),(6,1024,0,0,0)],[1]*1025),False),
    ('blocks_max',ir_packet([(1,0,0,0,3),(6,0,0,0,0)]+[(6,0,0,0,0)]*255,[1]),True),
    ('blocks_over',ir_packet([(1,0,0,0,3),(6,0,0,0,0)]+[(6,0,0,0,0)]*256,[1]),False)]:
   f=d/(name+'.ir');f.write_bytes(packet);out=d/(name+'.elf')
   p=run([CLI,'cfg-native',f,out]);check((p.returncode==0)==accepted,(name,p.returncode))
   if accepted:check(run([out]).returncode==3,name)
   else:check(not out.exists(),name)
  # Mutate packets only; accepted packets need not terminate, so do not run.
  base=ir_packet(rs,[1]*5)
  for i in range(1400):
   data=bytearray(base)
   if i%7==0:data=data[:rng.randrange(len(data))]
   else:
    for _ in range(1+rng.randrange(4)):
     j=rng.randrange(len(data));data[j]^=1<<rng.randrange(8)
   f=d/'mutant.ir';f.write_bytes(data);out=d/'mutant.elf';out.unlink(missing_ok=True)
   p=run([CLI,'cfg-native',f,out],timeout=3)
   check(p.returncode>=0,('crash',i,p.returncode))
   if p.returncode==0:
    COUNT['mutation_accepts']+=1;check(out.read_bytes()[:4]==b'\x7fELF')
    graph=d/'mutant.kssa';graph.unlink(missing_ok=True)
    q=run([CLI,'emit-cfg-ssa',f,graph]);check(q.returncode==0);parse_graph(graph.read_bytes())
   else:COUNT['mutation_rejects']+=1;check(not out.exists(),('partial',i))
 print(json.dumps({'release':'R294','counts':COUNT,'elapsed_seconds':round(time.perf_counter()-t0,3)},indent=2))
if __name__=='__main__':main()
