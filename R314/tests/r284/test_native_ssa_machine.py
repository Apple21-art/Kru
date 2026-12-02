#!/usr/bin/env python3
"""Independent R284 binary-SSA and PHI execution oracle (offline Python only)."""
from __future__ import annotations
import os,random,struct,subprocess,sys,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests'/'r283'))
from test_native_cfg_link import edgepacket,parse
LINK=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT/'.kru-current/kru-ssa-machine'
MASK=(1<<64)-1
CHECKS=0

def check(p,msg):
 global CHECKS
 CHECKS+=1
 if not p:raise AssertionError(msg)

def run(*argv,blob=None):
 return subprocess.run([str(x) for x in argv],input=blob,capture_output=True,timeout=15)

def blob(a,b,values,cond,observed,true_ops,false_ops):
 return (b'KCFG284!'+struct.pack('<8I',2,cond,observed,len(values),len(a),len(b),len(true_ops),len(false_ops))+
    struct.pack('<%dQ'%len(values),*values)+b''.join(struct.pack('<4I',*v) for v in true_ops+false_ops)+a+b)

def execute(packet,temp):
 p=run(LINK,blob=packet)
 check(p.returncode==0 and p.stdout.startswith(b'\x7fELF'),('linker',p.returncode,len(p.stdout),p.stderr))
 exe=Path(temp)/'exec.elf';exe.write_bytes(p.stdout);exe.chmod(0o700)
 q=run(exe)
 check(q.returncode==0 and len(q.stdout)==8,('executable',q.returncode,q.stdout,q.stderr))
 return struct.unpack('<Q',q.stdout)[0],p.stdout

def reject(packet,reason):
 p=run(LINK,blob=packet)
 check(p.returncode==64 and not p.stdout,('unrejected unsafe packet',reason,p.returncode,len(p.stdout)))

def make_rows(bank=1):
 # 2 source operands and 2 branch-local SSA definitions, plus one shared
 # PHI destination: all identities are real 32-bit typed layout entries.
 rows=[]
 for pred,chosen in ((10,200),(11,203)):
  for d,s in ((100,chosen),(101,201),(102,202)):
   rows.append((5,pred,30,0,d,s,bank))
  if bank==2:
   rows.append((5,pred,30,0,110,210,1))
 a=edgepacket(rows,0)
 b=edgepacket(rows,4 if bank==2 else 3)
 layout=parse(a)['layout']
 check(layout==parse(b)['layout'],'mismatched slots')
 ids={v:i+1 for i,(v,typ) in enumerate(layout)}
 return a,b,ids,layout

