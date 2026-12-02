"""Typed IR builder and independent exact-byte loop-program oracle.
No native export or code-generation data is used to compute expectations.
"""
import struct

class Packet:
 def __init__(self):self.records=[];self.tags=[];self.labels={};self.fixups=[]
 def var(self,tag=1):self.tags.append(tag);return len(self.tags)-1
 def emit(self,op,d=0,a=0,b=0,imm=0):self.records.append((op,d,a,b,imm));return d
 def label(self,name):self.labels[name]=len(self.records)
 def jump(self,name,cond=None):
  self.fixups.append((len(self.records),name));self.emit(7 if cond is None else 8,a=cond or 0)
 def const(self,value,tag=1,d=None):
  d=self.var(tag) if d is None else d;w=64 if tag in (2,3) else 32;value&=(1<<w)-1
  if w==32:self.emit(1,d,imm=value);return d
  if value<2**31 or value>=2**64-2**31:self.emit(1,d,imm=value&0xffffffff);return d
  # Base 2^16 construction, all low limbs positive signed immediates.
  self.emit(1,d,imm=value>>48);sh=self.var(tag);lo=self.var(tag);self.emit(1,sh,imm=16)
  for shift in (32,16,0):
   self.emit(29,d,d,sh);self.emit(1,lo,imm=(value>>shift)&65535);self.emit(28,d,d,lo)
  return d
 def bytes(self,value):
  """Observe ALL bits using typed comparisons, never an illegal narrowing."""
  tag=self.tags[value];w=64 if tag in (2,3) else 32
  mask=self.const(1,tag);zero=self.const(0,tag);one=self.const(1,tag);bit=self.const(1);byte=self.const(0);scale=self.const(1);tmp=self.var(tag);yes=self.var();out=self.var()
  for i in range(w):
   self.emit(1,scale,imm=1<<(i%8));self.emit(26 if w==64 else 19,tmp,value,mask)
   self.emit(9,yes,tmp,zero);self.emit(20,yes,yes,bit);self.emit(4,yes,yes,scale);self.emit(2,byte,byte,yes)
   if i!=w-1:self.emit(29 if w==64 else 22,mask,mask,one)
   if i%8==7:self.emit(38,out,byte);self.emit(1,byte,imm=0)
 def finish(self):
  records=self.records[:]
  for i,name in self.fixups:
   op,d,a,b,_=records[i];records[i]=(op,d,a,b,self.labels[name])
  n=len(records)
  return b'KRMIR242'+struct.pack('<6I',1,n,0,n,0,0)+b''.join(struct.pack('<BBH4I',op,0,0,d,a,b,imm&0xffffffff) for op,d,a,b,imm in records)+b'KRMTYP42'+struct.pack('<II',1,n)+bytes([1])+bytes(16)+struct.pack('<I',len(self.tags))+bytes(self.tags)+b'\0'

def affine(x,m,a,n,w):
 # Matrix powers, independent of the native affine-composition routine.
 mod=1<<w
 def mm(a,b):return tuple(sum(a[i*2+k]*b[k*2+j] for k in range(2))%mod for i in range(2) for j in range(2))
 r=(1,0,0,1);b=(m%mod,a%mod,0,1)
 while n:
  if n&1:r=mm(r,b)
  b=mm(b,b);n//=2
 return (r[0]*x+r[1])%mod

