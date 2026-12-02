#!/usr/bin/env python3
"""Independent tests of experimental R285 register-result last-use elision.
The production R284 compiler and tool are only differential references.
"""
from pathlib import Path
import importlib.util, random, struct, subprocess, tempfile
ROOT=Path(__file__).resolve().parent
KRU284=ROOT.parents[2]
OLD=KRU284/'.kru-current/kru-ssa-machine'
NEW=ROOT/'kru-ssa-machine-r285'
import sys
sys.path.insert(0,str(KRU284/'tests/r283'))
from test_native_cfg_link import edgepacket,parse
MASK=(1<<64)-1
checks=0

def test(cond, message):
 global checks
 checks+=1
 if not cond: raise AssertionError(message)

def extend(p, extras):
 """Add typed SSA locations before reserved scratch slots, without new PHI copies."""
 n=struct.unpack_from('<I',p,32)[0]
 raw=bytearray(p[:48]);body=p[48:48+8*n];moves=p[48+8*n:]
 insert=b''.join(struct.pack('<II',x,bank) for x,bank in extras)
 n2=n+len(extras)
 struct.pack_into('<I',raw,32,n2)
 struct.pack_into('<I',raw,40,(n2*8+15)&~15)
 return bytes(raw)+body[:-16]+insert+body[-16:]+moves

def make_pair(n, bank=1):
 assert 2<=n<=256
 # The endpoint must have a PHI, while all intermediate definitions are
 # independent SSA slots that do not leak into the PHI or successor.
 rows=[(9,10,30,0,90001,10000+n-1,bank),
       (9,11,30,0,90001,20000+n-1,bank)]
 a=edgepacket(rows,0);b=edgepacket(rows,1)
 extras=[(10000+i,bank) for i in range(n-1)]
 extras +=[(20000+i,bank) for i in range(n-1)]
 extras +=[(80000,bank),(80001,1)]  # seed, branch selector
 a=extend(a,extras);b=extend(b,extras)
 layout=body_layout(a)
 ids={v:i+1 for i,(v,_) in enumerate(layout)}
 return a,b,ids,len(layout)

def body_layout(p):
 n=struct.unpack_from('<I',p,32)[0]
 return [struct.unpack_from('<II',p,48+8*i) for i in range(n)]

def make_packet(a,b,values,condition,observed,ta,fa):
 return (b'KCFG284!'+struct.pack('<8I',2,condition,observed,len(values),len(a),len(b),len(ta),len(fa))+
         struct.pack('<%dQ'%len(values),*values)+
         b''.join(struct.pack('<4I',*q) for q in ta+fa)+a+b)

def link(binary,p):
 return subprocess.run([str(binary)],input=p,capture_output=True,timeout=15)

def invoke_elf(elf,td):
 target=Path(td)/'target.elf'
 target.write_bytes(elf);target.chmod(0o700)
 p=subprocess.run([target],capture_output=True,timeout=15)
 test(p.returncode==0 and len(p.stdout)==8,('execution',p.returncode,p.stderr))
 return struct.unpack('<Q',p.stdout)[0]

