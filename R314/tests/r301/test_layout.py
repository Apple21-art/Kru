#!/usr/bin/env python3
"""Physical layout: actual permutation, semantic paths and frozen packet parity.
Test-only permutation reporting is absent from the production backend.
"""
from pathlib import Path
import importlib.util,json,os,random,shutil,struct,subprocess,sys,tempfile,time
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r298'))
from loop_packets import Packet
sp=importlib.util.spec_from_file_location('proof301',ROOT/'tools/verification/verify_loop_summaries298.py');v=importlib.util.module_from_spec(sp);sp.loader.exec_module(v);m=v.allocation
OLD=list((ROOT/'.kru-releases').glob('r300-*'));assert len(OLD)==1
C={'programs':0,'executions':0,'exact_bytes':0,'permutations':0,'rotated_headers':0,'unchanged_ssa_alloc_loop_packets':0,'profile_elf_parity':0,'header_effect_programs':0,'header_trap_programs':0,'backward_exit_programs':0,'source_compositions':0,'guard_derived_rotation_controls':0,'accumulator_branch_decline_controls':0,'multiple_entry_cycle_programs':0,'record_boundary_controls':0}

def packet(tag,n,shape,pressure,exit_first=False,guard='lt'):
 p=Packet();w=64 if tag in (2,3) else 32;mask=(1<<w)-1;live=[p.var() for _ in range(pressure)]
 for r in live:p.emit(43,r)
 pick=p.var();p.emit(43,pick);x=p.var(tag);p.jump('seed0',pick);p.const(mask,tag,x);p.jump('pre');p.label('seed0');p.const(0x12345678,tag,x);p.label('pre')
 itag=4 if guard=='ult' else 1
 iv=p.const(0,itag);bound=p.const(n,itag);one=p.const(1,itag);zero=p.const(0);pred=p.var();out=p.var();tmp=p.var(tag);tmp2=p.var(tag);eq=p.var();mul=p.const(33,tag);sh=p.const(7,tag);xo=p.const(0x1234567,tag)
 p.jump('head')
 def finish():
  p.label('exit');p.bytes(x);p.bytes(iv)
  for r in live:p.emit(19,eq,r,p.const(255));p.emit(38,out,eq)
  p.emit(6,p.const(19))
 if exit_first:finish()
 p.label('head')
 if shape in ('effect','trap'):
  p.emit(38,out,p.const(72))
  if shape=='effect':p.emit(43,eq);p.emit(19,eq,eq,p.const(255));p.emit(38,out,eq)
  else:p.emit(22,tmp2,p.const(1,tag),p.const(w,tag)) if w==32 else p.emit(29,tmp2,p.const(1,tag),p.const(w,tag))
 if guard=='lt':p.emit(12,pred,iv,bound)
 elif guard=='ult':p.emit(37,pred,iv,bound)
 elif guard=='ne':p.emit(9,pred,iv,bound);p.emit(20,pred,pred,one)
 elif guard=='eq':p.emit(9,pred,iv,bound) # only true when initial n==0
 p.jump('exit',pred)
 if shape in ('diamond','counter_diamond'):
  if shape=='diamond':p.emit(26 if w==64 else 19,tmp,x,p.const(1,tag));p.emit(9,eq,tmp,p.const(0,tag))
  else:p.emit(12,eq,iv,p.const(3))
  p.jump('odd',eq)
  p.emit(4,x,x,mul);p.jump('latch');p.label('odd');p.emit(27 if w==64 else 20,x,x,xo);p.label('latch')
 else:
  p.emit(34 if w==64 else 41,tmp,x,sh);p.emit(27 if w==64 else 20,tmp,x,tmp);p.emit(4,x,tmp,mul)
 p.emit(2,iv,iv,one);p.jump('head')
 if not exit_first:finish()
 else:p.emit(6,p.const(7))
 raw=p.finish()
 def expected(data):
  r=list(data[:pressure]);r+=[-1]*(pressure-len(r));cursor=pressure;pick=data[cursor] if len(data)>cursor else -1;cursor+=1;xv=(mask if pick!=0 else 0x12345678)&mask;i=0;stdout=bytearray()
  while True:
   if shape in ('effect','trap'):
    stdout.append(72)
    if shape=='trap':return 101,bytes(stdout)
    stdout.append(data[cursor] if len(data)>cursor else 255);cursor+=1
   cond=i<n if guard=='lt' else (i&0xffffffff)<n if guard=='ult' else i!=n if guard=='ne' else i==n
   if not cond:break
   if shape in ('diamond','counter_diamond'):xv=(xv*33 if (xv&1==0 if shape=='diamond' else i<3) else xv^0x1234567)&mask
   else:xv=((xv^(xv>>7))*33)&mask
   i+=1
   if i>100:raise AssertionError('unbounded test oracle')
  return 19,bytes(stdout)+xv.to_bytes(w//8,'little')+i.to_bytes(4,'little')+bytes(a&255 for a in r)
 return raw,expected

def build_profile(d):
 obj=d/'profile.o';exe=d/'profile';flags=['C301_TEST_LAYOUT_REPORT=1','KRU_MAX_FUNCTIONS=4096','KRU_MAX_INPUT_MIB=4','KRU_MAX_OUTPUT_MIB=8','KRU_MAX_STRING_BYTES=32778','KRU_MAX_LOCALS=4096','KRU_SSA_BUDGET_KIB=16384','KRU_SSA_NODES=131072','KRU_SSA_EDGES=524288']
 for args in [['as','--64',*[x for f in flags for x in ('--defsym',f)],'-I',ROOT,'-o',obj,ROOT/'compiler/machine/wide179.S'],['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',exe,obj]]:
  p=m.base.run(args);assert p.returncode==0,p.stderr
 return exe

def _case(d,name,code,oracle,profile,raw=True):
 src=d/(name+'.kru');src.write_bytes(code) if raw else src.write_text(code);blobs=[]
 for cmd in ('emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
  out=d/(name+cmd);p=m.base.run([ROOT/'kru',cmd,src,out]);assert p.returncode==0 and p.stdout==b'',(name,cmd,p.stderr,p.stdout);blobs.append(out.read_bytes())
  old=d/(name+cmd+'.old');p=m.base.run([OLD[0]/'kru',cmd,src,old]);assert p.returncode==0 and old.read_bytes()==blobs[-1],(name,cmd,'audit changed');C['unchanged_ssa_alloc_loop_packets']+=1
 plans=v.verify(*blobs);g=m.base.parse_graph(blobs[0]);b=g[0];exe=d/(name+'.native');p=m.base.run([ROOT/'kru','cfg-native',src,exe]);assert p.returncode==0 and p.stdout==b'',(p.stderr,p.stdout)
 prof=d/(name+'.profile');p=m.base.run([profile,src,prof,'--cfg-native']);assert p.returncode==0 and len(p.stdout)==4*len(b),(name,p.stderr,p.stdout)
 (d/(name+'.order')).write_bytes(p.stdout)
 order=struct.unpack('<'+'I'*len(b),p.stdout);assert order[0]==0 and sorted(order)==list(range(len(b))),(name,'not a permutation',order)
 assert prof.read_bytes()==exe.read_bytes(),(name,'instrumented output differs');C['profile_elf_parity']+=1;C['permutations']+=1
 summarized={p['header'] for p in plans};pos={q:i for i,q in enumerate(order)}
 for h,block in enumerate(b):
  if h in summarized:continue
  if h and block[4] and block[2]==h+1 and h+1<block[3]<len(b):
   latch=block[3]-1
   if b[latch][4] and b[latch][2:4]==(h,0xffffffff) and pos[h]>pos[latch]:C['rotated_headers']+=1
 inputs=[b'\0'*33,bytes(range(1,34)),b'\xff'*33,b'']
 for mode in ('native','stack','old'):
  out=exe if mode=='native' else d/(name+'.'+mode)
  if mode!='native':
   p=m.base.run([OLD[0]/'kru' if mode=='old' else ROOT/'kru','cfg-native',src,out,*(['--stack-only'] if mode=='stack' else [])]);assert p.returncode==0,p.stderr
  for inp in inputs:
   want=oracle(inp);assert m.base.interpret(g,inp)==want,(name,'SSA oracle')
   p=m.base.run([out],inp);assert (p.returncode,p.stdout)==want,(name,mode,inp.hex(),p.returncode,p.stdout.hex(),want);C['executions']+=1;C['exact_bytes']+=len(want[1])
 C['programs']+=1
 return order,g

def case(d,name,code,oracle,profile,raw=True):
 try:return _case(d,name,code,oracle,profile,raw)
 except Exception as e:
  saved=ROOT/'evidence/r301/failures'/name;saved.mkdir(parents=True,exist_ok=True)
  for p in d.glob(name+'*'):shutil.copyfile(p,saved/p.name)
  (saved/'failure.json').write_text(json.dumps({'error':repr(e)},indent=2));raise

def multi_entry(tag,n):
 p=Packet();w=64 if tag in (2,3) else 32;mask=(1<<w)-1
 pick=p.var();p.emit(43,pick);x=p.const(7,tag);i=p.const(0);one=p.const(1);bound=p.const(n);cmp=p.var();tmp=p.var(tag);out=p.var();shift=p.const(7,tag);mult=p.const(33,tag)
 p.jump('body',pick);p.label('head');p.emit(38,out,p.const(72));p.emit(12,cmp,i,bound);p.jump('exit',cmp)
 p.label('body');p.emit(38,out,p.const(66));p.emit(34 if w==64 else 41,tmp,x,shift);p.emit(27 if w==64 else 20,tmp,x,tmp);p.emit(4,x,tmp,mult);p.emit(2,i,i,one);p.jump('latch');p.label('latch');p.jump('head')
 p.label('exit');p.bytes(x);p.bytes(i);p.emit(6,p.const(19))
 def oracle(data):
  body_first=(data[0] if data else -1)==0;xv=7;iv=0;obs=bytearray()
  while True:
   if not body_first:
    obs.append(72)
    if iv>=n:break
   body_first=False;obs.append(66);xv=((xv^(xv>>7))*33)&mask;iv+=1
  return 19,bytes(obs)+xv.to_bytes(w//8,'little')+iv.to_bytes(4,'little')
 return p.finish(),oracle

def deep_guard(target):
 def build(extra):
  p=Packet();x=p.const(0x71234567);iv=p.const(0);bound=p.const(1);one=p.const(1);zero=p.const(0);three=p.const(3);mul=p.const(33);cmp=p.var();chain=p.var()
  p.jump('head');p.label('head');p.emit(12,cmp,iv,bound);p.jump('exit',cmp)
  p.emit(2,chain,iv,zero)
  for _ in range(extra):p.emit(2,chain,chain,zero)
  p.emit(12,cmp,chain,three);p.jump('other',cmp);p.emit(4,x,x,mul);p.jump('latch');p.label('other');p.emit(20,x,x,mul)
  p.label('latch');p.emit(2,iv,iv,one);p.jump('head');p.label('exit');expect=p.const((0x71234567*33)&0xffffffff);p.emit(9,cmp,x,expect);p.jump('bad',cmp);p.emit(6,p.const(19));p.label('bad');p.emit(6,p.const(7));return p
 extra=target-len(build(0).records);p=build(extra);assert len(p.records)==target;return p.finish()

def main():
 t=time.perf_counter()
 with tempfile.TemporaryDirectory(prefix='kru-r301-layout-') as td:
  d=Path(td);profile=build_profile(d)
  for tag in (1,4,2,3):
   for shape in ('simple','diamond','counter_diamond','effect','trap'):
    for j,n in enumerate((0,1,2,9,17)):
     for backwards in (False,True):
      name=f't{tag}_{shape}_{n}_{int(backwards)}';raw,oracle=packet(tag,n,shape,[0,7,16][j%3],backwards)
      try:
       order,g=case(d,name,raw,oracle,profile)
       if shape=='diamond':assert order==tuple(range(len(g[0]))),'accumulator branch rotation';C['accumulator_branch_decline_controls']+=1
       if shape=='counter_diamond' and not backwards:assert order!=tuple(range(len(g[0]))),'guard-derived rotation declined';C['guard_derived_rotation_controls']+=1
      except Exception as e:
       saved=ROOT/'evidence/r301/failures'/name;saved.mkdir(parents=True,exist_ok=True)
       for p in d.glob(name+'*'):shutil.copyfile(p,saved/p.name)
       (saved/'failure.json').write_text(json.dumps({'error':repr(e)},indent=2));raise
      C['header_effect_programs']+=shape=='effect';C['header_trap_programs']+=shape=='trap';C['backward_exit_programs']+=backwards
   for guard,n in [('ult',17),('ne',17),('eq',0),('eq',1)]:
    raw,oracle=packet(tag,n,'simple',7,False,guard);case(d,f'guard{tag}_{guard}_{n}',raw,oracle,profile)
  # Source nesting/effects and a materialized condition chain.
  for ty in ('i32','u32','i64','u64'):
   code=f'fn main()->i32{{var x:{ty}=7;for i in 0..7{{for j in 0..9{{if (x&1)==0{{x=x*33+1;}}else{{x=x^7;}}}}}}if x==5{{ret 19;}}ret 7;}}'
   x=7;mask=(1<<(64 if '64' in ty else 32))-1
   for _ in range(63):x=((x*33+1) if x&1==0 else x^7)&mask
   bits=64 if '64' in ty else 32
   literal=x-(1<<bits) if ty[0]=='i' and x>=1<<(bits-1) else x
   code=code.replace('x==5',f'x=={literal}')
   case(d,'nested_'+ty,code,lambda inp:(19,b''),profile,False);C['source_compositions']+=1
  for tag in (1,4,2,3):
   for n in (0,1,7):
    raw,oracle=multi_entry(tag,n);case(d,f'multi{tag}_{n}',raw,oracle,profile);C['multiple_entry_cycle_programs']+=1
  case(d,'deep1024',deep_guard(1024),lambda inp:(19,b''),profile);C['record_boundary_controls']+=1
  src=d/'deep1025.ir';src.write_bytes(deep_guard(1025))
  for mode in ('cfg-native','emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
   out=d/('rejected-'+mode);p=m.base.run([ROOT/'kru',mode,src,out]);assert p.returncode>0 and not out.exists(),('oversize accepted',mode)
  out=d/'rejected-profile';p=m.base.run([profile,src,out,'--cfg-native']);assert p.returncode>0 and p.stdout==b'' and not out.exists(),'invalid profile input produced layout/output'
  C['record_boundary_controls']+=1
 assert C['rotated_headers']>0,C
 print(json.dumps({'release':'R301','layout':C,'allocation_invariants':m.COUNTS,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
