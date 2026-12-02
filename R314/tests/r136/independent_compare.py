#!/usr/bin/env python3
"""Review-owned exact-word compare matrix, independent of frontend lowering.

Six simultaneously-live parameters exercise five physical colors and spills.
An unreachable CALL selects the callee-saved bank without changing execution.
Machine CONST is always sign-extended imm32, including unsigned comparisons.
"""
from pathlib import Path
import argparse, ctypes as C, itertools, json, mmap, random, struct, subprocess, sys, tempfile
ROOT=Path(__file__).resolve().parents[2]
MASK=(1<<64)-1
KINDS={'eq32':(14,1,32),'slt32':(12,1,32),'eq64':(9,2,64),
       'slt64':(24,2,64),'ult64':(33,3,64),'ueq32':(14,4,32)}
BOUNDS=(-2147483648,-2147483647,-129,-128,-1,0,1,127,128,2147483647)

def wire(kind,lhs,bank,mode,bound,mutable):
 op,tag,bits=KINDS[kind]
 rec=[(1,10,0,0,bound&MASK&0xffffffff)]
 if mutable:rec+=rec[:]
 rec.append((op,20,lhs,10,0))
 if mode!='return':
  branch=len(rec);rec.append((8,0,20,0,0))
  rec.append((11,31,0,0,0));jump=len(rec);rec.append((7,0,0,0,0))
  rec[branch]=(8,0,20,0,len(rec));rec.append((11,31,1,0,0))
  rec[jump]=(7,0,0,0,len(rec))
 rec.append((11,30,0,0,0))
 for i in range(1,6):rec.append((15 if bits==32 else 2,30,30,i,0))
 if mode!='return':rec.append((15 if bits==32 else 2,30,30,31,0))
 # In fused mode the comparison dies at BRZ. Live mode forces SETcc and
 # retains the exact boolean through the branch and all original operands.
 if mode!='fused':rec.append((15 if bits==32 else 2,40,30,20,0))
 else:rec.append((11,40,30,0,0))
 rec.append((6,40,0,0,0))
 if bank=='callee':rec.extend([(5,50,2,0,0),(6,40,0,0,0)])
 n=len(rec);funcs=[(0,2,0),(2,n,6)]
 tags=[0]*256
 for i in range(6):tags[i]=tag
 tags[10]=tags[40]=tag;tags[50]=3
 entry_tags=[0]*256;entry_tags[250]=3
 types=[bytes([3]+[0]*16+entry_tags),bytes([tag]+[tag]*6+[0]*10+tags)]
 rec=[(1,250,0,0,0),(6,250,0,0,0)]+rec
 if bank=='callee':
  rec.extend([(1,60,0,0,0),(6,60,0,0,0)]);funcs.append((n+2,2,0))
  tags=[0]*256;tags[60]=3;types.append(bytes([3]+[0]*16+tags))
 return (b'KRMACH62'+struct.pack('<II',len(funcs),len(rec))+
         b''.join(struct.pack('<HHBBBB',start,count,args,0,0,0) for start,count,args in funcs)+
         b''.join(struct.pack('<BBBBI',r[0],r[1],r[2],r[3],r[4]+2 if r[0] in (7,8) else r[4]) for r in rec)+
         b'KRMTYP62'+struct.pack('<II',len(funcs),len(rec))+b''.join(types)+bytes(len(funcs)))

def expected(kind,lhs,mode,bound,args):
 _,_,bits=KINDS[kind];x=args[lhs];k=bound&MASK
 if bits==32:x&=0xffffffff;k&=0xffffffff
 if kind.startswith('slt'):
  x=x-(1<<bits) if x>>(bits-1) else x
  k=k-(1<<bits) if k>>(bits-1) else k
 cond=int(x==k) if 'eq' in kind else int(x<k)
 answer=sum(args)+(args[0] if cond else args[1] if mode!='return' else 0)
 if mode=='return':answer=sum(args)
 if mode!='fused':answer+=cond
 return answer&((1<<bits)-1)

def execute(jobfile):
 jobs=json.loads(jobfile.read_text());results=[]
 for job in jobs:
  image=Path(job['elf']).read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
  # Function zero is the separately checked, eight-byte CONST-zero/RET
  # entry stub; the six-argument test body is function one immediately after.
  assert image[off:off+8]==bytes.fromhex('48c7c000000000c3'),image[off:off+8].hex()
  off+=8
  mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image)
  f=C.CFUNCTYPE(C.c_uint64,*([C.c_uint64]*6))(C.addressof(C.c_char.from_buffer(mem))+off)
  results.append([f(*args) for args in job['args']]);del f;mem.close()
 print(json.dumps(results))

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r136/independent_compare.json');ap.add_argument('--execute',type=Path);a=ap.parse_args()
 if a.execute:execute(a.execute);return
 failures=[];checks=programs=0;rng=random.Random(0x136B0)
 with tempfile.TemporaryDirectory(prefix='r136-review-compare-') as td:
  d=Path(td)
  for kind,bank,mode,mutable in itertools.product(KINDS,('caller','callee'),('return','fused','live'),(False,True)):
   jobs=[];wants=[];labels=[]
   for lhs,bound in itertools.product(range(6),BOUNDS):
    stream=wire(kind,lhs,bank,mode,bound,mutable)
    p=subprocess.run([ROOT/'compiler/prebuilt/kru-machine37.elf'],input=stream,capture_output=True,timeout=5)
    label=dict(kind=kind,bank=bank,mode=mode,mutable=mutable,lhs=lhs,bound=bound)
    assert p.returncode==0,(label,p.stderr)
    path=d/f'{len(jobs)}.elf';path.write_bytes(p.stdout)
    mask=(1<<KINDS[kind][2])-1;k=bound&mask
    values=[0,1,mask,1<<(KINDS[kind][2]-1),k,(k-1)&mask,(k+1)&mask]+[rng.getrandbits(KINDS[kind][2]) for _ in range(4)]
    args=[]
    for value in values:
     row=[rng.getrandbits(KINDS[kind][2]) for _ in range(6)];row[lhs]=value;args.append(row)
    jobs.append(dict(elf=str(path),args=args));wants.append([expected(kind,lhs,mode,bound,row) for row in args]);labels.append(label)
   jobfile=d/'jobs.json';jobfile.write_text(json.dumps(jobs))
   q=subprocess.run([sys.executable,__file__,'--execute',jobfile],capture_output=True,timeout=15)
   assert q.returncode==0,(kind,bank,mode,mutable,q.returncode,q.stderr)
   actual=json.loads(q.stdout)
   for j,(got,want) in enumerate(zip(actual,wants)):
    if got!=want:
     info=dict(labels[j],actual=got,expected=want,args=jobs[j]['args']);failures.append(info)
     rep=a.output.parent/'independent_reproducers';rep.mkdir(parents=True,exist_ok=True)
     (rep/f'compare-{len(failures)}.mach').write_bytes(wire(**labels[j]))
    else:checks+=len(want);programs+=1
 result=dict(programs=programs,full_width_results=checks,failures=failures,bounds=BOUNDS,
             coverage='six operands under pressure; both banks; return/fused/live-after-branch; immutable/multiply-defined bounds; raw CONST sign-extension semantics')
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
 if failures:raise SystemExit(1)
if __name__=='__main__':main()
