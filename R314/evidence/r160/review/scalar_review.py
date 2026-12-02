import ctypes as C, math,mmap,random,struct,subprocess,json,os
from pathlib import Path
R=Path(__file__).resolve().parents[3];D=Path(__file__).resolve().parent
os.sched_setaffinity(0,{1})
keep=[];meta={};fail=[]
def bits(x):return struct.unpack('<Q',struct.pack('<d',x))[0]
def value(x):return struct.unpack('<d',struct.pack('<Q',x))[0]
def kernel(mod,name,args):
 p=D/(mod+'-'+name+'.kru');e=p.with_suffix('.elf')
 p.write_text('use std::math::real160::'+mod+' as lib;\npub fn main()->u64{ret math::real160::'+mod+'::'+name+'('+','.join('0'+t for t in args)+')}\n')
 s=subprocess.run([R/'kru','fast-build',p,e],capture_output=True)
 if s.returncode:raise RuntimeError(s.stderr.decode())
 b=e.read_bytes();off=0x209+struct.unpack_from('<i',b,0x205)[0]
 import re
 dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64','--start-address='+str(off),'--stop-address='+str(off+240),e],text=True)
 target=re.search(r'\bjmp\s+0x([0-9a-f]+)',dis)
 if not target:raise RuntimeError(dis)
 off=int(target[1],16);mem=mmap.mmap(-1,len(b),prot=7);mem.write(b);keep.append(mem)
 meta[mod+'.'+name]={'elf_bytes':len(b),'entry':off}
 return C.CFUNCTYPE(C.c_uint64,*[C.c_int64 if t=='i64' else C.c_uint64 for t in args])(C.addressof(C.c_char.from_buffer(mem))+off)
rng=random.Random(20160161)
f=kernel('scaling','scalbn',['u64','i64']);nchecks=0
edges=[0,1,2,3,0xfffffffffffff,0x10000000000000,0x10000000000001,0x7fefffffffffffff,0x7ff0000000000000,4379705601621533655]
for u in edges+[rng.randrange(0x7ff0000000000000) for i in range(25000)]:
 ns=[-2**63,-4096,-2048,-1075,-1074,-1023,-1022,-969,-53,-1,0,1,53,969,1023,1024,2048,4096,2**63-1] if u in edges else [rng.randint(-4096,4096),-1023,-1074]
 for sign in [0,1<<63]:
  for n in ns:
   x=value(u|sign)
   try:w=bits(math.ldexp(x,n))
   except OverflowError:w=bits(math.copysign(math.inf,x))
   got=f(u|sign,n);nchecks+=1
   if got!=w:fail.append(dict(fn='scalbn',args=[u|sign,n],actual=got,expected=w))
print('scalbn',nchecks,len(fail),flush=True)
h=kernel('roots','hypot',['u64','u64']);hc=0
for i in range(100000):
 u,v=(rng.randrange(1,10000),rng.randrange(1,10000)) if i<50000 else (rng.randrange(0x7ff0000000000000),rng.randrange(0x7ff0000000000000))
 x,y=value(u),value(v);w=math.hypot(x,y);got=value(h(u,v));hc+=1
 if math.isfinite(w) and abs(got-w)>8e-16*w:fail.append(dict(fn='hypot',args=[u,v],actual=bits(got),expected=bits(w)))
print('hypot',hc,len(fail),flush=True)
out=dict(scalbn_checks=nchecks,hypot_checks=hc,failures=fail[:100],failure_count=len(fail),meta=meta,oracle='Python math.ldexp/math.hypot; actual Kru compiled machine functions via mapped entrypoint')
(D/'scalar-review.json').write_text(json.dumps(out,indent=2)+'\n')
