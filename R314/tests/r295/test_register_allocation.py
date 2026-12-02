#!/usr/bin/env python3
"""Independent alias/CFG-liveness/interference verifier for physical locations.
Native interval tables are checked against independently computed live sets.
Stack-only and retained R294 binaries are executable differential references.
"""
from pathlib import Path
import importlib.util,json,random,struct,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('cfg294',ROOT/'tests/r294/test_cfg_ssa.py');base=importlib.util.module_from_spec(spec);spec.loader.exec_module(base)
COUNTS={'allocation_reports':0,'assertions':0,'register_assignments':0,'spilled_intervals':0,'max_live_values':0,'spill_slots_reused':0,'stack_only_executions':0,'r294_executions':0}

def check(c,m='allocation assertion'):
 COUNTS['assertions']+=1
 if not c:raise AssertionError(m)

def verify(g,data,stack=False):
 magic,ver,S,budget,homes,assigned,spilled,frame,B,N=struct.unpack_from('<8s9I',data)
 check(magic==b'KREG295!' and ver in (1,2,3))
 check(len(data)==44+(S+1)*20)
 check(budget==(0 if stack else 8))
 rows=[struct.unpack_from('<5I',data,44+i*20) for i in range(S+1)]
 blocks,inst,phi,outs,tags,stag=g
 check((B,N,S)==(len(blocks),len(inst),len(stag)-1))
 root=lambda s:rows[s][0]
 reach={i for i,b in enumerate(blocks) if b[4]}
 preds={i:set() for i in reach}
 for i in reach:
  for s in blocks[i][2:4]:
   if s!=0xffffffff:preds[s].add(i)
 for s,row in enumerate(rows):
  r,reg,home,start,end=row
  check(r<=S and root(r)==r,('alias forest',s,row))
  if stag[s]:check(stag[s]==stag[r],('alias type',s,r))
 # Independently prove literals/folded pure values by abstract evaluation.
 constants={}
 while True:
  changed=False
  for op,d,a,b,imm in inst:
   if not d or root(d)!=d or d in constants:continue
   w=64 if stag[d] in (2,3) else 32;mask=(1<<w)-1
   if op==1:z=imm if w==32 or imm<2**31 else imm-2**32
   elif op==25:z=imm<<32
   elif a and b and root(a) in constants and root(b) in constants:
    x,y=constants[root(a)],constants[root(b)]
    if op==2:z=x+y
    elif op==3:z=x-y
    elif op==4:z=x*y
    elif op in (19,26):z=x&y
    elif op in (20,27):z=x^y
    elif op in (21,28):z=x|y
    elif op in (9,14):z=int(x==y)
    elif op in (12,24):
     sw=32 if op==12 else 64
     signed=lambda n:n if n<2**(sw-1) else n-2**sw
     z=int(signed(x)<signed(y))
    elif op in (33,37):z=int(x<y)
    elif op in (22,23,41,29,30,34):
     if y>=w:continue
     if op in (22,29):z=x<<y
     elif op in (23,30):z=(x if x<2**(w-1) else x-2**w)>>y
     else:z=x>>y
    else:continue
   else:continue
   constants[d]=z&mask;changed=True
  if not changed:break
 uses={}
 for i in reach:
  for pc in range(blocks[i][0],blocks[i][1]):
   op,d,a,b,imm=inst[pc]
   if op!=11:
    for q in (a,b):
     if q:uses[root(q)]=uses.get(root(q),0)+1
  for dest in blocks[i][2:4]:
   if dest==0xffffffff:continue
   for v,ph in enumerate(phi[dest]):
    if ph and root(ph)==ph:
     q=root(outs[i][v]);uses[q]=uses.get(q,0)+1
 flags=set()
 for i in reach:
  for pc in range(blocks[i][0],blocks[i][1]-1):
   op,d,a,b,imm=inst[pc];n=inst[pc+1]
   if op in (9,14,12,24,33,37) and d not in constants and uses.get(d)==1 and n[0]==8 and root(n[2])==d:flags.add(d)
 # Independently admit same-block EQ(predicate,0/1) chains.
 owner={pc:i for i in reach for pc in range(blocks[i][0],blocks[i][1])}
 for pc in sorted(owner,reverse=True):
  op,d,a,b,imm=inst[pc]
  if d not in flags or op not in (9,14):continue
  x,y=root(a),root(b)
  if y not in constants:x,y=y,x
  if y not in constants or constants[y] not in (0,1) or uses.get(x)!=1 or not x:continue
  previous=x-1
  if previous>=pc or owner.get(previous)!=owner[pc] or inst[previous][0] not in (9,14,12,24,33,37):continue
  if all(inst[j][0]==11 or inst[j][1] in constants for j in range(previous+1,pc)):flags.add(x)
 ignored={i for i,row in enumerate(rows) if row[1] in (253,254)}
 if ver==1:check(not ignored)
 for q in ignored:
  check(root(q)==q and (q in constants if rows[q][1]==254 else q in flags),('unproven elision',q,rows[q]))
 pdefs={i:{p for p in phi[i] if p and root(p)==p} for i in reach}
 for i in reach:
  for pc in range(blocks[i][0],blocks[i][1]):
   op,d,a,b,imm=inst[pc]
   if d:check(root(d)==(root(a) if op==11 else d),('definition alias',pc,op,d,a))
  for v,p in enumerate(phi[i]):
   if p and root(p)!=p:
    check(all(root(outs[q][v])==root(p) for q in preds[i]),('PHI alias',i,v,p))
 lin={i:set() for i in reach}
 def out_live(i):
  live=set()
  for s in blocks[i][2:4]:
   if s==0xffffffff:continue
   live.update(lin[s])
   live.update(root(outs[i][v]) for v,p in enumerate(phi[s]) if p and root(p)==p)
  return live
 while True:
  changed=False
  for i in sorted(reach,reverse=True):
   live=out_live(i)
   for pc in reversed(range(blocks[i][0],blocks[i][1])):
    op,d,a,b,imm=inst[pc]
    if op==11:continue
    if d:live.discard(root(d))
    live.update(root(s) for s in (a,b) if s)
   live-=pdefs[i]
   if live!=lin[i]:lin[i]=live;changed=True
  if not changed:break
 expected={}
 def touch(s,pos):
  if s in ignored:return
  check(s and root(s)==s,('non-root live',s))
  lo,hi=expected.get(s,(pos,pos));expected[s]=(min(lo,pos),max(hi,pos))
 def clique(values,label):
  COUNTS['max_live_values']=max(COUNTS['max_live_values'],len(values-ignored))
  regs={}
  for s in values:
   if s in ignored:continue
   r,reg,home,start,end=rows[s]
   check((reg!=255) != (home!=0),('no/dual location',label,s,rows[s]))
   if reg!=255:
    check(reg not in regs,('register conflict',label,s,regs.get(reg),reg))
    regs[reg]=s
 for i in reach:
  entry=lin[i]|pdefs[i];clique(entry,('entry',i))
  for s in entry:touch(s,2*blocks[i][0]+1)
  live=out_live(i);clique(live,('exit',i))
  for s in live:touch(s,2*blocks[i][1]+1)
  for pc in reversed(range(blocks[i][0],blocks[i][1])):
   op,d,a,b,imm=inst[pc]
   if op==11:continue
   if d:touch(root(d),2*pc+2)
   for s in (a,b):
    if s:touch(root(s),2*pc+(1 if ver==3 else 2))
   clique(live|({root(d)} if d else set()),('after',i,pc))
   if d:live.discard(root(d))
   live.update(root(s) for s in (a,b) if s)
   clique(live,('before',i,pc))
 regs={};stackhomes={};nr=ns=0
 for s,row in enumerate(rows):
  r,reg,home,start,end=row
  if s in ignored:
   check(start==0xffffffff and end==0 and home==0,('elided location',s,row));continue
  if s not in expected:
   check(start==0xffffffff and end==0 and reg==255 and home==0,('unused location',s,row))
   continue
  check((start,end)==expected[s],('incorrect lifetime',s,row,expected[s]))
  if reg!=255:
   check(reg in {3,5,8,9,10,13,14,15} and not stack,('clobbered register',s,reg))
   regs.setdefault(reg,[]).append((start,end,s));nr+=1
  else:
   check(1<=home<=homes,('spill home',s,home));stackhomes.setdefault(home,[]).append((start,end,s));ns+=1
 for reg,intervals in list(regs.items())+[(f'spill{h}',xs) for h,xs in stackhomes.items()]:
  ordered=sorted(intervals)
  for left,right in zip(ordered,ordered[1:]):check(left[1]<right[0],('interval conflict',reg,left,right))
 check((nr,ns)==(assigned,spilled))
 check(homes==len(stackhomes) and frame==((homes+2)*8+15)&~15)
 COUNTS['spill_slots_reused']+=ns-homes
 COUNTS['allocation_reports']+=1;COUNTS['register_assignments']+=nr;COUNTS['spilled_intervals']+=ns
 return {'assigned':nr,'spilled':ns,'frame':frame}

