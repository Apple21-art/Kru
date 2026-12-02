#!/usr/bin/env python3
"""Phased allocation: exact words, live inputs, RHS hazards and old formats.
Expected words come from Python integer operations, never emitted packets.
"""
from pathlib import Path
import importlib.util,json,random,shutil,struct,sys,tempfile,time
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r298'))
from loop_packets import Packet
spec=importlib.util.spec_from_file_location('alloc300',ROOT/'tests/r295/test_register_allocation.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
OLD=list((ROOT/'.kru-releases').glob('r299-*'));assert len(OLD)==1
V1=list((ROOT/'.kru-releases').glob('r295-*'));assert len(V1)==1
C={'programs':0,'executions':0,'oracle_bytes':0,'lhs_reuse_witnesses':0,'rhs_overlap_witnesses':0,'noncommuting_rhs_witnesses':0,'same_root_witnesses':0,'legacy_v1_reports':0,'legacy_v2_reports':0,'invalid_shift_executions':0,'downgrade_rejections':0,'conflict_mutations_rejected':0}

def program(tag,op,seed,keep,pressure,same=False):
 w=64 if tag in (2,3) else 32;mask=(1<<w)-1;p=Packet()
 live=[p.var() for _ in range(pressure)]
 for a in live:p.emit(43,a)
 select=p.var();p.emit(43,select);x=p.var(tag);p.jump('zero',select);p.const(seed[1],tag,x);p.jump('join');p.label('zero');p.const(seed[0],tag,x);p.label('join')
 y=x if same else p.var(tag)
 if not same:
  if op in (22,23,41,29,30,34):p.emit(26 if w==64 else 19,y,x,p.const(127,tag))
  else:p.emit(34 if w==64 else 41,y,x,p.const(1,tag))
 result=p.var(tag);p.emit(op,result,x,y)
 if keep:
  # Immediate variable comparison must not reuse a previous saved RHS.
  eq=p.var();p.emit(9,eq,result,x);p.emit(38,p.var(),eq)
 p.bytes(result)
 if keep:
  ok=p.var();p.jump('check_zero',select);p.emit(9,ok,x,p.const(seed[1],tag));p.jump('checked');p.label('check_zero');p.emit(9,ok,x,p.const(seed[0],tag));p.label('checked');p.emit(38,p.var(),ok)
 for a in live:
  byte=p.var();p.emit(19,byte,a,p.const(255));p.emit(38,p.var(),byte)
 p.emit(6,p.const(19));raw=p.finish()
 def oracle(data):
  inputs=list(data[:pressure]);inputs+=[-1]*(pressure-len(inputs));pick=(data[pressure] if len(data)>pressure else -1)!=0;xv=seed[pick]&mask;yv=xv if same else (xv&127 if op in (22,23,41,29,30,34) else xv>>1)
  if op in (22,23,41,29,30,34) and yv>=w:return 101,b''
  if op==2:z=xv+yv
  elif op==3:z=xv-yv
  elif op==4:z=xv*yv
  elif op in (19,26):z=xv&yv
  elif op in (20,27):z=xv^yv
  elif op in (21,28):z=xv|yv
  elif op in (22,29):z=xv<<yv
  elif op in (23,30):z=(xv if xv<1<<(w-1) else xv-(1<<w))>>yv
  else:z=xv>>yv
  return 19,(bytes([int((z&mask)==xv)]) if keep else b'')+(z&mask).to_bytes(w//8,'little')+(b'\1' if keep else b'')+bytes(a&255 for a in inputs)
 return raw,oracle

def case(d,name,raw,oracle,keep):
 src=d/(name+'.ir');src.write_bytes(raw);graph=d/(name+'.kssa');reg=d/(name+'.kreg')
 for cmd,out in [('emit-cfg-ssa',graph),('emit-cfg-alloc',reg)]:
  q=m.base.run([ROOT/'kru',cmd,src,out]);assert q.returncode==0,(name,q.stderr)
 g=m.base.parse_graph(graph.read_bytes());data=reg.read_bytes();assert struct.unpack_from('<I',data,8)[0]==3;m.verify(g,data)
 rows=[struct.unpack_from('<5I',data,44+20*i) for i in range(len(g[-1]))];root=lambda s:rows[s][0]
 for pc,(op,dst,a,b,imm) in enumerate(g[1]):
  if op not in (2,3,4,19,20,21,22,23,26,27,28,29,30,34,41):continue
  if rows[dst][1]>=253:continue
  da,aa,bb=rows[dst],rows[root(a)],rows[root(b)]
  if aa[1]<253 and da[1]==aa[1]:C['lhs_reuse_witnesses']+=1
  if aa[1]<253 and bb[1]<253 and root(a)==root(b) and da[1]==aa[1]:C['same_root_witnesses']+=1
  if bb[1]<253 and da[1]==bb[1] and root(a)!=root(b):
   C['rhs_overlap_witnesses']+=1
   if op in (3,22,23,29,30,34,41):C['noncommuting_rhs_witnesses']+=1
 inputs=[bytes(range(1,33))+b'\0',b'\0'*33,b'\xff'*33,b'']
 for mode in ('new','stack','old'):
  exe=d/(name+'.'+mode);cli=OLD[0]/'kru' if mode=='old' else ROOT/'kru';q=m.base.run([cli,'cfg-native',src,exe,*(['--stack-only'] if mode=='stack' else [])]);assert q.returncode==0,(name,mode,q.stderr)
  for inp in inputs:
   want=oracle(inp);q=m.base.run([exe],inp);assert (q.returncode,q.stdout)==want,(name,mode,inp.hex(),q.returncode,q.stdout.hex(),want)
   assert m.base.interpret(g,inp)==want,(name,'interpreter',inp.hex())
   C['executions']+=1;C['oracle_bytes']+=len(want[1]);C['invalid_shift_executions']+=want[0]==101
 # A v3 lifetime table cannot be presented as the older simultaneous model.
 if C['programs']%23==0:
  mutant=bytearray(data);struct.pack_into('<I',mutant,8,2)
  try:m.verify(g,mutant)
  except AssertionError:C['downgrade_rejections']+=1
  else:assert not any(row[3]%2 for row in rows if row[3]!=0xffffffff),'unrejected phased lifetime downgrade'
  oldreg=d/(name+'.old.kreg');q=m.base.run([OLD[0]/'kru','emit-cfg-alloc',src,oldreg]);assert q.returncode==0;m.verify(g,oldreg.read_bytes());C['legacy_v2_reports']+=1
  v1reg=d/(name+'.v1.kreg');q=m.base.run([V1[0]/'kru','emit-cfg-alloc',src,v1reg]);assert q.returncode==0 and struct.unpack_from('<I',v1reg.read_bytes(),8)[0]==1;m.verify(g,v1reg.read_bytes());C['legacy_v1_reports']+=1
  # Forge an overlapping pair to the same allocated register.
  pair=next(((i,j) for i,a in enumerate(rows) if a[0]==i and a[1]<253 for j,b in enumerate(rows) if j>i and b[0]==j and b[1]<253 and a[1]!=b[1] and max(a[3],b[3])<=min(a[4],b[4])),None)
  if pair:
   i,j=pair;mutant=bytearray(data);struct.pack_into('<I',mutant,44+j*20+4,rows[i][1])
   try:m.verify(g,mutant)
   except AssertionError:C['conflict_mutations_rejected']+=1
   else:raise AssertionError('forged interference accepted')
 C['programs']+=1

def main():
 t=time.perf_counter();rng=random.Random(300730)
 with tempfile.TemporaryDirectory(prefix='kru-r300-reuse-') as td:
  d=Path(td)
  for tag in (1,4,2,3):
   w=64 if tag in (2,3) else 32;mask=(1<<w)-1
   ops=[2,3,4,26 if w==64 else 19,27 if w==64 else 20,28 if w==64 else 21,29 if w==64 else 22,30 if w==64 else 23,34 if w==64 else 41]
   for op in ops:
    for j in range(12):
     shift=op in (22,23,41,29,30,34);k=[0,1,w-1,w,w+1,127][j%6]
     seeds=[(rng.getrandbits(w)&~127)|k,(mask&~127)|((k+1)%128)] if shift else [rng.getrandbits(w),mask]
     if not shift:seeds[0]&=~1
     same=j>=10;seeds=[0,w-1] if same and shift else seeds
     raw,oracle=program(tag,op,seeds,bool(j%2),[0,7,16][j%3],same)
     name=f't{tag}_op{op}_{j}'
     try:case(d,name,raw,oracle,bool(j%2))
     except Exception as e:
      saved=ROOT/'evidence/r300/failures'/name;saved.mkdir(parents=True,exist_ok=True)
      for p in d.glob(name+'.*'):shutil.copyfile(p,saved/p.name)
      (saved/'failure.json').write_text(json.dumps({'error':repr(e),'seeds':seeds,'op':op,'tag':tag},indent=2));raise
 assert C['lhs_reuse_witnesses'] and C['rhs_overlap_witnesses'] and C['noncommuting_rhs_witnesses'] and C['same_root_witnesses'] and C['invalid_shift_executions'] and C['conflict_mutations_rejected'],C
 print(json.dumps({'release':'R300','operand_reuse':C,'allocation_invariants':m.COUNTS,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