def main():
 rng=random.Random(0x2850285)
 with tempfile.TemporaryDirectory() as td:
  saved=[]
  for n in (2,3,7,16,64,128,256):
   a,b,ids,total=make_pair(n)
   for branch in (0,1):
    vals=[0]*total
    vals[ids[80000]-1]=3
    vals[ids[80001]-1]=branch
    ta=[(1,ids[10000],ids[80000],0)]
    fa=[(1,ids[20000],ids[80000],0)]
    for i in range(1,n):
     ta.append((2,ids[10000+i],ids[10000+i-1],ids[80000]))
     fa.append((3,ids[20000+i],ids[20000+i-1],ids[80000]))
    inp=make_packet(a,b,vals,ids[80001],ids[90001],ta,fa)
    orig=link(OLD,inp);opt=link(NEW,inp)
    test(orig.returncode==opt.returncode==0,('link error',n,branch,orig.returncode,opt.returncode))
    expected=3*n if branch else (3-3*(n-1))&MASK
    o=invoke_elf(orig.stdout,td);x=invoke_elf(opt.stdout,td)
    test(o==x==expected,('chain miscompiled',n,branch,o,x,expected))
    test(len(opt.stdout)<len(orig.stdout),('no code reduction',n,branch,len(opt.stdout),len(orig.stdout)))
    saved.append((n,branch,len(orig.stdout),len(opt.stdout)))
  # Floating-point register bank must obey identical last-use rules.
  # Exact binary64 payloads are compared, not merely process exit codes.
  for n in (2,16,64,128,256):
   a,b,ids,total=make_pair(n,bank=2)
   for branch in (0,1):
    vals=[0]*total
    vals[ids[80000]-1]=struct.unpack('<Q',struct.pack('<d',1.25))[0]
    vals[ids[80001]-1]=branch
    ta=[(1,ids[10000],ids[80000],0)]
    fa=[(1,ids[20000],ids[80000],0)]
    for i in range(1,n):
     ta.append((8,ids[10000+i],ids[10000+i-1],ids[80000]))
     fa.append((9,ids[20000+i],ids[20000+i-1],ids[80000]))
    inp=make_packet(a,b,vals,ids[80001],ids[90001],ta,fa)
    original=link(OLD,inp);optimized=link(NEW,inp)
    test(original.returncode==optimized.returncode==0,('FP packet rejected',n,branch))
    value=1.25*n if branch else 1.25*(2-n)
    expected=struct.unpack('<Q',struct.pack('<d',value))[0]
    v0=invoke_elf(original.stdout,td);v1=invoke_elf(optimized.stdout,td)
    test(v0==v1==expected,('FP value corrupted',n,branch,v0,v1,expected))
    test(len(optimized.stdout)<len(original.stdout),('FP code size not reduced',n,branch))
  # Even if no PHI copy consumes a definition, a directly observed slot
  # must always be materialized at the shared successor.
  a,b,ids,total=make_pair(4)
  vals=[0]*total;vals[ids[80000]-1]=7;vals[ids[80001]-1]=1
  ta=[(1,ids[10000],ids[80000],0),
      (2,ids[10001],ids[10000],ids[80000]),
      (2,ids[10002],ids[10001],ids[80000]),
      (2,ids[10003],ids[10002],ids[80000])]
  fa=[(1,ids[20000],ids[80000],0),
      (3,ids[20001],ids[20000],ids[80000]),
      (3,ids[20002],ids[20001],ids[80000]),
      (3,ids[20003],ids[20002],ids[80000])]
  inp=make_packet(a,b,vals,ids[80001],ids[10003],ta,fa)
  old=link(OLD,inp);new=link(NEW,inp)
  test(old.returncode==new.returncode==0,'direct observable rejected')
  test(invoke_elf(old.stdout,td)==invoke_elf(new.stdout,td)==28,'direct observed register not spilled')
  # R284 and R285 must agree when a result is used as RHS or has later
  # multiple consumers. These cases MUST NOT elide the required spill.
  a,b,ids,total=make_pair(5)
  for branch in (0,1):
   vals=[0]*total;vals[ids[80000]-1]=5;vals[ids[80001]-1]=branch
   ta=[(1,ids[10000],ids[80000],0),
       (2,ids[10001],ids[80000],ids[10000]),  # RHS read of prior SSA
       (2,ids[10002],ids[10001],ids[10000]),  # second RHS consumer
       (2,ids[10003],ids[10002],ids[80000]),
       (2,ids[10004],ids[10003],ids[80000])]
   fa=[(1,ids[20000],ids[80000],0),
       (3,ids[20001],ids[80000],ids[20000]),
       (3,ids[20002],ids[20001],ids[20000]),
       (3,ids[20003],ids[20002],ids[80000]),
       (3,ids[20004],ids[20003],ids[80000])]
   inp=make_packet(a,b,vals,ids[80001],ids[90001],ta,fa)
   old=link(OLD,inp);new=link(NEW,inp)
   test(old.returncode==new.returncode==0,'RHS fixture rejected')
   test(invoke_elf(old.stdout,td)==invoke_elf(new.stdout,td),'RHS materialization lost')
  # Random SSA DAGs exercise nonconsecutive uses, RHS register hazards,
  # dead definitions, both register banks and real branch/PHI transfers.
  # Compare actual executed machine code, not merely linker return statuses.
  for iteration in range(180):
   n=rng.randrange(3,28)
   bank=rng.choice((1,2))
   a,b,ids,total=make_pair(n,bank=bank)
   vals=[0]*total
   vals[ids[80000]-1]=(rng.getrandbits(64) if bank==1 else struct.unpack('<Q',struct.pack('<d',rng.choice((1.25,2.0,3.5))))[0])
   branch=rng.randrange(2);vals[ids[80001]-1]=branch
   def gen(start):
    opcodes=(1,2,3,4,5,6,7) if bank==1 else (1,8,9,10,11)
    result=[(1,ids[start],ids[80000],0)]
    for i in range(1,n):
     opcode=rng.choice(opcodes)
     choices=[ids[80000]]+[ids[start+j] for j in range(i)]
     lhs=rng.choice(choices)
     rhs=0 if opcode==1 else rng.choice(choices)
     result.append((opcode,ids[start+i],lhs,rhs))
    return result
   true_ops=gen(10000);false_ops=gen(20000)
   packet=make_packet(a,b,vals,ids[80001],ids[90001],true_ops,false_ops)
   baseline=link(OLD,packet);candidate=link(NEW,packet)
   test(baseline.returncode==candidate.returncode==0,('DAG rejected',iteration,bank))
   ref=invoke_elf(baseline.stdout,td);got=invoke_elf(candidate.stdout,td)
   test(ref==got,('SSA DAG semantic mismatch',iteration,bank,hex(ref),hex(got)))
   test(len(candidate.stdout)<=len(baseline.stdout),('DAG code grew',iteration,bank))
  # Unsupported/invalid packets cannot trigger partial code emission.
  for _ in range(200):
   bad=bytearray(inp)
   ix=rng.randrange(len(bad));bad[ix]^=1<<rng.randrange(8)
   out=link(NEW,bytes(bad))
   test(out.returncode in (0,64) and (out.returncode==0 or not out.stdout),('mutational failure',out.returncode))
 print('R285 preview checks:',checks,'passed')
 for n,branch,old,new in saved:
  if n in (16,128,256) and branch:
   print(f'chain {n:3} ops baseline ELF {old:5} B => R285 {new:5} B (saves {old-new:4} B)')

if __name__=='__main__':main()
