#!/usr/bin/env python3
"""Development-only span, error atomicity, page-boundary and ABI observer."""
import ctypes as C
import json
import os
import pathlib
import resource
import signal
import sys
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
lib = C.CDLL(str(pathlib.Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT/'tests/r164/.qr164.so'))
P, Z = C.POINTER(C.c_double), C.c_size_t
ptr = lambda x: x.ctypes.data_as(P)
fn = {k: getattr(lib, 'kru_sci164_qr_'+k) for k in ['factor','solve','apply','thin_q']}
fn['factor'].argtypes = [P,Z,Z,P,Z,P,Z,P,Z]
fn['solve'].argtypes = [P,P,Z,Z,P,P,Z,P,Z]
fn['apply'].argtypes = [P,P,Z,Z,P,C.c_int,P,Z,P,Z]
fn['thin_q'].argtypes = [P,P,Z,Z,P,Z,P,Z]
for fun in fn.values(): fun.restype = C.c_int

a = np.array([[1.,2.],[2.,-1.],[.5,3.]])
qr, tau, scratch = np.zeros(6), np.zeros(2), np.zeros(8)
assert fn['factor'](ptr(a),3,2,ptr(qr),6,ptr(tau),2,ptr(scratch),8)==0
b = np.array([.3,.7,-.5])
out, tauout, work = np.full(32,123.), np.full(32,124.), np.full(40,125.)
base = {
 'factor':[ptr(a),3,2,ptr(out),6,ptr(tauout),2,ptr(work),8],
 'solve':[ptr(qr),ptr(tau),3,2,ptr(b),ptr(out),2,ptr(work),3],
 'apply':[ptr(qr),ptr(tau),3,2,ptr(b),1,ptr(out),3,ptr(work),3],
 'thin_q':[ptr(qr),ptr(tau),3,2,ptr(out),6,ptr(work),6]}
meta = {
 'factor': {'dim':(1,2),'caps':[(4,6),(6,2),(8,8)],'ptrs':[0,3,5,7],'mut':[(3,4,6),(5,6,2),(7,8,8)],'inputs':[(0,6)]},
 'solve': {'dim':(2,3),'caps':[(6,2),(8,3)],'ptrs':[0,1,4,5,7],'mut':[(5,6,2),(7,8,3)],'inputs':[(0,6),(1,2),(4,3)]},
 'apply': {'dim':(2,3),'caps':[(7,3),(9,3)],'ptrs':[0,1,4,6,8],'mut':[(6,7,3),(8,9,3)],'inputs':[(0,6),(1,2),(4,3)]},
 'thin_q': {'dim':(2,3),'caps':[(5,6),(7,6)],'ptrs':[0,1,4,6],'mut':[(4,5,6),(6,7,6)],'inputs':[(0,6),(1,2)]}}
checks, tail_checks, readonly_checks = 0, 0, 0
observations = []
tracked = [a,qr,tau,b,out,tauout]
def error(name,args,status,extra=()):
 global checks
 out.fill(123.); tauout.fill(124.)
 arrays = tracked+list(extra)
 before = [x.tobytes() for x in arrays]
 got = fn[name](*args)
 assert got==status,(name,got,status)
 assert [x.tobytes() for x in arrays]==before,(name,'non-atomic output/input')
 checks += 1
 observations.append((name,args.copy(),status))

for name,args in base.items():
 spec=meta[name]; mi,ni=spec['dim']
 for m,n in [(0,1),(2,0),(1,2),(2**63,2),(2**61,1),(2**64-1,2)]:
  z=args.copy();z[mi]=m;z[ni]=n;error(name,z,-1)
 for ci,needed in spec['caps']:
  for cap in [0,needed-1]:
   z=args.copy();z[ci]=cap;error(name,z,-3)
  for cap in [2**61,2**64-1]:
   z=args.copy();z[ci]=cap;error(name,z,-1)
 for pi in spec['ptrs']:
  for address in [0,1,2**64-8]:
   z=args.copy();z[pi]=C.cast(C.c_void_p(address),P);error(name,z,-1)
 for pi,_,_ in spec['mut']:
  for pj in spec['ptrs']:
   if pi==pj:continue
   z=args.copy();z[pi]=z[pj];error(name,z,-2)
 # Alias only in a capacity tail, for every mutable span against every peer.
 backing=np.full(256,17.)
 for pi,ci,needed in spec['mut']:
  for pj in spec['ptrs']:
   if pi==pj:continue
   z=args.copy();z[pi]=ptr(backing);z[ci]=needed+8
   z[pj]=C.cast(backing.ctypes.data+(needed+7)*8,P)
   error(name,z,-2,(backing,))
 for pi,count in spec['inputs']:
  bad=np.zeros(count)
  for val in [float('nan'),float('inf'),-float('inf')]:
   bad[-1]=val;z=args.copy();z[pi]=ptr(bad);error(name,z,-4,(bad,))
 # Capacity tails are neither read nor written. NaN tails poison overreads.
 for pi,ci,needed in spec['mut']:
  fresh=np.full(needed+5,np.nan);z=args.copy();z[pi]=ptr(fresh);z[ci]=len(fresh)
  before=fresh[needed:].tobytes();assert fn[name](*z)==0,name
  assert fresh[needed:].tobytes()==before,name
  tail_checks+=1
 for pi,count in spec['inputs']:
  original=np.ctypeslib.as_array(args[pi],shape=(count,))
  fresh=np.concatenate([original,np.full(5,np.nan)])
  z=args.copy();z[pi]=ptr(fresh);saved=fresh.tobytes()
  assert fn[name](*z)==0,name
  assert fresh.tobytes()==saved,name
  tail_checks+=1
 if name!='factor':
  # Read-only inputs may overlap each other: all finite, correctly sized spans.
  z=args.copy();z[1]=z[0]
  if name!='thin_q':z[4]=z[0]
  assert fn[name](*z)==0,name
  readonly_checks+=1
