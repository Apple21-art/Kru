#!/usr/bin/env python3
"""R286 independent execution oracle for next-use-aware RCX/RDX + XMM1/XMM2.
Python is test-only, never used by the assembly-native production compiler.
"""
import random, struct, subprocess, tempfile, sys
from pathlib import Path
HERE=Path(__file__).resolve().parent
BASE=HERE.parent/'r285'
sys.path.insert(0,str(BASE))
from test_liveness import make_pair,extend,body_layout,make_packet,link,invoke_elf
OLD=BASE/'kru-ssa-machine-r285'
NEW=HERE/'kru-ssa-machine-r286'
MASK=(1<<64)-1
COUNT=0

def verify(expr,msg):
 global COUNT
 COUNT+=1
 if not expr: raise AssertionError(msg)

def bits(value):return struct.unpack('<Q',struct.pack('<d',value))[0]
def frombits(value):return struct.unpack('<d',struct.pack('<Q',value))[0]

def fixture(n,bank,branch,pattern,seed,ops=None):
 a,b,ids,count=make_pair(n,bank)
 a=extend(a,[(50050,bank),(50051,bank),(50052,bank)])
 b=extend(b,[(50050,bank),(50051,bank),(50052,bank)])
 ids={v:i+1 for i,(v,_) in enumerate(body_layout(a))}
 total=len(body_layout(a))
 vals=[0]*total
 src=[ids[80000],ids[50050],ids[50051],ids[50052]]
 constants=[seed,3,5,7] if bank==1 else [seed,0.5,1.25,2.0]
 for slot,v in zip(src,constants):vals[slot-1]=(v&MASK if bank==1 else bits(v))
 vals[ids[80001]-1]=branch
 rng=random.Random(0x286 + n*17 + bank*7+pattern*301)
 def path(start):
  program=[(1,ids[start],src[0],0)]
  numeric=constants[0]
  for i in range(1,n):
   if pattern==0: selection=1+(i%2)         # alternating two inputs
   elif pattern==1: selection=1+(i%3)       # 3-way eviction
   elif pattern==2: selection=1 if i%5 else 2 # repeated hot + cold
   elif pattern==3: selection=1 if i%11 else 3 # long reuse distances
   else: selection=rng.choice((0,1,2,3))
   opcode=(ops[i%len(ops)] if ops is not None else (2 if bank==1 else 8))
   arg=constants[selection]
   if bank==1:
    numeric={2:lambda x,y:x+y,3:lambda x,y:x-y,4:lambda x,y:x^y,
             5:lambda x,y:x&y,6:lambda x,y:x|y,7:lambda x,y:x*y}[opcode](numeric,arg)&MASK
   else:
    numeric={8:lambda x,y:x+y,9:lambda x,y:x-y,10:lambda x,y:x*y,
             11:lambda x,y:x/y}[opcode](numeric,arg)
   program.append((opcode,ids[start+i],ids[start+i-1],src[selection]))
  return program,(numeric if bank==1 else bits(numeric))
 t,twant=path(10000)
 f,fwant=path(20000)
 data=make_packet(a,b,vals,ids[80001],ids[90001],t,f)
 return data,(twant if branch else fwant)

def check_one(packet,want,td,label,require_gain=False):
 original=link(OLD,packet)
 enhanced=link(NEW,packet)
 verify(original.returncode==enhanced.returncode==0,('compiler status',label,original.returncode,enhanced.returncode))
 orig=invoke_elf(original.stdout,td)
 res=invoke_elf(enhanced.stdout,td)
 verify(orig==res==want,('actual result differs',label,hex(orig),hex(res),hex(want)))
 verify(len(enhanced.stdout)<=len(original.stdout),('output larger',label,len(original.stdout),len(enhanced.stdout)))
 if require_gain:verify(len(enhanced.stdout)<len(original.stdout),('no cache savings',label))
 return len(original.stdout),len(enhanced.stdout)

