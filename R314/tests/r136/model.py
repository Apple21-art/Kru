#!/usr/bin/env python3
"""Independent mutable-u64 Machine IR model: CFG, spills, copy chains, rotates.
Native functions execute in child processes. Failures retain IR, ELF and seeds.
"""
from pathlib import Path
import argparse,ctypes as C,json,mmap,random,struct,subprocess,sys,tempfile
ROOT=Path(__file__).resolve().parents[2];MASK=(1<<64)-1
OPS=(2,3,4,26,27,28,50,51)
def encode(records,regs):
 n=len(records);head=b'KRMACH62'+struct.pack('<IIHHBBBB',1,n,0,n,1,0,0,0)
 body=b''.join(struct.pack('<BBBBI',*rec) for rec in records)
 # result +16 ABI argument tags +256 definition tags +second return0.
 types=bytes([3,3]+[0]*15)+bytes([3 if i<regs else 0 for i in range(256)])
 return head+body+b'KRMTYP62'+struct.pack('<II',1,n)+types+b'\0'
def make(index):
 r=random.Random(0x136000+index);count=r.randrange(8,33);rec=[];states=list(range(1,count+1))
 c1=count+1;limit=count+2;i=count+3;cond=count+4;t1=count+5;t2=count+6;total=count+7
 for j in states:
  rec.append((1,c1,0,0,r.getrandbits(32)))
  rec.append((2,j,0,c1,0))
 rec += [(1,c1,0,0,1),(1,limit,0,0,r.randrange(2,10)),(1,i,0,0,0)]
 header=len(rec);rec += [(33,cond,i,limit,0),(8,0,cond,0,0)]
 for _ in range(r.randrange(5,14)):
  dest=r.choice(states);a=r.choice(states+[0]);b=r.choice(states+[0,c1]);op=r.choice(OPS);rec.append((op,dest,a,b,0))
 # Temporary COPY chains plus an independent interleaved COPY exercise both
 # fusion and bridge guards; later uses keep several original values live.
 a,b,c=r.sample(states,3);rec += [(11,t1,a,0,0),(11,t2,t1,0,0),(11,b,c,0,0),(11,a,t2,0,0),(2,i,i,c1,0),(7,0,0,0,header)]
 rec[header+1]=(8,0,cond,0,len(rec));rec.append((1,total,0,0,0))
 for j in states:rec.append((2,total,total,j,0))
 rec.append((6,total,0,0,0));return rec,total+1

def reference(rec,x):
 regs=[0]*256;regs[0]=x;pc=0;steps=0
 while True:
  steps+=1;assert steps<10000,'model loop bound';op,d,a,b,k=rec[pc];pc+=1
  if op==1:regs[d]=(k-(1<<32) if k>>31 else k)&MASK
  elif op==2:regs[d]=(regs[a]+regs[b])&MASK
  elif op==3:regs[d]=(regs[a]-regs[b])&MASK
  elif op==4:regs[d]=regs[a]*regs[b]&MASK
  elif op==26:regs[d]=regs[a]&regs[b]
  elif op==27:regs[d]=regs[a]^regs[b]
  elif op==28:regs[d]=regs[a]|regs[b]
  elif op in (50,51):
   v=regs[a];n=regs[b]&63
   regs[d]=((v<<n)|(v>>((-n)&63)))&MASK if op==50 else ((v>>n)|(v<<((-n)&63)))&MASK
  elif op==33:regs[d]=int(regs[a]<regs[b])
  elif op==11:regs[d]=regs[a]
  elif op==7:pc=k
  elif op==8:
   if not regs[a]:pc=k
  elif op==6:return regs[d]
  else:raise AssertionError(op)

def execute(path,seeds):
 image=path.read_bytes();offset=0x209+struct.unpack_from('<i',image,0x205)[0]
 mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image)
 f=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+offset)
 print(json.dumps([f(x) for x in seeds]))

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--cases',type=int,default=1000);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r136/model.json');ap.add_argument('--execute',type=Path);ap.add_argument('--seeds');a=ap.parse_args()
 if a.execute:execute(a.execute,json.loads(a.seeds));return
 checks=0;failures=[]
 with tempfile.TemporaryDirectory(prefix='kru-r136-model-') as td:
  d=Path(td)
  for case in range(a.cases):
   rec,nregs=make(case);wire=encode(rec,nregs);r=random.Random(0x136A+case)
   seeds=[0,1,MASK,1<<63,(1<<63)-1]+[r.getrandbits(64) for _ in range(11)]
   p=subprocess.run([ROOT/'compiler/prebuilt/kru-machine37.elf'],input=wire,capture_output=True,timeout=6)
   info={'case':case,'seed':0x136000+case,'seeds':seeds}
   if p.returncode:info.update(failure='valid IR rejected',exit=p.returncode,stderr=p.stderr.decode(errors='replace'))
   else:
    elf=d/'case.elf';elf.write_bytes(p.stdout)
    try:
     q=subprocess.run([sys.executable,__file__,'--execute',elf,'--seeds',json.dumps(seeds)],capture_output=True,timeout=5)
     want=[reference(rec,x) for x in seeds]
     got=json.loads(q.stdout) if q.returncode==0 else []
     if q.returncode or got!=want:info.update(failure='native mismatch/crash',exit=q.returncode,actual=got,expected=want,stderr=q.stderr.decode(errors='replace'))
     else:checks+=len(seeds);continue
    except subprocess.TimeoutExpired:info.update(failure='native timeout')
   failures.append(info);rep=a.output.parent/'reproducers';rep.mkdir(parents=True,exist_ok=True);(rep/f'model-{case}.mach').write_bytes(wire)
   if p.returncode==0:(rep/f'model-{case}.elf').write_bytes(p.stdout)
   if len(failures)>=10:break
 result={'programs_requested':a.cases,'programs_completed':checks//16,'full_width_results':checks,'failures':failures,'seed_base':0x136000,'scope':'mutable raw typed u64 Machine IR, bounded CFG loops, copy chains, pressure and scalar ops; excludes calls, other widths and ABI aggregates'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
 if failures:raise SystemExit(1)
if __name__=='__main__':main()