for trans in [-1,2,2**31-1]:
 z=base['apply'].copy();z[5]=trans;error('apply',z,-1)
singular=qr.copy();singular[3]=-0.
z=base['solve'].copy();z[0]=ptr(singular);error('solve',z,-5,(singular,))
huge=np.array([[1.7e308],[1.7e308]])
z=base['factor'].copy();z[:3]=[ptr(huge),2,1];error('factor',z,-6,(huge,))
synthetic_qr=np.full(6,1e308);synthetic_tau=np.full(2,1e308)
for name in ['solve','apply','thin_q']:
 z=base[name].copy();z[0]=ptr(synthetic_qr);z[1]=ptr(synthetic_tau)
 error(name,z,-6,(synthetic_qr,synthetic_tau))

# Bound exact logical spans by an inaccessible page in both directions.
libc=C.CDLL(None)
libc.mmap.restype=C.c_void_p
libc.mmap.argtypes=[C.c_void_p,Z,C.c_int,C.c_int,C.c_int,C.c_long]
libc.mprotect.argtypes=[C.c_void_p,Z,C.c_int]
libc.munmap.argtypes=[C.c_void_p,Z]
page=4096;guards=[]
def guarded(vals,at_end):
 vals=np.asarray(vals,dtype=np.float64).reshape(-1)
 address=libc.mmap(None,3*page,0,0x22,-1,0);assert address!=C.c_void_p(-1).value
 assert libc.mprotect(C.c_void_p(address+page),page,3)==0
 start=address+2*page-len(vals)*8 if at_end else address+page
 array=np.ctypeslib.as_array((C.c_double*len(vals)).from_address(start));array[:]=vals
 guards.append(address);return array
guard_operations=0
for at_end in [False,True]:
 for name,args in base.items():
  z=args.copy()
  for pi,count in meta[name]['inputs']:
   z[pi]=ptr(guarded(np.ctypeslib.as_array(args[pi],shape=(count,)),at_end))
  for pi,ci,count in meta[name]['mut']:
   z[pi]=ptr(guarded(np.zeros(count),at_end));z[ci]=count
  assert fn[name](*z)==0,name
  guard_operations+=1
 # Negative control: a one-double access outside either boundary must fault.
 probe=guarded(np.ones(1),at_end)
 child=os.fork()
 if child==0:
  resource.setrlimit(resource.RLIMIT_CORE,(0,0))
  address=probe.ctypes.data+(8 if at_end else -8)
  C.c_uint64.from_address(address).value
  os._exit(1)
 _,status=os.waitpid(child,0)
 assert os.WIFSIGNALED(status) and os.WTERMSIG(status)==signal.SIGSEGV
for address in guards:assert libc.munmap(C.c_void_p(address),3*page)==0

# Observe nonvolatile registers and all MXCSR bits for every status class.
obs=lib.qr_abi_call
obs.argtypes=[C.c_void_p,C.POINTER(C.c_uint64),C.c_uint,C.c_uint,C.POINTER(C.c_int)]
obs.restype=C.c_int
negative_status=C.c_int()
negative_mask=obs(C.cast(lib.qr_abi_negative_control,C.c_void_p),
 (C.c_uint64*10)(),0,0x1f80,C.byref(negative_status))
assert negative_mask==127 and negative_status.value==0,negative_mask
selected={(name,status):(name,args,status) for name,args,status in observations}
for name,args in base.items():selected[name,0]=(name,args,0)
abi_checks=0
for name,args,expected in selected.values():
 for mx in [0x1f80|flags for flags in range(64)]+[0x9f80,0x3f80,0x5f80,0x7f80,0x1fc0,0x1f00]:
  raw=[x if isinstance(x,int) else C.cast(x,C.c_void_p).value for x in args]
  aa=(C.c_uint64*10)(*raw);status=C.c_int()
  before=[array.tobytes() for array in tracked]
  mask=obs(C.cast(fn[name],C.c_void_p),aa,len(args),mx,C.byref(status))
  assert mask==0,(name,mx,mask)
  assert status.value==(expected if mx&0xffc0==0x1f80 else -1),(name,mx,status.value,expected)
  if status.value<0:
   assert before==[array.tobytes() for array in tracked],(name,mx,'error output/input mutation')
  abi_checks+=1
print(json.dumps({'error_atomicity_cases':checks,'capacity_input_tail_checks':tail_checks,
 'readonly_overlap_cases':readonly_checks,'guard_page_operations':guard_operations,
 'abi_mxcsr_cases':abi_checks,'guard_negative_controls':2,
 'abi_negative_control_mask':negative_mask,'production_stack_max_bytes':576}))
