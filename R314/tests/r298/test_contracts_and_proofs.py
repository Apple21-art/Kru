#!/usr/bin/env python3
"""Exact resource boundaries, hostile packets, complete plan-bit corruption,
induction-overflow rejection, source interactions and strict-route provenance.
"""
from pathlib import Path
import importlib.util,json,struct,subprocess,tempfile,time
from loop_packets import Packet,program,affine
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('proof298',ROOT/'tools/verification/verify_loop_summaries298.py');v=importlib.util.module_from_spec(spec);spec.loader.exec_module(v);m=v.allocation
MODES=['cfg-native','emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'];COUNT={'assertions':0,'boundary_cases':0,'malformed_packets':0,'compiler_rejections':0,'plan_bit_mutations_rejected':0,'proof_structure_mutations_rejected':0,'overflow_guards':0,'source_interactions':0,'unsupported_route_rejections':0}

def check(c,why):
 COUNT['assertions']+=1
 if not c:raise AssertionError(why)

def run(args,data=b''):return m.base.run(args,data)

def export(d,name,raw):
 src=d/(name+'.ir');src.write_bytes(raw);blobs=[]
 for mode in MODES[1:]:
  out=d/(name+'.'+mode);p=run([ROOT/'kru',mode,src,out]);check(p.returncode==0,(name,mode,p.stderr));blobs.append(out.read_bytes())
 return src,blobs

def reject(d,name,raw):
 src=d/(name+'.ir');src.write_bytes(raw)
 for mode in MODES:
  out=d/(name+'.'+mode);p=run([ROOT/'kru',mode,src,out]);check(p.returncode>0 and not out.exists(),(name,mode,'crash/accepted/partial publication',p.returncode,p.stderr));COUNT['compiler_rejections']+=1

def small_loop(k=3,adds=1,start=0,end=17):
 p=Packet();x=p.const(7);i=p.const(start);bound=p.const(end);step=p.const(k);one=p.const(1);cmp=p.var()
 p.label('head');p.emit(12,cmp,i,bound);p.jump('exit',cmp)
 for _ in range(adds):p.emit(2,x,x,one)
 p.emit(2,i,i,step);p.jump('head');p.label('exit');p.emit(6,x);return p.finish()

