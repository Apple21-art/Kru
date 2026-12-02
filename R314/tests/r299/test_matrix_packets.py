#!/usr/bin/env python3
"""Matrix audit ABI, every-bit corruption, independent huge-word oracles,
multiple/nested summaries, data placement and strict no-input packet boundary.
"""
from pathlib import Path
import importlib.util,json,os,struct,subprocess,sys,tempfile,time
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r298'));sys.path.insert(0,str(ROOT/'tests/r299'))
from loop_packets import Packet,program
import test_bit_linear as suite
v=suite.v;m=v.allocation
C={'assertions':0,'bit_mutations_rejected':0,'matrix_layout_mutations_rejected':0,'huge_word_programs':0,'source_compositions':0,'packet_input_rejections':0,'legacy_v1_controls':0,'empty_tool_path_controls':0,'record_capacity_controls':0}

def check(c,why):
 C['assertions']+=1
 if not c:raise AssertionError(why)

def exports(d,name,code):
 src=d/(name+'.kru');src.write_text(code);parts=[]
 for cmd in ('emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
  out=d/(name+'.'+cmd);p=m.base.run([ROOT/'kru',cmd,src,out]);check(p.returncode==0,(name,cmd,p.stderr));parts.append(out.read_bytes())
 return src,parts

def word_step(x,ks,w,bias=0):
 mask=(1<<w)-1;x=(x^(x<<ks[0]))&mask;x^=x>>ks[1];return (x^(x<<ks[2])^bias)&mask

def huge_oracle(seed,n,w,ks,bias):
 # Homogeneous augmented ROW matrices, derived by direct evaluation on
 # basis words. This oracle never reads any compiler graph or audit field.
 mask=(1<<w)-1;c=word_step(0,ks,w,bias);images=[word_step(1<<j,ks,w,bias)^c for j in range(w)]
 A=[sum(((images[j]>>i)&1)<<j for j in range(w))|(((c>>i)&1)<<w) for i in range(w)]+[1<<w]
 def mul(a,b):
  out=[]
  for row in a:
   q=0
   while row:
    j=(row&-row).bit_length()-1;q^=b[j];row&=row-1
   out.append(q)
  return out
 R=[1<<j for j in range(w+1)]
 while n:
  if n&1:R=mul(R,A)
  A=mul(A,A);n>>=1
 inp=(seed&mask)|(1<<w);return sum(((row&inp).bit_count()&1)<<i for i,row in enumerate(R[:w]))

def main():
 t=time.perf_counter()
 with tempfile.TemporaryDirectory(prefix='kru-r299-matrix-packets-') as td:
  d=Path(td)
  for w in (32,64):
   ks=(13,17,5) if w==32 else (13,7,17);bias=0xdeadbeef if w==32 else 0xdeadbeef12345678;mask=(1<<w)-1
   x=7
   for _ in range(257):x=word_step(x,ks,w,bias)
   code=f'fn main()->i32{{var x:u{w}=7;for i in 0..257{{x=x^(x<<{ks[0]});x=x^(x>>{ks[1]});x=x^(x<<{ks[2]});x=x^{bias};}}if x=={x}{{ret 19;}}ret 7;}}'
   src,blobs=exports(d,'matrix'+str(w),code);plans=v.verify(*blobs);check(len(plans)==1 and plans[0]['kind']==3,'missing matrix plan')
   packet=blobs[2];check(len(packet)==96+w*8,'matrix appendix size')
   for bit in range(8*len(packet)):
    bad=bytearray(packet);bad[bit//8]^=1<<(bit%8)
    try:v.verify(blobs[0],blobs[1],bytes(bad))
    except ValueError:C['bit_mutations_rejected']+=1
    else:raise AssertionError(('matrix bit mutation accepted',w,bit))
   for label,mutant in [('v1',packet[:8]+struct.pack('<I',1)+packet[12:]),('trailing',packet+b'\0')]+[('cut'+str(i),packet[:i]) for i in (0,23,95,96,len(packet)-1)]:
    try:v.verify(blobs[0],blobs[1],mutant)
    except ValueError:C['matrix_layout_mutations_rejected']+=1
    else:raise AssertionError(('bad layout accepted',w,label))
   exe=d/('matrix'+str(w)+'.elf');p=m.base.run([ROOT/'kru','cfg-native',src,exe]);check(p.returncode==0,p.stderr);check(m.base.run([exe]).returncode==19,'matrix execution')
   empty=d/'empty-tools';empty.mkdir(exist_ok=True);env=os.environ.copy();env['PATH']=str(empty);env.pop('LD_LIBRARY_PATH',None)
   no_tools=d/('matrix'+str(w)+'.no-tools.elf');p=subprocess.run([str(ROOT/'kru'),'cfg-native',str(src),str(no_tools)],capture_output=True,env=env);check(p.returncode==0,p.stderr);check(m.base.run([no_tools]).returncode==19,'external tools needed by compiler');C['empty_tool_path_controls']+=1
   elf=exe.read_bytes();pattern=b'\x31\xc9\xbe'+struct.pack('<I',w)+b'\x48\x8d\x3d';pos=elf.index(pattern);disp=struct.unpack_from('<i',elf,pos+len(pattern))[0];table=pos+len(pattern)+4+disp
   check(elf[table:table+w*8]==packet[96:],'ELF RIP-relative table/audit disagreement')
   phoff=struct.unpack_from('<Q',elf,32)[0];psz,pnum=struct.unpack_from('<HH',elf,54);flags=[struct.unpack_from('<II',elf,phoff+i*psz) for i in range(pnum)]
   check((1,5) in flags and (0x6474e551,6) in flags,'writable code or executable stack')
   raw=d/('matrix'+str(w)+'.klop');raw.write_bytes(packet)
   for cmd in ('cfg-native','emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
    out=d/(str(w)+cmd+'.invalid');p=m.base.run([ROOT/'kru',cmd,raw,out]);check(p.returncode>0 and not out.exists(),'audit packet accepted as codegen input');C['packet_input_rejections']+=1
   # Nonunit huge trip counts and affine constants; old unoptimized loops
   # are intentionally not executed. Four complete input/state patterns.
   for stride,end in [(1,2147483647),(3,2147483647),(7,2147483643)]:
    start=-2147483648;n=(end-start+stride-1)//stride;final=start+n*stride;seeds=[mask,1<<(w-1)]
    raw,_=program(4 if w==32 else 3,seeds,start,end,'xorshift_const',list(ks)+[bias],pressure=16,exit_first=True,step=stride)
    def oracle(data,n=n,final=final,seeds=seeds,w=w,ks=ks,bias=bias):
     seed=seeds[(data[0] if data else -1)!=0];x=huge_oracle(seed,n,w,ks,bias)
     rest=bytes(data[i+1] if i+1<len(data) else 255 for i in range(16))
     return 19,b'PQ'+x.to_bytes(w//8,'little')+(final&0xffffffff).to_bytes(4,'little')+b'\0'+rest
    suite.case(d,f'huge_matrix{w}_{stride}',raw,oracle,policy=True,huge=True);C['huge_word_programs']+=1
  # Force the matrix symbolic arena to its ordinary-record boundary.
  def deep(pairs,pad):
   p=Packet();original=p.const(0x8123456789abcdef,3);x=p.var(3);p.emit(11,x,original);i=p.const(0);bound=p.const(128);one=p.const(1);sh=p.const(1,3);cmp=p.var();temp=p.var(3);out=p.var();mark=p.const(65);p.emit(38,out,mark);unused=p.var(3)
   for _ in range(pad):p.emit(1,unused,imm=0)
   p.label('head');p.emit(12,cmp,i,bound);p.jump('exit',cmp)
   for _ in range(pairs):p.emit(29,temp,x,sh);p.emit(27,x,x,temp)
   p.emit(2,i,i,one);p.jump('head');p.label('exit');p.emit(9,cmp,x,original);p.jump('bad',cmp);p.emit(9,cmp,i,bound);p.jump('bad',cmp);ret=p.const(19);p.emit(6,ret);p.label('bad');ret=p.const(7);p.emit(6,ret)
   return p.finish()
  pairs=500
  while struct.unpack_from('<I',deep(pairs,0),12)[0]>1024:pairs-=1
  pad=1024-struct.unpack_from('<I',deep(pairs,0),12)[0];raw=deep(pairs,pad)
  suite.case(d,'arena1024',raw,lambda _: (19,b'A'),policy=True);C['record_capacity_controls']+=1
  bad=deep(pairs,pad+1);src=d/'arena1025.ir';src.write_bytes(bad)
  for cmd in ('cfg-native','emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
   out=d/('arena1025.'+cmd);p=m.base.run([ROOT/'kru',cmd,src,out]);check(p.returncode>0 and not out.exists(),'matrix arena overflow accepted')
  C['record_capacity_controls']+=1
  # Matrix tables are appended in accepted-header order, alongside compact
  # affine plans and differing widths; all remain in one verified function.
  x,y=7,11
  for _ in range(257):x=word_step(x,(13,17,5),32)
  x=(x+17*3)&0xffffffff
  for _ in range(257):y=word_step(y,(13,7,17),64)
  code=f'fn main()->i32{{var x:u32=7;for i in 0..257{{x=x^(x<<13);x=x^(x>>17);x=x^(x<<5);}}for j in 0..17{{x=x+3;}}var y:u64=11;for k in 0..257{{y=y^(y<<13);y=y^(y>>7);y=y^(y<<17);}}if x=={x}{{if y=={y}{{ret 19;}}}}ret 7;}}'
  src,parts=exports(d,'mixed',code);ps=v.verify(*parts);check([p['kind'] for p in ps]==[3,1,3],'mixed plan order')
  for flags in ([],['--stack-only']):
   out=d/('mixed'+str(len(flags))+'.elf');p=m.base.run([ROOT/'kru','cfg-native',src,out,*flags]);check(p.returncode==0,p.stderr);check(m.base.run([out]).returncode==19,'mixed matrix/affine execution')
  C['source_compositions']+=1
  x=7
  for _ in range(512):x=word_step(x,(13,17,5),32)
  code=f'fn main()->i32{{var x:u32=7;for outer in 0..4{{putc(65);for inner in 0..128{{x=x^(x<<13);x=x^(x>>17);x=x^(x<<5);}}}}if x=={x}{{ret 19;}}ret 7;}}'
  src,exe,graph,g=m.audited_case(d,'nested',code,(19,b'AAAA'),[b'']);lp=d/'nested.klop';p=m.base.run([ROOT/'kru','emit-cfg-loops',src,lp]);check(p.returncode==0,p.stderr)
  ps=v.verify(graph.read_bytes(),(d/'nested.reg.kreg').read_bytes(),lp.read_bytes());check(len(ps)==1 and ps[0]['kind']==3,'nested inner matrix');C['source_compositions']+=1
  old=list((ROOT/'.kru-releases').glob('r298-*'));src=d/'legacy.kru';src.write_text('fn main()->i32{var x:i32=7;for i in 0..17{x=x*3+7;}ret x;}');parts=[]
  for cmd in ('emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops'):
   out=d/('legacy.'+cmd);p=m.base.run([old[0]/'kru',cmd,src,out]);check(p.returncode==0,p.stderr);parts.append(out.read_bytes())
  check(struct.unpack_from('<I',parts[2],8)[0]==1 and len(v.verify(*parts))==1,'legacy v1 compatibility');C['legacy_v1_controls']+=1
 print(json.dumps({'release':'R299','matrix_packets':C,'huge_execution':suite.C,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