def main():
 print('R286 operand allocation differential test')
 lengths={}
 with tempfile.TemporaryDirectory(prefix='kru286_') as td:
  for bank in (1,2):
   for n in (2,4,16,64,128,256):
    for pattern in range(5):
     for branch in (0,1):
      p,want=fixture(n,bank,branch,pattern,5 if bank==1 else 1.5)
      sizes=check_one(p,want,td,(bank,n,pattern,branch),require_gain=(pattern==0 and n>=16))
      if n==256 and pattern==0 and branch==1:
       lengths[('int' if bank==1 else 'f64')]=sizes
       oldblob=link(OLD,p).stdout;newblob=link(NEW,p).stdout
       one,two=((bytes.fromhex('488b8d'),bytes.fromhex('488b95')) if bank==1
                 else (bytes.fromhex('f20f108d'),bytes.fromhex('f20f1095')))
       verify(oldblob.count(one)==510 and oldblob.count(two)==0,
              ('baseline operand loads unexpectedly changed',bank))
       verify(newblob.count(one)==2 and newblob.count(two)==2,
              ('allocated RHS register load count changed',bank))
  # Diverse arithmetic and use distances including signed wrapping, subtraction,
  # multiplication, and 64-bit floating point operations.
  for bank,ops in ((1,[2,3,4,5,6,7]),(2,[8,9,10,11])):
   for branch in (0,1):
    for pattern in range(5):
     p,want=fixture(128,bank,branch,pattern,5 if bank==1 else 1.5,ops)
     check_one(p,want,td,('mixed ops',bank,pattern,branch))
  # Pseudorandom packet variations, independently checked against interpreted
  # source expression values rather than merely matching a legacy backend.
  rng=random.Random(0x28A286)
  for i in range(200):
   bank=rng.choice((1,2))
   n=rng.randrange(2,80)
   pattern=rng.randrange(5)
   branch=rng.randrange(2)
   p,want=fixture(n,bank,branch,pattern,5 if bank==1 else 1.5)
   check_one(p,want,td,('random',i,bank,n))
  # Cross-bank interleaving: GPR and XMM caches must be independent,
  # and an f64 definition can be directly observed at the successor even
  # when the PHI edge is in the integer bank.
  for branch in (0,1):
   n=20
   a,b,ids,total=make_pair(n,1)
   extra=[(50050,1),(50051,1),(60000,2),(60001,2),(60002,2)]
   extra +=[(61000+i,2) for i in range(n)]
   extra +=[(62000+i,2) for i in range(n)]
   a=extend(a,extra);b=extend(b,extra)
   ids={v:i+1 for i,(v,_) in enumerate(body_layout(a))}
   vals=[0]*len(ids)
   for ident,value in ((80000,5),(50050,3),(50051,7),(80001,branch)):
    vals[ids[ident]-1]=value
   for ident,value in ((60000,2.5),(60001,0.5),(60002,1.25)):
    vals[ids[ident]-1]=bits(value)
   def block(integer_start,float_start,subtract):
    sequence=[(1,ids[integer_start],ids[80000],0),
              (1,ids[float_start],ids[60000],0)]
    fvalue=2.5
    for i in range(1,n):
     j=50050 if i%2 else 50051
     sequence.append((2,ids[integer_start+i],ids[integer_start+i-1],ids[j]))
     v=0.5 if i%2 else 1.25
     fvalue=(fvalue-v if subtract else fvalue+v)
     sequence.append((9 if subtract else 8,ids[float_start+i],ids[float_start+i-1],ids[60001 if i%2 else 60002]))
    return sequence,bits(fvalue)
   ta,truth=block(10000,61000,False)
   fa,falsehood=block(20000,62000,True)
   packet=make_packet(a,b,vals,ids[80001],ids[61000+n-1] if branch else ids[62000+n-1],ta,fa)
   check_one(packet,truth if branch else falsehood,td,('mixed-bank',branch))
  # No invalid request may produce a partially linked ELF. For random byte
  # corruption some packets may remain valid, which is allowed.
  packet,_=fixture(40,1,0,2,5)
  for i in range(350):
   corrupted=bytearray(packet)
   pos=rng.randrange(len(corrupted))
   corrupted[pos]^=1<<rng.randrange(8)
   result=link(NEW,bytes(corrupted))
   verify(result.returncode in (0,64) and (result.returncode==0 or result.stdout==b''),
          ('malformed accepted incorrectly',i,result.returncode,len(result.stdout)))
 print(f'R286 allocator: {COUNT} assertions passed')
 for typ,(old,new) in lengths.items():
  print(f'{typ} alternating-RHS 256 ops: R285={old} bytes, R286={new} bytes, saved={old-new} bytes')
if __name__=='__main__':main()
