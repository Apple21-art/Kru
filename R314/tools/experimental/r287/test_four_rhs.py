#!/usr/bin/env python3
"""R287 four-way native GPR/XMM SSA allocator regression.
Tests execute emitted ELFs and independently evaluate branch-local arithmetic.
Python is only the test oracle; compiler and generated code are native assembly.
"""
import random, struct, subprocess, tempfile, sys
from pathlib import Path
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'r285'))
from test_liveness import make_pair,extend,body_layout,make_packet,link,invoke_elf
OLD=HERE.parent/'r286/kru-ssa-machine-r286'
NEW=HERE/'kru-ssa-machine-r287'
COUNT=0
MASK=(1<<64)-1

def check(ok, msg):
 global COUNT
 COUNT+=1
 if not ok: raise AssertionError(msg)

def bits(value): return struct.unpack('<Q',struct.pack('<d',value))[0]

def fixture(n,bank,branch,pattern,seed,which=0):
 a,b,_,_=make_pair(n,bank)
 extras=[(51050+i,bank) for i in range(5)]
 a=extend(a,extras);b=extend(b,extras)
 ids={v:i+1 for i,(v,_) in enumerate(body_layout(a))}
 vals=[0]*len(ids)
 constants=([seed,3,5,7,11,13] if bank==1 else [seed,0.5,1.25,2.0,4.0,8.0])
 vals[ids[80000]-1]=(seed&MASK if bank==1 else bits(seed))
 vals[ids[80001]-1]=branch
 for i,c in enumerate(constants[1:]): vals[ids[51050+i]-1]=c if bank==1 else bits(c)
 rng=random.Random(0xBEEF287+n*19+bank*3+pattern*301+which*17)
 def path(start,other):
  prog=[(1,ids[start],ids[80000],0)]
  current=seed
  for i in range(1,n):
   if pattern==0: j=1+((i+other)%4) # four-way cycling
   elif pattern==1: j=1+((i+other)%5) # five values; eviction required
   elif pattern==2: j=1+((i+other)%3) # three-way working set
   elif pattern==3: j=(1 if i%13 else (1+((i+other)%5)))
   elif pattern==4: j=rng.choice([1,2,3,4,5])
   else: j=rng.choice([1,1,2,2,3,4,5])
   op=(2 if bank==1 else 8)
   if pattern==5: op=([2,3,4,5,6,7][i%6] if bank==1 else [8,9,10,11][i%4])
   val=constants[j]
   if bank==1:
    current={2:lambda x,y:x+y,3:lambda x,y:x-y,4:lambda x,y:x^y,
             5:lambda x,y:x&y,6:lambda x,y:x|y,7:lambda x,y:x*y}[op](current,val)&MASK
   else:
    current={8:lambda x,y:x+y,9:lambda x,y:x-y,10:lambda x,y:x*y,
             11:lambda x,y:x/y}[op](current,val)
   prog.append((op,ids[start+i],ids[start+i-1],ids[51050+j-1]))
  return prog, (current if bank==1 else bits(current))
 ta,tval=path(10000,0)
 fa,fval=path(20000,1)
 return make_packet(a,b,vals,ids[80001],ids[90001],ta,fa),(tval if branch else fval)

def main():
 print('R287 four-way SSA Machine register allocation tests')
 samples=[]
 with tempfile.TemporaryDirectory(prefix='kru_r287_') as td:
  for bank in (1,2):
   for n in (5,8,16,64,128,256):
    for pattern in range(6):
     for branch in (0,1):
      data,want=fixture(n,bank,branch,pattern,5 if bank==1 else 1.5)
      prior=link(OLD,data);new=link(NEW,data)
      check(prior.returncode==new.returncode==0,('emitter rejected',bank,n,pattern,branch,prior.returncode,new.returncode))
      x=invoke_elf(prior.stdout,td);y=invoke_elf(new.stdout,td)
      check(x==y==want,('semantic failure',bank,n,pattern,branch,hex(x),hex(y),hex(want)))
      check(len(new.stdout)<=len(prior.stdout),('unexpected bloat',bank,n,pattern,branch,len(prior.stdout),len(new.stdout)))
      if n==256 and pattern==0 and branch==1:
       check(len(new.stdout)<len(prior.stdout)-1000,('no four-way cache win',bank))
       samples.append({'bank':'gpr' if bank==1 else 'xmm','n':n,'r286_elf':len(prior.stdout),'r287_elf':len(new.stdout),'saved':len(prior.stdout)-len(new.stdout),'packet':data})
  rng=random.Random(0x8728)
  for i in range(120):
   bank=rng.choice((1,2));n=rng.randrange(5,230)
   pattern=rng.randrange(6);branch=rng.randrange(2)
   data,want=fixture(n,bank,branch,pattern,5 if bank==1 else 1.5,which=i)
   old=link(OLD,data);new=link(NEW,data)
   check(old.returncode==new.returncode==0,('random rejected',i))
   x=invoke_elf(old.stdout,td);y=invoke_elf(new.stdout,td)
   check(x==y==want,('random numerical mismatch',i,hex(x),hex(y),hex(want)))
   check(len(new.stdout)<=len(old.stdout),('random output grew',i,len(new.stdout),len(old.stdout)))
  # Mutation and truncation: invalid data must not write partial ELF.
  src,_=fixture(64,1,1,1,5)
  for i in range(300):
   p=bytearray(src)
   if i%3==0: p=p[:rng.randrange(len(p))]
   else:
    pos=rng.randrange(len(p));p[pos]^=1<<rng.randrange(8)
   r=link(NEW,bytes(p))
   check(r.returncode in (0,64) and (r.returncode==0 or r.stdout==b''),('invalid partial ELF',i,r.returncode,len(r.stdout)))
 print(f'R287 four-way native allocator: {COUNT} assertions passed')
 for d in samples:
  print(f"{d['bank']} 4-way 256-op branches: {d['r286_elf']} -> {d['r287_elf']} ELF bytes (saves {d['saved']})")
 return samples

if __name__=='__main__':main()
