#!/usr/bin/env python3
"""Independent modular products, family selection, encoding and scratch safety."""
from pathlib import Path
import importlib.util,json,random,shutil,struct,sys,tempfile,time
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r298'))
from loop_packets import Packet
s=importlib.util.spec_from_file_location('proof302',ROOT/'tools/verification/verify_loop_summaries298.py');v=importlib.util.module_from_spec(s);s.loader.exec_module(v);m=v.allocation
OLD=list((ROOT/'.kru-releases').glob('r301-*'));assert len(OLD)==1
C={'programs':0,'executions':0,'oracle_bytes':0,'packet_parity_controls':0,'profile_elf_parity':0,'stack_profile_controls':0,'gnu_encoding_controls':0,'primary_decisions':0,'selection_families':{},'target_registers':[],'source_effect_trap_controls':0,'record_capacity_controls':0}
TARGETS=set()
ENCODINGS={}
ENCODING_CONTEXTS=set()
SHIFT_CONTEXTS=set()
REG64={0:'rax',3:'rbx',5:'rbp',8:'r8',9:'r9',10:'r10',13:'r13',14:'r14',15:'r15'}
REG32={0:'eax',3:'ebx',5:'ebp',8:'r8d',9:'r9d',10:'r10d',13:'r13d',14:'r14d',15:'r15d'}

def choice(c,w):
 """Enumerate algebraic families, independently of native bit tests."""
 mask=(1<<w)-1;c&=mask
 if c==0:return 1,0
 if c==1:return 2,0
 if c==mask:return 3,0
 for k in range(1,w):
  if c==1<<k:return 4,k
 if c in (3,5,9):return 5,{3:1,5:2,9:3}[c]
 if w==64 and c>0xffffffff:
  for k in range(1,w):
   if c==(1<<k)+1:return 6,k
  for k in range(1,w):
   if c==(1<<k)-1:return 7,k
 for k in range(8,w):
  if c==(-(1<<k))&mask:return 8,k
 return 0,0