def program(tag,seeds,start,end,kind,params,*,pressure=0,exit_first=False,step=1,commute=False,join="|",reverse=False):
 p=Packet();w=64 if tag in (2,3) else 32;mask=(1<<w)-1
 select=p.var();p.emit(43,select);live=[p.var() for _ in range(pressure)]
 for r in live:p.emit(43,r)
 signatures=[p.var() for _ in live];salt=p.const(0xdeadbeef)
 for r,sig in zip(live,signatures):p.emit(20,sig,r,salt)
 x=p.var(tag);iv=p.var();cmp=p.var();io=p.var();tmp=p.var(tag);tmp2=p.var(tag)
 p.jump('seed0',select);p.const(seeds[1],tag,x);p.jump('pre')
 p.label('seed0');p.const(seeds[0],tag,x)
 p.label('pre');p.const(start,1,iv);bound=p.const(end);one=p.const(step);marker=p.const(80);p.emit(38,io,marker)
 cs=[p.const(v,tag) for v in params];p.jump('head')
 def output():
  p.label('exit');marker=p.const(81);p.emit(38,io,marker);p.bytes(x);p.bytes(iv);p.emit(38,io,cmp)
  m=p.const(255);t=p.var()
  ok=p.var()
  for r,sig in zip(live,signatures):
   p.emit(20,t,r,salt);p.emit(9,ok,t,sig);p.jump('corrupt_live',ok);p.emit(19,t,r,m);p.emit(38,io,t)
  ret=p.const(19);p.emit(6,ret)
  p.label('corrupt_live');bad=p.const(7);p.emit(6,bad)
 if exit_first:output()
 p.label('head');p.emit(12,cmp,iv,bound);p.jump('exit',cmp)
 if kind=='affine':p.emit(4,tmp,x,cs[0]);p.emit(2,x,tmp,cs[1])
 elif kind=='bit':p.emit(26 if w==64 else 19,tmp,x,cs[0]);p.emit(27 if w==64 else 20,x,tmp,cs[1])
 elif kind=='bit_tree':
  p.emit(26 if w==64 else 19,tmp,x,cs[0]);p.emit(27 if w==64 else 20,tmp2,x,cs[1]);p.emit(28 if w==64 else 21,x,tmp,tmp2)
 elif kind in ('rot','bad_rotate'):
  p.emit(29 if w==64 else 22,tmp,x,cs[0]);p.emit(34 if w==64 else 41,tmp2,x,cs[1]);p.emit((28 if w==64 else 21) if join=='|' else (27 if w==64 else 20),x,tmp2 if reverse else tmp,tmp if reverse else tmp2)
 elif kind in ('xorshift','xorshift_const','sarxor','shift','masked_mix','or_bias','or_overlap','or_nonlinear','and_nonlinear'):
  shl=29 if w==64 else 22;shr=34 if w==64 else 41;xo=27 if w==64 else 20;an=26 if w==64 else 19;orr=28 if w==64 else 21;sar=30 if w==64 else 23
  if kind in ('xorshift','xorshift_const'):
   p.emit(shl,tmp,x,cs[0]);p.emit(xo,x,x,tmp);p.emit(shr,tmp,x,cs[1]);p.emit(xo,x,x,tmp);p.emit(shl,tmp,x,cs[2]);p.emit(xo,x,x,tmp)
   if kind=='xorshift_const':p.emit(xo,x,x,cs[3])
  elif kind=='sarxor':p.emit(sar,tmp,x,cs[0]);p.emit(xo,x,x,tmp)
  elif kind=='shift':p.emit(shr,x,x,cs[0])
  elif kind=='masked_mix':
   p.emit(an,tmp,x,cs[0]);p.emit(shl,tmp,tmp,cs[1]);p.emit(an,tmp2,x,cs[2]);p.emit(shr,tmp2,tmp2,cs[3]);p.emit(orr,x,tmp,tmp2);p.emit(xo,x,x,cs[4])
  elif kind in ('or_nonlinear','and_nonlinear'):
   p.emit(shl if kind=='or_nonlinear' else shr,tmp,x,cs[0]);p.emit(orr if kind=='or_nonlinear' else an,x,x,tmp)
  else:
   if kind=='or_overlap':
    one_bit=p.const(1,tag);p.emit(shl,tmp,x,one_bit);p.emit(xo,x,x,tmp)
   p.emit(an,tmp,x,cs[0]);p.emit(xo,tmp,tmp,cs[1]);p.emit(an,tmp2,x,cs[2]);p.emit(orr,x,tmp,tmp2)
 elif kind=='nonlinear':p.emit(4,x,x,x)
 elif kind=='effect':p.emit(38,io,marker);p.emit(2,x,x,cs[0])
 else:raise ValueError(kind)
 p.emit(2,iv,one if commute else iv,iv if commute else one);p.jump('head')
 if not exit_first:output()
 else:
  dead=p.const(0);p.emit(6,dead) # IR32 requires a terminating final RET, even for a dead tail.
 raw=p.finish();N=max((end-start+step-1)//step,0) if step>0 else 0 if start>=end else None
 def expected(data):
  if N is None:raise ValueError('unbounded induction has no finite test oracle')
  pick=(data[0] if data else -1)!=0;xval=seeds[pick]&mask;prefix=b'P'
  if kind=='affine':xval=affine(xval,*params,N,w)
  else:
   for _ in range(N):
    if kind=='bit':xval=(xval&params[0])^params[1]
    elif kind=='bit_tree':xval=(xval&params[0])|(xval^params[1])
    elif kind in ('rot','bad_rotate'):
     if any(v>=w for v in params):return 101,prefix
     xval=((xval<<params[0])|(xval>>params[1])) if join=="|" else ((xval<<params[0])^(xval>>params[1]))
    elif kind in ('xorshift','xorshift_const'):
     if any(v>=w for v in params[:3]):return 101,prefix
     xval=(xval^(xval<<params[0]))&mask;xval^=xval>>params[1];xval=(xval^(xval<<params[2]))&mask
     if kind=='xorshift_const':xval^=params[3]
    elif kind=='sarxor':
     if params[0]>=w:return 101,prefix
     sx=xval-(1<<w) if xval>=1<<(w-1) else xval;xval^=(sx>>params[0])&mask
    elif kind=='shift':
     if params[0]>=w:return 101,prefix
     xval>>=params[0]
    elif kind=='masked_mix':
     if params[1]>=w or params[3]>=w:return 101,prefix
     xval=((((xval&params[0])<<params[1])&mask)|((xval&params[2])>>params[3]))^params[4]
    elif kind in ('or_bias','or_overlap'):
     if kind=='or_overlap':xval=(xval^(xval<<1))&mask
     xval=((xval&params[0])^params[1])|(xval&params[2])
    elif kind=='or_nonlinear':xval|=(xval<<params[0])&mask
    elif kind=='and_nonlinear':xval&=xval>>params[0]
    elif kind=='nonlinear':xval=xval*xval
    elif kind=='effect':prefix+=b'P';xval+=params[0]
    xval&=mask
  final=(start+N*step)&0xffffffff
  rest=bytes(data[i+1] if i+1<len(data) else 255 for i in range(pressure))
  return 19,prefix+b'Q'+xval.to_bytes(w//8,'little')+final.to_bytes(4,'little')+b'\0'+rest
 return raw,expected
