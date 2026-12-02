#!/usr/bin/env python3
"""Independent mutable Machine operation oracle. No frontend/SSA expression oracle.
Breaks caught: wrong count width/guard, bad REX/opcode, source/RHS destruction,
wrong immediate sign extension and stale cached RAX. Native calls are isolated.
"""
from pathlib import Path
import argparse,ctypes as C,itertools,json,mmap,random,struct,subprocess,sys,tempfile
ROOT=Path(__file__).resolve().parents[2]
KINDS={'i32_shl':(22,1,32),'i32_sar':(23,1,32),'u32_shl':(22,4,32),'u32_shr':(37,4,32),'i64_shl':(29,2,64),'i64_sar':(30,2,64),'u64_shl':(29,3,64),'u64_shr':(34,3,64),'and64':(26,3,64),'xor64':(27,3,64),'or64':(28,3,64)}
MASK=(1<<64)-1

def wire(kind,lhs,dst,bank,form,bound,return_direct=False):
 op,tag,w=KINDS[kind];rec=[];rhs=1 if form=='dynamic' else 10
 if form!='dynamic':
  rec.append((1,rhs,0,0,bound&0xffffffff))
  if form=='mutable':rec.append((1,rhs,0,0,bound&0xffffffff))
 rec.append((op,dst,lhs,rhs,0));rec.append((11,30,dst,0,0))
 if not return_direct:
  for i in range(6):rec.append((15 if w==32 else 2,30,30,i,0))
 rec.append((6,30,0,0,0))
 if bank=='callee':rec.extend([(5,50,2,0,0),(6,30,0,0,0)])
 n=len(rec);funcs=[(0,2,0),(2,n,6)];tags=[0]*256
 for i in range(6):tags[i]=tag
 for i in (10,dst,30):tags[i]=tag
 tags[50]=3;entry=[0]*256;entry[250]=3;types=[bytes([3]+[0]*16+entry),bytes([tag]+[tag]*6+[0]*10+tags)];rec=[(1,250,0,0,0),(6,250,0,0,0)]+rec
 if bank=='callee':
  rec.extend([(1,60,0,0,0),(6,60,0,0,0)]);funcs.append((n+2,2,0));tags=[0]*256;tags[60]=3;types.append(bytes([3]+[0]*16+tags))
 return b'KRMACH62'+struct.pack('<II',len(funcs),len(rec))+b''.join(struct.pack('<HHBBBB',a,b,c,0,0,0) for a,b,c in funcs)+b''.join(struct.pack('<BBBBI',*r) for r in rec)+b'KRMTYP62'+struct.pack('<II',len(funcs),len(rec))+b''.join(types)+bytes(len(funcs))

def expected(kind,lhs,dst,form,bound,args,direct=False):
 _,tag,w=KINDS[kind];mask=(1<<w)-1;regs=list(args)+[0]*250
 y=args[1] if form=='dynamic' else ((bound&0xffffffff)-(1<<32) if bound&0x80000000 else bound&0xffffffff)&MASK;x=regs[lhs]&mask
 if kind.endswith(('shl','sar','shr')):
  n=y&mask
  if n>=w:return None
  if kind.endswith('shl'):value=x<<n
  elif kind.endswith('sar'):value=(x-(1<<w) if x>>(w-1) else x)>>n
  else:value=x>>n
 else:value={'and64':lambda:x&y,'xor64':lambda:x^y,'or64':lambda:x|y}[kind]()
 value&=mask;regs[dst]=value
 return value if direct else (value+sum(regs[:6]))&mask