original_case=base.case
old_generations=list((ROOT/'.kru-releases').glob('r294-*'));check(len(old_generations)==1,'retained R294 generation')
OLD=old_generations[0]/'kru'

def audited_case(d,name,code,want,inputs=(b'',),raw=False,legacy=True):
 result=original_case(d,name,code,want,inputs,raw,legacy)
 src,new,graph,g=result
 for stack in [False,True]:
  report=d/(name+('.stack.kreg' if stack else '.reg.kreg'))
  args=[base.CLI,'emit-cfg-alloc',src,report]+(['--stack-only'] if stack else [])
  p=base.run(args);check(p.returncode==0,(name,p.stderr));check(report.stat().st_mode&0o111==0,'executable allocation data');verify(g,report.read_bytes(),stack)
 stackexe=d/(name+'.stack.elf');p=base.run([base.CLI,'cfg-native',src,stackexe,'--stack-only']);check(p.returncode==0,p.stderr)
 oldexe=d/(name+'.r294.elf');p=base.run([OLD,'cfg-native',src,oldexe]);check(p.returncode==0,p.stderr)
 wants=want if isinstance(want,list) else [want]*len(inputs)
 for data,w in zip(inputs,wants):
  expected=(w,b'') if isinstance(w,int) else w
  for exe,label in [(stackexe,'stack_only_executions'),(oldexe,'r294_executions')]:
   p=base.run([exe],data);check((p.returncode,p.stdout)==expected,(name,label,p.returncode,p.stdout,expected));COUNTS[label]+=1
 return result