def main():
 t=time.perf_counter()
 with tempfile.TemporaryDirectory(prefix='kru-r298-contracts-') as td:
  d=Path(td)
  expected_release=(ROOT/"VERSION").read_bytes().strip()+b" "
  for flag in ("--version","help"):
   p=run([ROOT/"kru",flag]);check(p.returncode==0 and p.stdout.startswith(b"Kru "+expected_release),(flag,"stale CLI release label"))
  # Every bit of every field in an actual nontrivial exported affine plan.
  src,blobs=export(d,'proof',small_loop());check(len(v.verify(*blobs))==1,'valid proof rejected')
  for i in range(len(blobs[2])*8):
   bad=bytearray(blobs[2]);bad[i//8]^=1<<(i%8)
   try:v.verify(blobs[0],blobs[1],bytes(bad))
   except ValueError:COUNT['plan_bit_mutations_rejected']+=1
   else:raise AssertionError(('plan bit corruption accepted',i))
  for which,offsets in [(0,[0,8,12,16,20,24,28,32,36]),(1,[0,8,12,16,20,24,28,32,36,40])]:
   for off in offsets:
    bad=bytearray(blobs[which]);bad[off:off+4]=b'\xff'*4;inputs=list(blobs);inputs[which]=bytes(bad)
    try:v.verify(*inputs)
    except ValueError:COUNT['proof_structure_mutations_rejected']+=1
    else:raise AssertionError(('proof structure corruption accepted',which,off))
  for which in range(3):
   for cut in [0,1,7,8,23,len(blobs[which])-1]:
    inputs=list(blobs);inputs[which]=inputs[which][:cut]
    try:v.verify(*inputs)
    except ValueError:COUNT['proof_structure_mutations_rejected']+=1
    else:raise AssertionError(('proof truncation accepted',which,cut))
  # Typed SSA corruption and edge-directory disagreement cannot be hidden
  # behind a syntactically well-formed loop plan or allocation proposal.
  head=struct.unpack_from('<8s8I',blobs[0]);_,_,n,V,B,S,*_=head
  types=40+B*20+n*20+2*B*V*4
  for offset,val in [(types,4),(types+V+struct.unpack_from('<I',blobs[2],44)[0],2)]:
   bad=bytearray(blobs[0]);bad[offset]=val
   try:v.verify(bytes(bad),blobs[1],blobs[2])
   except ValueError:COUNT['proof_structure_mutations_rejected']+=1
   else:raise AssertionError('typed SSA mutation accepted')
  parsed=v.graph(blobs[0]);branch=next(pc for pc,row in enumerate(parsed[1]) if row[0]==8)
  bad=bytearray(blobs[0]);struct.pack_into('<I',bad,40+B*20+branch*20+16,0)
  try:v.verify(bytes(bad),blobs[1],blobs[2])
  except ValueError:COUNT['proof_structure_mutations_rejected']+=1
  else:raise AssertionError('edge-directory corruption accepted')
  # Forged plans over actual compiler-rejected nonlinear/effect/trap loops.
  for j,(kind,params) in enumerate([('nonlinear',[]),('effect',[3]),('bad_rotate',[32,0])]):
   raw,oracle=program(4,[7,13],0,17,kind,params);src,parts=export(d,'forgery'+str(j),raw)
   g=v.graph(parts[0]);ctx=v.context(g,parts[1]);root,C,owner,preds=ctx;blocks,ins,phis,outs,tags,stag=g
   h=next(i for i,bb in enumerate(blocks) if bb[3]!=0xffffffff and ins[bb[1]-1][0]==8 and blocks[bb[2]][2]==i)
   body,exit=blocks[h][2:4];cmp=root(ins[blocks[h][1]-1][2]);iv=root(ins[cmp-1][2]);acc=next(q for q in phis[h] if q and root(q)==q and q!=iv)
   fake=b'KLOP297!'+struct.pack('<4I',1,len(ins),len(blocks),1)+struct.pack('<8I5Q',h,body,exit,iv,acc,cmp,1,32,17,17,1,0,0)
   try:v.verify(parts[0],parts[1],fake)
   except ValueError:COUNT['proof_structure_mutations_rejected']+=1
   else:raise AssertionError(('unsafe forged proof accepted',kind))
  # Near the full record bound: long expression dependencies use the
  # checker's explicit worklist rather than Python call-stack recursion.
  raw=small_loop(adds=1014,k=1,end=2);check(struct.unpack_from('<I',raw,12)[0]==1024,'record boundary generator')
  src,b=export(d,'records1024',raw);check(len(v.verify(*b))==1,'deep affine proof')
  for idx,flags in enumerate(([],['--stack-only'])):
   exe=d/('record-bound'+str(idx)+'.elf');p=run([ROOT/'kru','cfg-native',src,exe,*flags]);check(p.returncode==0,p.stderr);check(run([exe]).returncode==(7+2*1014)%256,'deep affine execution')
  COUNT['boundary_cases']+=1
  reject(d,'records1025',small_loop(adds=1015,k=1,end=2));COUNT['boundary_cases']+=1
  # Source-vreg and block counts: exactly at and one past the public cap.
  for limit in (256,257,1024,1025):
   p=Packet();x=p.const(19)
   while len(p.tags)<limit:p.var()
   p.emit(6,x);raw=p.finish()
   if limit==1025:reject(d,'vars1025',raw)
   else:
    src,b=export(d,'vars'+str(limit),raw);check(v.verify(*b)==[],'unused vregs have a loop')
    for idx,flags in enumerate(([],['--stack-only'])):
     out=d/('vars'+str(limit)+'-'+str(idx)+'.elf');p=run([ROOT/'kru','cfg-native',src,out,*flags]);check(p.returncode==0,p.stderr);check(run([out]).returncode==19,'vreg boundary execution')
   COUNT['boundary_cases']+=1
  for limit in (256,257):
   p=Packet();x=p.const(19)
   for i in range(limit-1):p.jump('b'+str(i));p.label('b'+str(i))
   p.emit(6,x);raw=p.finish()
   if limit==257:reject(d,'blocks257',raw)
   else:
    src,b=export(d,'blocks256',raw);check(v.verify(*b)==[],'linear blocks have a loop')
    for idx,flags in enumerate(([],['--stack-only'])):
     out=d/('blocks256'+str(idx)+'.elf');p=run([ROOT/'kru','cfg-native',src,out,*flags]);check(p.returncode==0,p.stderr);check(run([out]).returncode==19,'block boundary execution')
   COUNT['boundary_cases']+=1
  # Non-wrapping signed induction is a precondition, even when a huge
  # modular accumulator result would otherwise be easy to calculate.
  old=list((ROOT/'.kru-releases').glob('r297-*'));check(len(old)==1,'frozen R297 reference')
  for j,(lo,hi,k) in enumerate([(2147483646,2147483647,2),(-2147483648,2147483647,2147483647),(0,2147483647,2147483646),(0,1,0),(0,1,-1)]):
   raw=small_loop(k=k,start=lo,end=hi);src,b=export(d,'overflow'+str(j),raw);check(v.verify(*b)==[],'unsafe induction summarized')
   images=[]
   for idx,cli in enumerate((ROOT/'kru',old[0]/'kru')):
    exe=d/f'overflow{j}.{idx}.elf';p=run([cli,'cfg-native',src,exe]);check(p.returncode==0,p.stderr);images.append(exe.read_bytes())
   old_graph=d/f'overflow{j}.old.kssa';p=run([old[0]/'kru','emit-cfg-ssa',src,old_graph]);check(p.returncode==0 and old_graph.read_bytes()==b[0],'rejected induction canonical SSA changed');COUNT['overflow_guards']+=1
   # Deliberately do not run possibly nonterminating wrapped induction.
  # Single-field structural and type corruption, plus EVERY truncation.
  p=Packet();x=p.const(19);p.emit(6,x);raw=p.finish();n=2;footer=32+20*n
  mutations=[]
  for offset,val in [(0,0),(8,2),(12,0),(12,1025),(16,1),(20,1),(24,1),(28,1),(32,255),(33,1),(34,1),(36,1),(40,1),(44,1),(52,5),(56,1),(60,1),(64,1),(68,1),(footer,0),(footer+8,2),(footer+12,3),(footer+16,0),(footer+16,5),(footer+17,1),(footer+33,0),(footer+33,257),(footer+37,255)]:
   q=bytearray(raw)
   if offset in (0,32,33,34,52,footer,footer+16,footer+17,footer+37):q[offset]=val
   else:struct.pack_into('<I',q,offset,val)
   mutations.append(bytes(q))
  mutations.extend(raw[:i] for i in range(len(raw)));mutations.append(raw+b'\0')
  # Isolate typed opcode/ABI-role violations; every other record and
  # the final return remain valid, so rejection has one intended cause.
  for op,ta,tb,td in [(2,1,4,1),(3,2,3,2),(4,1,1,4),(9,1,4,1),(9,1,1,4),(12,4,4,1),(24,3,3,1),(33,2,2,1),(37,1,1,1),(22,1,2,1),(22,2,2,2),(29,1,1,1)]:
   p=Packet();x=p.const(3,ta);y=p.const(7,tb);dst=p.var(td);p.emit(op,dst,x,y);r=p.const(19);p.emit(6,r);mutations.append(p.finish())
  for op,source_tag,dest_tag in [(11,1,4),(38,2,1)]:
   p=Packet();x=p.const(3,source_tag);dst=p.var(dest_tag);p.emit(op,dst,x);r=p.const(19);p.emit(6,r);mutations.append(p.finish())
  for op,tag in [(25,1),(43,4)]:
   p=Packet();dst=p.var(tag);p.emit(op,dst);r=p.const(19);p.emit(6,r);mutations.append(p.finish())
  for i,bad in enumerate(mutations):reject(d,'bad'+str(i),bad);COUNT['malformed_packets']+=1
  # Source-side control-flow composition. Full-width equality is paired
  # with the canonical interpreter, frozen R294 and mature native reference.
  for ty,w in [('i32',32),('u32',32),('i64',64),('u64',64)]:
   x=affine(7,3,7,12,w);signed=ty[0]=='i';lit=x-(1<<w) if signed and x>=1<<(w-1) else x
   code=f'fn main()->i32{{var x:{ty}=7;var outer:i32=0;while outer<4{{var inner:i32=0;while inner<8{{x=x*3+7;inner=inner+3;}}outer=outer+1;}}if x=={lit}{{putc(65);ret 19;}}ret 7;}}'
   src,exe,graph,g=m.audited_case(d,'nested'+ty,code,(19,b'A'),[b''])
   reg=d/('nested'+ty+'.reg.kreg');lp=d/('nested'+ty+'.klop');p=run([ROOT/'kru','emit-cfg-loops',src,lp]);check(p.returncode==0,p.stderr);check(len(v.verify(graph.read_bytes(),reg.read_bytes(),lp.read_bytes()))==1,'nested inner summary');COUNT['source_interactions']+=1
  for q,cond in enumerate(['i<18','18>i','i<=18','18>=i','i!=18']):
   iterations=7 if q in (2,3) else 6;result=affine(7,3,7,iterations,64);final=iterations*3
   code=f'fn main()->i32{{var x:u64=7;var i:i32=0;while {cond}{{x=x*3+7;i=i+3;}}if x=={result}{{if i=={final}{{ret 19;}}}}ret 7;}}'
   src,exe,graph,g=m.audited_case(d,'condition'+str(q),code,19,[b'']);COUNT['source_interactions']+=1
   lp=d/('condition'+str(q)+'.klop');p=run([ROOT/'kru','emit-cfg-loops',src,lp]);check(p.returncode==0,p.stderr)
   ps=v.verify(graph.read_bytes(),(d/('condition'+str(q)+'.reg.kreg')).read_bytes(),lp.read_bytes());check(bool(ps)==(q in (0,1)),'condition normalization/rejection')
  code='fn main()->i32{let a:i32=getc();var x:i32=7;var i:i32=0;if a>0{while i<17{x=x*3+7;i=i+3;}}if a>0{if x=='+str(affine(7,3,7,6,32))+'{putc(65);ret 19;}}else{if x==7{putc(66);ret 19;}}ret 7;}'
  m.audited_case(d,'conditional_loop',code,[(19,b'B'),(19,b'A')],[b'\0',b'\1']);COUNT['source_interactions']+=1
  # Dynamic stride/bound and decreasing or non-i32 induction remain
  # executable scalar programs, while deliberately refusing summarization.
  forms=[]
  a,b=affine(7,3,7,6,64),affine(7,3,7,3,64)
  forms.append(('dynamic_stride',f'fn main()->i32{{let a:i32=getc();var step:i32=3;if a>0{{step=7;}}var x:u64=7;var i:i32=0;while i<17{{x=x*3+7;i=i+step;}}if a>0{{if x=={b}{{ret 19;}}}}else{{if x=={a}{{ret 19;}}}}ret 7;}}',[b'\0',b'\1',b''],19))
  forms.append(('decreasing',f'fn main()->i32{{var x:u64=7;var i:i32=18;while i>0{{x=x*3+7;i=i-3;}}if x=={a}{{if i==0{{ret 19;}}}}ret 7;}}',[b''],19))
  for ty in ('u32','i64','u64'):
   forms.append(('counter_'+ty,f'fn main()->i32{{var x:u64=7;var i:{ty}=0;while i<17{{x=x*3+7;i=i+3;}}if x=={a}{{if i==18{{ret 19;}}}}ret 7;}}',[b''],19))
  code='fn main()->i32{let n:i32=getc();var x:u64=7;var i:i32=0;while i<n{x=x*3+7;i=i+3;}'
  for n in (-1,0,1,17,255):
   N=max((n+2)//3,0);x=affine(7,3,7,N,64);code+=f'if n=={n}{{if x=={x}{{if i=={N*3}{{ret 19;}}}}}}'
  code+='ret 7;}'
  forms.append(('dynamic_bound',code,[b'',b'\0',b'\1',b'\x11',b'\xff'],19))
  code=f'fn main()->i32{{let a:i32=getc();var x:u64=7;var i:i32=0;while i<17{{putc(65);if i==3{{if a>0{{putc(88);ret 19;}}}}x=x*3+7;i=i+3;}}if x=={a}{{ret 19;}}ret 7;}}'
  forms.append(('early_return_effect',code,[b'\0',b'\1'],[(19,b'AAAAAA'),(19,b'AAX')]))
  for name,code,inputs,want in forms:
   src,exe,graph,g=m.audited_case(d,name,code,want,inputs);lp=d/(name+'.klop');p=run([ROOT/'kru','emit-cfg-loops',src,lp]);check(p.returncode==0,p.stderr)
   check(v.verify(graph.read_bytes(),(d/(name+'.reg.kreg')).read_bytes(),lp.read_bytes())==[],(name,'unsupported induction summarized'));COUNT['source_interactions']+=1
  # Explicit unsupported-profile interactions must not silently use a
  # different compiler; unified-build is separately allowed and identified.
  forms=[('calls','fn f(x:i32)->i32{ret x+7;}fn main()->i32{ret f(12);}',19),
    ('fp','fn main()->i32{let x:f64=sqrt64(float64(144));if x==float64(12){ret 19;}ret 7;}',19),
    ('ownership','fn main()->i32{own x:buffer=buf(16);x[0]=19;{let v:buffer=subbuf(x,0,1);v[0]=23;}ret x[0];}',23),
    ('pair_recursion','struct P{x:u64,y:i32}fn f(n:i32)->P{if n==0{ret P{x:18446744073709551615,y:19};}ret f(n-1);}fn main()->i32{let p:=f(7);if p.x>0{ret p.y;}ret 7;}',19)]
  for name,code,want in forms:
   src=d/(name+'.kru');src.write_text(code)
   for mode in MODES:
    out=d/(name+'.'+mode);p=run([ROOT/'kru',mode,src,out])
    if name=='calls':
     check(p.returncode==0 and out.is_file(),(name,mode,'direct module missing'))
     if mode=='cfg-native':check(run([out]).returncode==want,(name,'direct call'))
     else:check(out.read_bytes().startswith(b'KSMD303!'),(name,mode,'module export'))
    else:
     check(p.returncode>0 and not out.exists(),(name,mode,'unsupported route fallback'));COUNT['unsupported_route_rejections']+=1
   out=d/(name+'.unified');p=run([ROOT/'kru','unified-build',src,out]);check(p.returncode==0,(name,p.stderr));check(run([out]).returncode==want,(name,'unified behavior'))
   if name=='pair_recursion':check(b'IR32 source route selected' in p.stderr,'pair provenance missing')
   COUNT['source_interactions']+=1
 print(json.dumps({'release':'R298','contracts':COUNT,'allocation_invariants':m.COUNTS,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