def packet(tag,c,pressure=0,keep=False,commute=False,seed=0x123456789abcdef):
 p=Packet();w=64 if tag in (2,3) else 32;mask=(1<<w)-1
 live=[p.var() for _ in range(pressure)]
 for a in live:p.emit(43,a)
 pick=p.var();p.emit(43,pick);x=p.var(tag);seeds=[seed&mask,mask]
 p.jump('zero',pick);p.const(seeds[1],tag,x);p.jump('join');p.label('zero');p.const(seeds[0],tag,x);p.label('join')
 k=p.const(c,tag);z=p.var(tag);pc=len(p.records);p.emit(4,z,k if commute else x,x if commute else k)
 # Immediate variable comparisons expose stale scratch/condition state.
 eq=p.var()
 if keep:p.emit(9,eq,z,x);p.emit(38,p.var(),eq)
 p.bytes(z)
 if keep:
  p.jump('check0',pick);p.emit(9,eq,x,p.const(seeds[1],tag));p.jump('checked');p.label('check0');p.emit(9,eq,x,p.const(seeds[0],tag));p.label('checked');p.emit(38,p.var(),eq)
 for a in live:
  byte=p.var();p.emit(19,byte,a,p.const(255));p.emit(38,p.var(),byte)
 p.emit(6,p.const(19))
 def oracle(data):
  inputs=list(data[:pressure]);inputs+=[-1]*(pressure-len(inputs));pick=(data[pressure] if len(data)>pressure else -1)!=0;xv=seeds[pick];value=(xv*c)&mask
  return 19,(bytes([int(value==xv)]) if keep else b'')+value.to_bytes(w//8,'little')+(b'\1' if keep else b'')+bytes(a&255 for a in inputs)
 return p.finish(),oracle,pc

def profile(d):
 exe=d/'profile';obj=d/'profile.o';flags=['C302_TEST_PLAN_REPORT=1','KRU_MAX_FUNCTIONS=4096','KRU_MAX_INPUT_MIB=4','KRU_MAX_OUTPUT_MIB=8','KRU_MAX_STRING_BYTES=32778','KRU_MAX_LOCALS=4096','KRU_SSA_BUDGET_KIB=16384','KRU_SSA_NODES=131072','KRU_SSA_EDGES=524288']
 for args in [['as','--64',*[x for f in flags for x in ('--defsym',f)],'-I',ROOT,'-o',obj,ROOT/'compiler/machine/wide179.S'],['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',exe,obj]]:
  q=m.base.run(args);assert q.returncode==0,q.stderr
 return exe

def gnu_encoding(d,tag,c,target):
 w=64 if tag in (2,3) else 32;mask=(1<<w)-1;c&=mask;kind,k=choice(c,w);key=(w,c,target)
 if key in ENCODINGS:return ENCODINGS[key]
 r64=REG64[target];r=r64 if w==64 else REG32[target];tmp='rcx' if w==64 else 'ecx'
 if kind==0:
  signed=c-(1<<w) if c>=1<<(w-1) else c
  if w==32 or -(1<<31)<=signed<(1<<31):ops=[f'imul {r}, {r}, {signed}']
  else:ops=[f'mov ecx, {c}' if c<=0xffffffff else f'movabs rcx, {c}',f'imul {r}, rcx']
 elif kind==1:ops=[f'xor {REG32[target]}, {REG32[target]}']
 elif kind==2:ops=[] if w==64 else [f'mov {r}, {r}']
 elif kind==3:ops=[f'neg {r}']
 elif kind==4:ops=[f'add {r}, {r}' if k==1 else f'shl {r}, {k}']
 elif kind==5:ops=[f'lea {r}, [{r64}+{r64}*{1<<k}]']
 elif kind in (6,7):ops=[f'mov {tmp}, {r}',f'shl {r}, {k}',f'{"add" if kind==6 else "sub"} {r}, {tmp}']
 else:ops=[f'shl {r}, {k}',f'neg {r}']
 src=d/'encoding.S';obj=d/'encoding.o';binary=d/'encoding.bin';src.write_text('.intel_syntax noprefix\n.text\n'+'\n'.join(ops)+'\n')
 for args in (['as','--64','-o',obj,src],['objcopy','-O','binary','-j','.text',obj,binary]):
  q=m.base.run(args);assert q.returncode==0,(ops,q.stderr)
 ENCODINGS[key]=binary.read_bytes();return ENCODINGS[key]

def check_encoding(d,tag,c,row,image):
 w=64 if tag in (2,3) else 32;ENCODING_CONTEXTS.add((w,row[3],row[2]));SHIFT_CONTEXTS.add((w,row[3],row[5]))
 expected=gnu_encoding(d,tag,c,row[2]);off=row[6];assert 256<=off<=len(image)
 assert image[off:off+len(expected)]==expected,('GNU encoding mismatch',row,expected.hex(),image[off:off+len(expected)].hex())
 if not expected:
  # Identity64 emits no multiply; a following store/consumer starts here.
  target=row[2];rex=0x48|(5 if target>=8 else 0);modrm=0xc0|((target&7)<<3)|(target&7);assert image[off:off+4]!=bytes([rex,0x6b,modrm,1]),'identity kept IMUL'
 C['gnu_encoding_controls']+=1

def _case(d,name,tag,c,raw,oracle,pc,prof):
 src=d/(name+'.ir');src.write_bytes(raw);blobs=[]
 for mode in ('emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
  out=d/(name+mode);q=m.base.run([ROOT/'kru',mode,src,out]);assert q.returncode==0 and q.stdout==b'',(name,mode,q.stderr);blobs.append(out.read_bytes())
  old=d/(name+mode+'.old');q=m.base.run([OLD[0]/'kru',mode,src,old]);assert q.returncode==0 and old.read_bytes()==blobs[-1],(name,mode,'frozen audit mismatch');C['packet_parity_controls']+=1
 v.verify(*blobs);g=m.base.parse_graph(blobs[0]);w=64 if tag in (2,3) else 32
 exe=d/(name+'.new');q=m.base.run([ROOT/'kru','cfg-native',src,exe]);assert q.returncode==0 and q.stdout==b'',(name,q.stderr)
 out=d/(name+'.profile');q=m.base.run([prof,src,out,'--cfg-native']);assert q.returncode==0 and len(q.stdout)%32==0,(name,q.stderr)
 (d/(name+'.decisions')).write_bytes(q.stdout);rows=[struct.unpack_from('<4IQ2I',q.stdout,i) for i in range(0,len(q.stdout),32)];plans=[r for r in rows if r[0]==pc];assert len(plans)==1,(name,'primary decision missing',pc,rows[:3]);r=plans[0]
 assert (r[1],r[3],r[4],r[5])==(tag,*choice(c,w)[:1],c&((1<<w)-1),choice(c,w)[1]),(name,'selector disagreement',r,choice(c,w))
 # The report's physical target must match the independently verified table.
 dreg=struct.unpack_from('<5I',blobs[1],44+(pc+1)*20)[1];assert r[2]==(0 if dreg==255 else dreg),(name,'wrong target',r,dreg)
 TARGETS.add(r[2]);C['selection_families'][str(r[3])]=C['selection_families'].get(str(r[3]),0)+1;C['primary_decisions']+=1
 assert out.read_bytes()==exe.read_bytes(),(name,'profile changes emitted ELF');C['profile_elf_parity']+=1
 check_encoding(d,tag,c,r,exe.read_bytes())
 inputs=[b'\0'*33,bytes(range(1,34)),b'\xff'*33,b'']
 for mode in ('new','stack','old'):
  path=exe if mode=='new' else d/(name+'.'+mode)
  if mode!='new':
   q=m.base.run([OLD[0]/'kru' if mode=='old' else ROOT/'kru','cfg-native',src,path,*(['--stack-only'] if mode=='stack' else [])]);assert q.returncode==0,(name,mode,q.stderr)
  if mode=='stack' and C['programs']%13==0:
   sp=d/(name+'.stack-profile');q=m.base.run([prof,src,sp,'--cfg-native','--stack-only']);assert q.returncode==0 and len(q.stdout)%32==0
   sr=[struct.unpack_from('<4IQ2I',q.stdout,i) for i in range(0,len(q.stdout),32) if struct.unpack_from('<I',q.stdout,i)[0]==pc];assert len(sr)==1 and sr[0][2]==0 and sr[0][3]==choice(c,w)[0]
   assert sp.read_bytes()==path.read_bytes();TARGETS.add(0);check_encoding(d,tag,c,sr[0],path.read_bytes());C['stack_profile_controls']+=1
  for data in inputs:
   want=oracle(data);q=m.base.run([path],data);assert (q.returncode,q.stdout)==want,(name,mode,data.hex(),q.returncode,q.stdout.hex(),want)
   if mode=='new':assert m.base.interpret(g,data)==want,(name,'SSA oracle')
   C['executions']+=1;C['oracle_bytes']+=len(want[1])
 C['programs']+=1

def case(d,name,tag,c,raw,oracle,pc,prof):
 try:return _case(d,name,tag,c,raw,oracle,pc,prof)
 except Exception as e:
  saved=ROOT/'evidence/r302/failures'/name;saved.mkdir(parents=True,exist_ok=True)
  for f in d.glob(name+'*'):shutil.copyfile(f,saved/f.name)
  (saved/'failure.json').write_text(json.dumps({'error':repr(e),'tag':tag,'constant':c,'inputs_hex':['00'*33,bytes(range(1,34)).hex(),'ff'*33,'']},indent=2));raise

def capacity(tag,c,target):
 w=64 if tag in (2,3) else 32;mask=(1<<w)-1
 def build(extra):
  p=Packet();pick=p.var();p.emit(43,pick);x=p.var(tag);p.jump('zero',pick);p.const(mask,tag,x);p.jump('join');p.label('zero');p.const(7,tag,x);p.label('join');k=p.const(c,tag);pc=len(p.records)
  for _ in range(extra+1):p.emit(4,x,x,k)
  p.bytes(x);p.emit(6,p.const(19));return p,pc
 extra=target-len(build(0)[0].records);p,pc=build(extra);assert len(p.records)==target
 def oracle(data):
  x=7 if data and data[0]==0 else mask
  return 19,((x*pow(c,extra+1,1<<w))&mask).to_bytes(w//8,'little')
 return p.finish(),oracle,pc

def main():
 t=time.perf_counter();rng=random.Random(3028401)
 with tempfile.TemporaryDirectory(prefix='kru-r302-mul-') as td:
  d=Path(td);prof=profile(d)
  for tag in (1,4,2,3):
   w=64 if tag in (2,3) else 32;mask=(1<<w)-1
   constants={0,1,mask,3,5,9,6,10,11,12,13,14,19,21,25,27,45,81,128,255,256,257,mask-1,mask-127,0xdeadbeef&mask,mask//3}
   for k in range(1,w):constants.update({1<<k,((1<<k)-1)&mask,((1<<k)+1)&mask,(-(1<<k))&mask})
   constants.update(rng.getrandbits(w) for _ in range(32))
   for j,c in enumerate(sorted(constants)):
    raw,oracle,pc=packet(tag,c,[0,1,3,5,7,9,16][j%7],bool(j%2),bool(j%3),rng.getrandbits(w))
    case(d,f't{tag}_c{c:x}',tag,c,raw,oracle,pc,prof)
   # Explicit physical-target and displacement coverage across families.
   for c in (0,1,mask,2,3,5,9,33,31,(-256)&mask,6):
    for p in range(9):
     raw,oracle,pc=packet(tag,c,p,False,bool(p%2));case(d,f'bank{tag}_{c:x}_{p}',tag,c,raw,oracle,pc,prof)
  # Source effects and traps survive annihilating multiplication.
  controls=[('read','fn main()->i32{let a:i32=getc();let z:i32=a*0;let b:i32=getc();putc(b&255);if z==0{ret 19;}ret 7;}',[(b'\1\21',(19,b'\21')),(b'',(19,b'\xff'))]),('trap','fn main()->i32{let k:i32=getc();putc(80);let a:i32=7<<k;let z:i32=a*0;putc(81);if z==0{ret 19;}ret 7;}',[(b'\0',(19,b'PQ')),(b'\x1f',(19,b'PQ')),(b'\x20',(101,b'P')),(b'\xff',(101,b'P')),(b'',(101,b'P'))])]
  for name,code,inputs in controls:
   src=d/(name+'.kru');src.write_text(code)
   for j,flags in enumerate(([],['--stack-only'])):
    exe=d/(name+str(j));q=m.base.run([ROOT/'kru','cfg-native',src,exe,*flags]);assert q.returncode==0,q.stderr
    for inp,want in inputs:
     q=m.base.run([exe],inp);assert (q.returncode,q.stdout)==want,(name,inp,q.returncode,q.stdout,want)
   C['source_effect_trap_controls']+=1
  for tag,c in ((4,33),(3,(1<<63)+1)):
   raw,oracle,pc=capacity(tag,c,1024);case(d,f'cap{tag}_1024',tag,c,raw,oracle,pc,prof);C['record_capacity_controls']+=1
   raw,_,_=capacity(tag,c,1025);src=d/f'cap{tag}_1025.ir';src.write_bytes(raw)
   for mode in ('cfg-native','emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
    out=d/f'rejected{tag}-{mode}';q=m.base.run([ROOT/'kru',mode,src,out]);assert q.returncode>0 and q.stdout==b'' and not out.exists()
   out=d/f'rejected{tag}-profile';q=m.base.run([prof,src,out,'--cfg-native']);assert q.returncode>0 and q.stdout==b'' and not out.exists();C['record_capacity_controls']+=1
 assert set(C['selection_families'])==set(map(str,range(9))),C
 assert TARGETS=={0,3,5,8,9,10,13,14,15},TARGETS
 assert all((w,5,r) in ENCODING_CONTEXTS for w in (32,64) for r in (5,13)),'LEA base displacement coverage missing'
 assert all((w,4,k) in SHIFT_CONTEXTS for w in (32,64) for k in range(1,w)),'power boundary coverage missing'
 C['target_registers']=sorted(TARGETS)
 print(json.dumps({'release':'R302','constant_multiply':C,'allocation_invariants':m.COUNTS,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