base.case=audited_case

def main():
 t=time.perf_counter();base.main()
 with tempfile.TemporaryDirectory(prefix='kru-r295-pressure-') as td:
  d=Path(td)
  for n in [8,9,12,20,24]:
   decl=''.join(f'let a{i}:i32=getc();' for i in range(n));summ='+'.join(f'a{i}' for i in range(n));writes=''.join(f'putc(a{i}+64);' for i in range(n))
   code='fn main()->i32{'+decl+'var s:i32=0;for i in 0..3{if i<2{s=s+('+summ+');}else{s=s-a0;}}'+writes+'ret s;}'
   expected=((n*(n+1)-1)%256,bytes(65+i for i in range(n)))
   audited_case(d,f'pressure{n}',code,expected,inputs=[bytes(i+1 for i in range(n))])
  # Long-lived 64-bit high bits survive GPRs, spills and branch PHIs.
  n=12;values=[4294967296+i for i in range(n)];total=sum(values)*3
  decl=''.join(f'let a{i}:u64={v};' for i,v in enumerate(values));summ='+'.join(f'a{i}' for i in range(n))
  code='fn main()->i32{'+decl+'var s:u64=0;for i in 0..3{s=s+('+summ+');}if s=='+str(total)+'{putc(65);ret 19;}putc(66);ret 7;}'
  audited_case(d,'pressure64',code,(19,b'A'))
  # Loop-carried rotation cycles force simultaneous PHIs across registers
  # AND stack spill homes, rather than just a straight-line pressure test.
  for n in [3,9,12]:
   rs=[(1,i,0,0,i+1) for i in range(n)]
   counter,limit,one,cond,tmp,lit,out=n,n+1,n+2,n+3,n+4,n+5,n+6
   rs += [(1,counter,0,0,0),(1,limit,0,0,7),(1,one,0,0,1)]
   head=len(rs);rs += [(12,cond,counter,limit,0),(8,0,cond,0,0)];branch=head+1
   rs += [(11,tmp,0,0,0)] + [(11,i,i+1,0,0) for i in range(n-1)] + [(11,n-1,tmp,0,0),(2,counter,counter,one,0),(7,0,0,0,head)]
   rs[branch]=(8,0,cond,0,len(rs))
   for i in range(n):rs += [(1,lit,0,0,64),(2,out,i,lit,0),(38,out,out,0,0)]
   rs += [(6,counter,0,0,0)]
   expected=(7,bytes(65+(i+7)%n for i in range(n)))
   audited_case(d,f'rotation{n}',base.ir_packet(rs,[1]*(n+7)),expected,raw=True,legacy=False)
  # Malformed and valid mutations exercise allocator termination/locations.
  rng=random.Random(295732);packet=base.ir_packet(rs,[1]*(n+7));accepted=rejected=0
  for i in range(1200):
   data=bytearray(packet)
   for _ in range(1+rng.randrange(3)):
    j=rng.randrange(len(data));data[j]^=1<<rng.randrange(8)
   src=d/'mutant.ir';src.write_bytes(data);report=d/'mutant.kreg';report.unlink(missing_ok=True)
   q=base.run([base.CLI,'emit-cfg-alloc',src,report],timeout=3)
   check(q.returncode>=0,('allocator crash',i,q.returncode))
   if q.returncode:
    rejected+=1;check(not report.exists(),'partial allocation report')
   else:
    accepted+=1;graph=d/'mutant.kssa';graph.unlink(missing_ok=True)
    q=base.run([base.CLI,'emit-cfg-ssa',src,graph]);check(q.returncode==0,q.stderr)
    verify(base.parse_graph(graph.read_bytes()),report.read_bytes())
  COUNTS['mutation_accepts']=accepted;COUNTS['mutation_rejects']=rejected
 check(COUNTS['max_live_values']>8,'no genuine register pressure')
 check(COUNTS['register_assignments']>0 and COUNTS['spilled_intervals']>0,'allocation/spilling not exercised')
 print(json.dumps({'release':'R295','counts':COUNTS,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
