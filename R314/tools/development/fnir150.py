"""Independent development reference for native function-local SSA wire v1."""
import struct as T,hashlib
from . import fnir149
MAGIC=b'KRFN0150'
def u(b,p):
 if p<0 or p+4>len(b):raise ValueError('truncated field')
 return T.unpack_from('<I',b,p)[0]
def put(b,p,v):T.pack_into('<I',b,p,v)
def layout(b):
 if len(b)<32 or b[:8] not in [b'KRSSA059',b'KRSSA062']:raise ValueError('typed SSA required')
 h,nn,np,high,total,res=T.unpack_from('<6I',b,8);nf=u(b,40)
 if not 1<=nf<=64 or not 1<=nn<=511 or not 2048<=high<=2560 or np>high-2048 or total!=len(b) or res:raise ValueError('SSA counts')
 if h!=16+8*nf+8*nn+16+257*nf+(nf if b[:8]==b'KRSSA062' else 0):raise ValueError('HIR length')
 if b[32:40]!=(b'KRHIR062' if b[:8]==b'KRSSA062' else b'KRHIR059') or u(b,44)!=nn:raise ValueError('HIR generation/count')
 desc=[];first=0
 for f in range(nf):
  a,n,p=T.unpack_from('<HHI',b,48+8*f)
  if a!=first or not n or p>16:raise ValueError('partition')
  first+=n;desc.append((a,n,p))
 if first!=nn:raise ValueError('partition end')
 nodes=32+h;pos=nodes+96*nn;phis=[]
 for i in range(np):
  edges=u(b,pos+12);end=pos+16+8*edges
  if edges>512 or end>len(b):raise ValueError('PHI extent')
  phis.append(pos);pos=end
 if pos+24+nn+16*nf+high-2048!=len(b):raise ValueError('suffix extent')
 return h,nn,np,high,desc,nodes,phis

def transform(raw,meta,decode):
 b=bytearray(raw);h,nn,np,high,desc,nodes,phis=layout(b);nf=len(desc);groups=[[] for _ in desc];forward={}
 def owner(n):
  for f,(a,c,p) in enumerate(desc):
   if a<=n<a+c:return f
  raise ValueError('node owner')
 if not decode:meta=[(owner(u(b,p+4)),u(b,p)) for p in phis]
 if len(meta)!=np:raise ValueError('PHI mapping length')
 for f,pid in meta:
  if not 0<=f<nf or not 2048<=pid<high or pid in forward:raise ValueError('PHI map')
  forward[pid]=(f,len(groups[f])+1);groups[f].append(pid)
 def ctrl(v,f):
  a,n,p=desc[f]
  if decode:
   k=v&0xfffffff
   if v>>28!=1 or not 1<=k<=n:raise ValueError('local control identity')
   return a+k-1
  if not a<=v<a+n:raise ValueError('cross-function CFG edge')
  return 0x10000000|v-a+1
 def val(v,f):
  if not v:return 0
  a,n,p=desc[f]
  if decode:
   tag,k=v>>28,v&0xfffffff
   if not k:raise ValueError('zero tagged identity')
   if tag==1 and k<=n:return a+k
   if tag==2 and k<=p:return 1024+16*f+k-1
   if tag==3 and k<=len(groups[f]):return groups[f][k-1]
   raise ValueError('local value identity')
  if v<1024:
   if not a<v<=a+n:raise ValueError('cross-function instruction')
   return 0x10000000|v-a
  if v<2048:
   k=v-1024-16*f
   if not 0<=k<p:raise ValueError('cross-function parameter')
   return 0x20000000|k+1
  if v not in forward or forward[v][0]!=f:raise ValueError('cross-function PHI')
  return 0x30000000|forward[v][1]
 for f,(a,n,params) in enumerate(desc):
  for index in range(n):
   off=nodes+(a+index)*96;op=u(b,off+4)
   if not op:continue
   ordinal=u(b,off)
   if ordinal!=(index if decode else a+index):raise ValueError('node ordinal')
   put(b,off,a+index if decode else index)
   for k in [8,12]:put(b,off+k,val(u(b,off+k),f))
   if op in [5,41]:
    if u(b,off+24)>16:raise ValueError('argument count')
    for k in range(16):put(b,off+32+4*k,val(u(b,off+32+4*k),f))
   else:put(b,off+16,val(u(b,off+16),f))
   if op in [7,8]:put(b,off+20,ctrl(u(b,off+20),f))
 for off,(f,pid) in zip(phis,meta):
  expected=0x30000000|forward[pid][1]
  if u(b,off)!=(expected if decode else pid):raise ValueError('PHI identity order')
  put(b,off,pid if decode else expected);put(b,off+4,ctrl(u(b,off+4),f))
  for k in range(u(b,off+12)):
   p=off+16+8*k;pred=u(b,p)
   put(b,p,511 if decode and pred==0xffffffff else 0xffffffff if not decode and pred==511 else ctrl(pred,f));put(b,p+4,val(u(b,p+4),f))
 return bytes(b),meta,[(a,n,p,len(groups[f])) for f,(a,n,p) in enumerate(desc)]

def pack_ssa(raw):
 fnir149.parse_ssa(raw);h,nn,np,high,desc,nodes,phis=layout(raw);local,meta,dirs=transform(raw,None,False);size=72+16*len(desc)+8*np+len(raw)
 return T.pack('<8s8I',MAGIC,1,len(desc),nn,np,h,size,len(raw),0)+hashlib.sha256(raw).digest()+b''.join(T.pack('<4I',*d) for d in dirs)+b''.join(T.pack('<2I',*m) for m in meta)+local

def unpack_ssa(blob):
 if len(blob)<72:raise ValueError('short container')
 magic,version,nf,nn,np,h,total,old,res=T.unpack_from('<8s8I',blob)
 if magic!=MAGIC or version!=1 or res or not 1<=nf<=64 or not 1<=nn<=511 or np>512 or not 32<=old<=1048576 or total!=len(blob) or total!=72+16*nf+8*np+old:raise ValueError('outer header')
 dirs=[T.unpack_from('<4I',blob,72+16*f) for f in range(nf)];meta=[T.unpack_from('<2I',blob,72+16*nf+8*i) for i in range(np)];raw=blob[72+16*nf+8*np:];restored,_,actual=transform(raw,meta,True)
 if actual!=dirs or u(restored,8)!=h or u(restored,12)!=nn or u(restored,16)!=np:raise ValueError('directory agreement')
 if hashlib.sha256(restored).digest()!=blob[40:72]:raise ValueError('identity digest')
 fnir149.parse_ssa(restored);return restored