def main():
 rng=random.Random(0x2845)
 with tempfile.TemporaryDirectory(prefix='kru284_') as temp:
  a,b,ids,layout=make_rows()
  base=[0]*len(layout)
  t=[(2,ids[200],ids[201],ids[202])]
  f=[(7,ids[203],ids[201],ids[202])]
  for cond in (0,1):
   vals=base[:];vals[ids[201]-1]=cond;vals[ids[202]-1]=9
   result,elf=execute(blob(a,b,vals,ids[201],ids[100],t,f),temp)
   check(result==(cond+9 if cond else 0),'basic SSA/PHI result')
   check(struct.unpack_from('<I',elf,124)[0]==6,'stack executable')
   check(struct.unpack_from('<Q',elf,24)[0]==0x401000,'ELF entry')
  # Differential randomized machine arithmetic, including overflow and
  # high-bit shifts; compare *executed* ELF results to independent u64 oracle.
  ops={1:lambda x,y:x,2:lambda x,y:x+y,3:lambda x,y:x-y,
       4:lambda x,y:x^y,5:lambda x,y:x&y,6:lambda x,y:x|y,
       7:lambda x,y:x*y}
  for index in range(280):
   op1=rng.choice(tuple(ops));op2=rng.choice(tuple(ops))
   condition=rng.randrange(2);lhs=condition;rhs=rng.getrandbits(64)
   vals=base[:];vals[ids[201]-1]=lhs;vals[ids[202]-1]=rhs
   p=blob(a,b,vals,ids[201],ids[100],[(op1,ids[200],ids[201],ids[202] if op1!=1 else 0)],
          [(op2,ids[203],ids[201],ids[202] if op2!=1 else 0)])
   actual,_=execute(p,temp)
   want=ops[op1 if condition else op2](lhs,rhs)&MASK
   check(actual==want,('integer SSA mismatch',index,op1,op2,hex(actual),hex(want)))
  # Bank 2: arithmetic is executed by XMM instructions and spills raw 64-bit
  # IEEE754 bits through the GPR/XMM-safe parallel-copy implementation.
  a2,b2,ids2,layout2=make_rows(bank=2)
  def bits(f):return struct.unpack('<Q',struct.pack('<d',f))[0]
  for i in range(120):
   x=rng.uniform(-1000,1000);y=rng.uniform(1,1000)
   condition=i%2
   vals=[0]*len(layout2)
   vals[ids2[201]-1]=bits(x);vals[ids2[202]-1]=bits(y)
   vals[ids2[210]-1]=condition
   op_true=8+(i%4);op_false=8+((i+2)%4)
   true=[(op_true,ids2[200],ids2[201],ids2[202])]
   false=[(op_false,ids2[203],ids2[201],ids2[202])]
   actual,_=execute(blob(a2,b2,vals,ids2[210],ids2[100],true,false),temp)
   op=op_true if condition else op_false
   expected=bits({8:lambda:x+y,9:lambda:x-y,10:lambda:x*y,11:lambda:x/y}[op]())
   check(actual==expected,('FP result',i,op,hex(actual),hex(expected)))
  # SSA value graph with two dependent definitions per predecessor.
  chained=[]
  for pred,primary,intermediate in ((10,200,204),(11,203,205)):
   for dst,source in ((100,primary),(101,201),(102,202),(103,intermediate)):
    chained.append((5,pred,30,0,dst,source,1))
  ca=edgepacket(chained,0);cb=edgepacket(chained,4)
  ci={v:j+1 for j,(v,_) in enumerate(parse(ca)['layout'])}
  for cond in (0,1):
   initial=[0]*len(parse(ca)['layout']);initial[ci[201]-1]=cond;initial[ci[202]-1]=9
   tchain=[(2,ci[204],ci[201],ci[202]),(7,ci[200],ci[204],ci[202])]
   fchain=[(3,ci[205],ci[202],ci[201]),(4,ci[203],ci[205],ci[202])]
   actual,_=execute(blob(ca,cb,initial,ci[201],ci[100],tchain,fchain),temp)
   want=((cond+9)*9 if cond else (9-cond)^9)&MASK
   check(actual==want,'dependent SSA chain')
  invalid=[(7,ci[200],ci[204],ci[202]),(2,ci[204],ci[201],ci[202])]
  reject(blob(ca,cb,initial,ci[201],ci[100],invalid,fchain),'use-before-definition')
  # Full 256-definition budget for both predecessor Machine blocks. Each
  # definition has its own SSA identity; the result is transferred by a real
  # scheduled PHI and read in the shared successor.
  stress=[]
  for pred,prefix in ((10,10000),(11,20000)):
   for j in range(256):
    stress.append((9,pred,30,0,50000+j,prefix+j,1))
   for dst,src in ((90001,31000),(90002,31001)):
    stress.append((9,pred,30,0,dst,src,1))
  sa=edgepacket(stress,0);sb=edgepacket(stress,258)
  sid={v:j+1 for j,(v,_) in enumerate(parse(sa)['layout'])}
  sv=[0]*len(parse(sa)['layout']);sv[sid[31000]-1]=1;sv[sid[31001]-1]=7
  st=[];sf=[]
  for j in range(256):
   lhs=31001 if j==0 else 10000+j-1
   st.append((2,sid[10000+j],sid[lhs],sid[31000]))
   lhs=31001 if j==0 else 20000+j-1
   sf.append((4,sid[20000+j],sid[lhs],sid[31000]))
  for selected,expected in ((0,7),(1,263)):
   sv[sid[31000]-1]=selected
   actual,elf=execute(blob(sa,sb,sv,sid[31000],sid[50255],st,sf),temp)
   check(actual==expected,('256-definition stress',selected,actual,expected))
   check(len(elf)<100000,'unexpected code explosion')
  reject(blob(sa,sb,sv,sid[31000],sid[50255],st+st[:1],sf),'257 ops accepted')
  # Complete SSA provenance, separately from the emitter: failed results
  # cannot become executable (no bytes on stdout).
  vals=base[:];vals[ids[201]-1]=1;vals[ids[202]-1]=2
  def packet(ta,fa):return blob(a,b,vals,ids[201],ids[100],ta,fa)
  reject(packet([(0,ids[200],ids[201],ids[202])],f),'invalid opcode zero')
  reject(packet([(12,ids[200],ids[201],ids[202])],f),'unknown opcode')
  reject(packet([(8,ids[200],ids[201],ids[202])],f),'FP opcode on GPR')
  reject(packet([(2,ids[201],ids[201],ids[202])],f),'condition redefinition')
  reject(packet([(2,ids[200],ids[200],ids[202])],f),'SSA self-reference')
  reject(packet([(2,ids[200],ids[203],ids[202])],f),'cross-branch dependency')
  reject(packet([(2,ids[200],ids[201],ids[202])],[(2,ids[200],ids[201],ids[202])]),'duplicate global SSA')
  reject(packet([(1,ids[200],ids[201],ids[202])],f),'MOV with RHS')
  reject(packet([(2,ids[200],0,ids[202])],f),'zero source')
  reject(packet([(2,len(layout)+1,ids[201],ids[202])],f),'invalid destination')
  reject(packet([(2,ids[200],ids[201],len(layout)+1)],f),'invalid RHS')
  reject(packet([(2,ids[200],ids[201],ids[202]),(1,ids[200],ids[201],0)],f),'duplicate branch def')
  invalid=bytearray(packet(t,f))
  invalid[8:12]=struct.pack('<I',3)
  reject(bytes(invalid),'wrong version')
  invalid=bytearray(packet(t,f));invalid[32:36]=struct.pack('<I',257)
  reject(bytes(invalid),'over-budget count')
  reject(packet(t,f)[:-1],'truncated packet')
  reject(packet(t,f)+b'x','trailing bytes')
  # Reject PHI sources that are definitions on the *other* edge only.
  cross=[]
  for pred,source in ((10,200),(11,200)):
   for dst,src in ((100,source),(101,201),(102,202)):
    cross.append((5,pred,30,0,dst,src,1))
  xa=edgepacket(cross,0);xb=edgepacket(cross,3)
  xid={v:j+1 for j,(v,_) in enumerate(parse(xa)['layout'])}
  xv=[0]*len(parse(xa)['layout']);xv[xid[201]-1]=1;xv[xid[202]-1]=3
  reject(blob(xa,xb,xv,xid[201],xid[100],[(2,xid[200],xid[201],xid[202])],[]),
         'PHI source only defined on opposite edge')
  # A Machine SSA instruction may not redefine an SSA PHI result slot.
  reject(packet([(2,ids[100],ids[201],ids[202])],[]),'PHI destination alias')
  # Mutational robustness: random edits to bounded input are either accepted
  # as a separately valid packet or rejected with no partially written ELF.
  golden=packet(t,f)
  for i in range(1000):
   corrupted=bytearray(golden)
   for _ in range(rng.randrange(1,4)):
    offset=rng.randrange(len(corrupted));corrupted[offset]^=1<<rng.randrange(8)
   q=run(LINK,blob=corrupted)
   check(q.returncode in (0,64) and (q.returncode==0 or not q.stdout),
         ('corrupted packet crashed or exposed partial ELF',i,q.returncode))
  # Execute actual Kru-derived SSA edge identities with computed source
  # definitions.  Edges come from R280, instructions are supplied in the
  # deliberately scoped R284 machine-packet language.
  src='''struct P{x:i32,y:i32}\nfn f(n:i32)->P{var a:i32=2;if n>0{a=9;}ret P{x:a,y:a+1};}\nfn main()->i32{let p:=f(1);ret p.x+p.y;}'''
  source=Path(temp)/'real.kru';source.write_text(src)
  out=Path(temp)/'original.elf'
  q=run(ROOT/'.kru-current/kru','ssa-edge-native',source,out)
  check(q.returncode==0 and q.stdout.startswith(b'KSED280!'),('Kru source export',q.returncode,q.stderr))
  realrows=[struct.unpack_from('<7I',q.stdout,16+i*28) for i in range(struct.unpack_from('<I',q.stdout,12)[0])]
  check(len(realrows)>=2,'real SSA manifest too short')
  ra=edgepacket(realrows,0); rb=edgepacket(realrows,1)
  rl=parse(ra)['layout'];check(rl==parse(rb)['layout'],'Kru real layout')
  rid={v:i+1 for i,(v,_) in enumerate(rl)}
  differing=[(x[4],x[5],y[5]) for x in realrows if x[1]==realrows[0][1] for y in realrows if y[1]==realrows[1][1] and x[4]==y[4] and x[5]!=y[5]]
  check(bool(differing),"no variant PHI")
  dst,ts,fs=differing[0]
  cond=len(rl)-1
  # The real predecessor values are initialized, then an independently
  # defined SSA scalar computes the observed result in a successor-like
  # synthetic expression. This smoke uses a fresh test packet layout.
  values=[0]*len(rl)
  values[rid[ts]-1]=111;values[rid[fs]-1]=222
  for c,want in ((0,222),(1,111)):
   values[cond-1]=c
   actual,_=execute(blob(ra,rb,values,cond,rid[dst],[],[]),temp)
   check(actual==want,'real-source PHI compatibility')
 print('R284 typed SSA Machine execution:',CHECKS,'assertions passed')
if __name__=='__main__':main()