def execute(jobfile):
 results=[]
 for job in json.loads(jobfile.read_text()):
  image=Path(job['elf']).read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
  assert image[off:off+8]==bytes.fromhex('48c7c000000000c3'),image[off:off+8].hex()
  off+=8 # validated entry stub; function1 is the actual six-argument helper
  mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image)
  f=C.CFUNCTYPE(C.c_uint64,*([C.c_uint64]*6))(C.addressof(C.c_char.from_buffer(mem))+off)
  results.append([f(*args) for args in job['args']]);del f;mem.close()
 print(json.dumps(results))

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r137/matrix.json');ap.add_argument('--quick',action='store_true');ap.add_argument('--execute',type=Path);a=ap.parse_args()
 if a.execute:execute(a.execute);return
 rng=random.Random(0x137A);programs=checks=panics=0;failures=[];profiles={}
 with tempfile.TemporaryDirectory(prefix='kru-r137-matrix-') as td:
  d=Path(td);jobs=[];wants=[];labels=[]
  def flush():
   nonlocal jobs,wants,labels,checks,programs
   if not jobs:return
   jobfile=d/'jobs.json';jobfile.write_text(json.dumps(jobs));q=subprocess.run([sys.executable,__file__,'--execute',jobfile],capture_output=True,timeout=15)
   assert q.returncode==0,('native batch crash/timeout',q.returncode,q.stderr,labels)
   results=json.loads(q.stdout);assert len(results)==len(wants)
   for got,want,label in zip(results,wants,labels):
    assert got==want,(label,got,want)
    programs+=1;checks+=len(want)
   jobs=[];wants=[];labels=[]
  for kind,bank,form,lhs,dst in itertools.product(KINDS,('caller','callee'),('immediate','mutable','dynamic'),range(2 if a.quick else 6),(0,1,20) if a.quick else range(7)):
   op,tag,w=KINDS[kind];mask=(1<<w)-1
   if dst==6:dst=10 # also overwrite the count temporary after reading it
   bounds=[0,1,w-1] if kind.endswith(('shl','sar','shr')) else [-2147483648,-129,-128,-1,0,1,127,128,2147483647]
   for bound in bounds:
    if form=='dynamic' and bound!=bounds[0]:continue
    stream=wire(kind,lhs,dst,bank,form,bound);p=subprocess.run([ROOT/'compiler/prebuilt/kru-machine37.elf'],input=stream,capture_output=True,timeout=5);assert p.returncode==0,(kind,bank,form,lhs,dst,bound,p.stderr)
    path=d/f'{programs+len(jobs)}.elf';path.write_bytes(p.stdout)
    values=[0,1,mask,1<<(w-1),(1<<(w-1))-1]+[rng.getrandbits(w) for _ in range(3 if a.quick else 11)];args=[]
    for i,value in enumerate(values):
     row=[rng.getrandbits(w) for _ in range(6)];row[lhs]=value
     if form=='dynamic' and kind.endswith(('shl','sar','shr')):row[1]=(i if i<w else i%w)
     args.append(row)
    jobs.append(dict(elf=str(path),args=args));wants.append([expected(kind,lhs,dst,form,bound,row) for row in args]);labels.append(dict(kind=kind,bank=bank,form=form,lhs=lhs,dst=dst,bound=bound))
    if len(jobs)==64:flush()
  flush()
  # Zero-count32 must preserve canonical full-word return even with dirty upper inputs.
  for kind in ('i32_shl','i32_sar','u32_shr'):
   for form in ('immediate','mutable','dynamic'):
    stream=wire(kind,0,0,'caller',form,0,True);p=subprocess.run([ROOT/'compiler/prebuilt/kru-machine37.elf'],input=stream,capture_output=True,check=True)
    path=d/'upper.elf';path.write_bytes(p.stdout);args=[[v,0,0,0,0,0] for v in (MASK,0xdeadbeef80000000,0x1234567800000001)]
    jobs=[dict(elf=str(path),args=args)];wants=[[v[0]&0xffffffff for v in args]];labels=[dict(kind=kind,form=form,upper_word=True)];flush()
  # Each isolated call is expected to exit101, never return a silently masked result.
  for kind in list(KINDS)[:8]:
   _,_,w=KINDS[kind]
   for form in ('immediate','mutable','dynamic'):
    for bound in (-1,w,w+1,0x80000000):
     stream=wire(kind,0,1,'caller',form,bound);p=subprocess.run([ROOT/'compiler/prebuilt/kru-machine37.elf'],input=stream,capture_output=True,check=True);path=d/'panic.elf';path.write_bytes(p.stdout)
     row=[7,bound&MASK,0,0,0,0];jobfile=d/'panic.json';jobfile.write_text(json.dumps([dict(elf=str(path),args=[row])]))
     q=subprocess.run([sys.executable,__file__,'--execute',jobfile],capture_output=True,timeout=5)
     assert q.returncode==101 and not q.stdout and q.stderr.startswith(b'kru:'),(kind,form,bound,q.returncode,q.stdout,q.stderr);panics+=1
 result=dict(programs=programs,full_width_results=checks,panic_checks=panics,failures=failures,seed=0x137A,scope='raw typed Machine operations; signed/unsigned32/64, count/value/result aliases, both banks, parameter pressure, immutable/multiply-defined bounds, zero-count upper-word checks; callee bank selected with unreachable CALL, no actual CALL execution')
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
