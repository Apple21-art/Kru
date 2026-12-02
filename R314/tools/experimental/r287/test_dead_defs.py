#!/usr/bin/env python3
"""R287 opt-in native pure-SSA dead-definition elimination tests.
Verifies executed ELFs against an independently calculated result and R286.
"""
from pathlib import Path
import sys,struct,random,tempfile
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'r285'))
from test_liveness import make_pair,extend,body_layout,make_packet,link,invoke_elf
OLD=HERE.parent/'r286/kru-ssa-machine-r286'
NEW=HERE/'kru-ssa-machine-r287'
COUNT=0

def chk(ok,msg):
 global COUNT
 COUNT+=1
 if not ok: raise AssertionError(msg)

def bits(n):return struct.unpack('<Q',struct.pack('<d',n))[0]

def fixture(n,bank,branch,keep=2):
 a,b,ids,total=make_pair(n,bank)
 vals=[0]*total
 vals[ids[80000]-1]=9 if bank==1 else bits(2.5)
 vals[ids[80001]-1]=branch
 def body(start,op):
  if keep==1:
   # Only first and final MOV are live; intervening ops form a dead DAG.
   result=[(1,ids[start],ids[80000],0)]
   for i in range(1,n-1):
    result.append((op,ids[start+i],ids[start+i-1],ids[80000]))
   result.append((1,ids[start+n-1],ids[start],0))
   return result,9 if bank==1 else bits(2.5)
  # Two arithmetic intermediates are live; the long middle chain is dead.
  result=[(1,ids[start],ids[80000],0),
          (op,ids[start+1],ids[start],ids[80000])]
  for i in range(2,n-1):
   result.append((op,ids[start+i],ids[start+i-1],ids[80000]))
  result.append((1,ids[start+n-1],ids[start+1],0))
  if bank==1: return result, 18 if op==2 else 0
  return result,bits(5.0 if op==8 else 0.0)
 t,want_t=body(10000,2 if bank==1 else 8)
 f,want_f=body(20000,3 if bank==1 else 9)
 return make_packet(a,b,vals,ids[80001],ids[90001],t,f),want_t if branch else want_f

def main():
 print('R287 pure SSA dead-definition regression')
 gains=[]
 with tempfile.TemporaryDirectory(prefix='kru287_dce_') as td:
  for bank in (1,2):
   for n in (4,8,16,64,128,256):
    for branch in (0,1):
     for keep in (1,2):
      data,want=fixture(n,bank,branch,keep)
      old=link(OLD,data);new=link(NEW,data)
      chk(old.returncode==new.returncode==0,('compiler failed',bank,n,branch,keep,old.returncode,new.returncode))
      x=invoke_elf(old.stdout,td);y=invoke_elf(new.stdout,td)
      chk(x==y==want,('semantic error',bank,n,branch,keep,hex(x),hex(y),hex(want)))
      chk(len(new.stdout)<len(old.stdout),('did not eliminate dead definitions',bank,n,branch,keep,len(old.stdout),len(new.stdout)))
      if n==256 and branch==1 and keep==2:
       gains.append((bank,len(old.stdout),len(new.stdout)))
  # A malformed opcode in the dead region must still be rejected: DCE may
  # happen only after complete provenance and type verification.
  for bank in (1,2):
   data,want=fixture(16,bank,1,2)
   data=bytearray(data)
   slot_count=struct.unpack_from('<I',data,20)[0]
   offset=40+slot_count*8+2*16  # 3rd operation is provably dead
   struct.pack_into('<I',data,offset,0xffffffff)
   x=link(NEW,bytes(data))
   chk(x.returncode==64 and x.stdout==b'',('dead malformed instruction accepted',bank,x.returncode))
  # Deterministic random dead regions with both predecessor outputs: reference
  # branch result stays 9/2.5 irrespective of the randomized dead DAG.
  rng=random.Random(0x287DCE)
  for i in range(120):
   bank=rng.choice((1,2));n=rng.randrange(8,220);branch=rng.randrange(2)
   data,want=fixture(n,bank,branch,keep=1)
   old=link(OLD,data);new=link(NEW,data)
   chk(old.returncode==new.returncode==0,('random dead compile',i))
   x=invoke_elf(old.stdout,td);y=invoke_elf(new.stdout,td)
   chk(x==y==want,('random dead semantic',i,x,y,want))
   chk(len(new.stdout)<len(old.stdout),('random DCE failed',i,len(old.stdout),len(new.stdout)))
 print(f'R287 exact pure SSA DCE: {COUNT} assertions passed')
 for bank,old,new in gains:
  print(f'{"GPR" if bank==1 else "XMM"} 256-ops with dead middle chain: {old} -> {new} ELF bytes (saved {old-new})')
 return gains
if __name__=='__main__': main()
