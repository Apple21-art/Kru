#!/usr/bin/env python3
"""Independent R164 pipeline/Merkle review. Writes generated binaries to build only."""
from pathlib import Path
import hashlib,json,os,random,re,signal,struct,subprocess as sp
R=Path(__file__).resolve().parents[4]
D=R/'build/review-pipeline';D.mkdir(parents=True,exist_ok=True)
REPORT=Path(__file__).with_name('results.json')
H=lambda b:hashlib.sha256(b).digest()
MASK=(1<<64)-1
ROWS=[]
def run(args,data=None):return sp.run([str(x) for x in args],input=data,capture_output=True,timeout=30)
def good(args,data=None):
 p=run(args,data);assert p.returncode==0,(args,p.returncode,p.stderr[-2000:]);return p.stdout

def build_stages():
 for name,folder in [('source37','frontend'),('ssa37','ssa'),('machine37','machine')]:
  good(['as','--64','-I',R,'-o',D/(name+'.o'),R/'compiler'/folder/(name+'.S')])
  flags=['-s'] if name=='source37' else ['-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu']+(['--rosegment'] if name=='ssa37' else [])
  good(['ld',*flags,'-o',D/(name+'.elf'),D/(name+'.o')])
  assert (D/(name+'.elf')).read_bytes()==(R/'compiler/prebuilt'/('kru-'+name+'.elf')).read_bytes(),name
def execute(b,name):
 p=D/name;p.write_bytes(b);p.chmod(0o755);q=run([p]);assert q.returncode==0,(name,q.returncode,q.stderr)
def source_wire(src):
 h=good([D/'source37.elf','--typed'],src.encode());s=good([D/'ssa37.elf'],h);return h,s

def optimizer_execution():
 # Full-width independent bigint expectations, both operands varying, with
 # duplicate expressions, consumed-before/after overwrites and branch joins.
 rng=random.Random(0x164C0DE)
 for trial in range(24):
  a,b,c=[rng.getrandbits(64) for _ in range(3)]
  f='fn f(a:u64,b:u64,c:u64,k:u64)->u64{let p:=mul_hi_u64(a,b);let q:=mul_hi_u64(a,b);let t:=mul_hi_u64(p,c);var x:=p;if k==0u64{x=mul_hi_u64(q,b)}else{x=mul_hi_u64(c,a)}ret x^t^q^a^b^c}\n'
  prefix='pub fn main()->i32{'
  for k in (0,1):
   p=(a*b)>>64;t=(p*c)>>64;x=(p*b)>>64 if k==0 else (c*a)>>64;want=x^t^p^a^b^c
   prefix+=f'assert_equal(f({a}u64,{b}u64,{c}u64,{k}u64),{want}u64);'
  src=f+prefix+'ret 0}'
  h,s=source_wire(src)
  for mode in ['', '--experimental-ssa-demand','--experimental-ssa-cse']:
   m=good([D/'ssa37.elf',*([mode] if mode else [])],s)
   execute(good([D/'machine37.elf'],m),f'opt-{trial}-{mode[2:]}')
  transformed=good([D/'ssa37.elf','--experimental-effects'],h)
  execute(good([D/'machine37.elf'],good([D/'ssa37.elf'],transformed)),f'effects-{trial}')
 ROWS.append(dict(case='independent-source-biginteger-optimizer-execution',programs=24,native_executions=96,branches_per_execution=2,status='PASS'))

def rec(op,d=0,a=0,b=0,k=0):return struct.pack('<4BI',op,d,a,b,k&MASK&0xffffffff)
def direct_machine():
 rng=random.Random(0x164BEE);cases=0
 for trial in range(24):
  a,b=rng.getrandbits(64),rng.getrandbits(64)
  for dst in (0,1,2):
   ins=[]
   def const(v,x):
    ins.extend([rec(25,v,k=x>>32),rec(1,v+1,k=x&0xffffffff),rec(26,v+1,a=v+1,b=30),rec(28,v,a=v,b=v+1)])
   # AND makes low32 sign-independent; Machine26=AND64,28=OR64.
   # Use one shared 0xffffffff mask made from a positive 0x7fffffff + itself +1.
   ins.extend([rec(1,30,k=0x7fffffff),rec(2,30,30,30),rec(1,31,k=1),rec(2,30,30,31)])
   const(0,a);const(2,b);want=(a*b)>>64;const(20,want)
   # Operand IDs 0 and 2; cover overwrite left/right and disjoint result.
   target={0:0,1:2,2:4}[dst]
   ins.append(rec(60,target,0,2))
   ins.extend([rec(9,40,target,20),rec(1,41,k=1),rec(27,42,40,41),rec(6,42)])
   types=bytearray(256)
   for v in (0,1,2,3,4,20,21,30,31):types[v]=3
   for v in (40,41,42):types[v]=3
   n=len(ins);m=b'KRMACH62'+struct.pack('<IIHHI',1,n,0,n,0)+b''.join(ins)+b'KRMTYP62'+struct.pack('<II',1,n)+bytes([3])+bytes(16)+types+bytes(1)
   execute(good([D/'machine37.elf'],m),f'mir-alias-{trial}-{dst}');cases+=1
 ROWS.append(dict(case='independent-mutable-Machine-dst-alias',cases=cases,status='PASS'))

def legacy_hir(callers,calls,extra_calls=0,extra_ops=0):
 funcs=[]
 for f in range(64):
  if f==63:ins=[rec(1,16,k=1),rec(2,17,0,16),rec(6,17)]
  elif f<callers:
   ins=([rec(1,i,k=1) for i in range(16)] if f==0 else [])
   ins+=[rec(5,16,63,0,16)]*(calls+(extra_calls if f==0 else 0))
   if f==0:ins+=[rec(2,16,16,0)]*extra_ops
   ins+=[rec(6,16)]
  else:ins=[rec(6,0)]
  funcs.append(ins)
 n=sum(map(len,funcs));off=0;table=[]
 for f,ins in enumerate(funcs):
  table.append(struct.pack('<HHI',off,len(ins),0 if f==0 else 16));off+=len(ins)
 return b'KRHIR059'+struct.pack('<II',64,n)+b''.join(table)+b''.join(b''.join(x) for x in funcs)+b'KRHTYP59'+struct.pack('<II',64,n)+bytes([3])*64+(bytes([3])*254+bytes(2))*64

def capacity_boundaries():
 cases=[]
 for label,params,wantbytes,wantmax,exitcode in [
  ('exact-per-function-511',(1,29,0,1),22688,511,3),
  ('exact-buffer-32768',(17,6,1,3),32768,None,5)]:
  h=legacy_hir(*params);ss=good([D/'ssa37.elf'],h);m=good([D/'ssa37.elf'],ss)
  assert m[:8]==b'KRMAC161' and len(m)==wantbytes,(label,len(m))
  f,n=struct.unpack_from('<II',m,8);maximum=max(struct.unpack_from('<H',m,18+i*8)[0] for i in range(f))
  if wantmax:assert maximum==wantmax,(label,maximum)
  b=good([D/'machine37.elf'],m);path=D/label;path.write_bytes(b);path.chmod(0o755);q=run([path]);assert q.returncode==exitcode,(label,q)
  cases.append(dict(case=label,HIR_records=struct.unpack_from('<I',h,12)[0],Machine_records=n,Machine_bytes=len(m),max_function_records=maximum,status='PASS'))
 for label,params in [('per-function-512',(1,29,0,2)),('buffer-one-record-over',(17,6,1,4))]:
  h=legacy_hir(*params);ss=good([D/'ssa37.elf'],h);q=run([D/'ssa37.elf'],ss);assert q.returncode==1 and not q.stdout,(label,q)
  cases.append(dict(case=label,exit=q.returncode,stdout_bytes=len(q.stdout),status='PASS'))
 ROWS.append(dict(case='hand-built-legacy-HIR-capacity-boundaries',checks=cases,status='PASS'))

def merkle_control():
 d=R/'build/evidence/pack164-format-control';raw=(d/'math164.kpack').read_bytes();cat=json.loads((d/'catalog.json').read_text())
 magic,v,n,l,main,di,de,first,size,budget=struct.unpack_from('<8s4I5Q',raw)
 assert (magic,v,n,l,main,di,de,first,size)==(b'KRUPK164',3,154,256,1,64,9920,9920,len(raw))
 depth=l.bit_length()-1;bot=min(2,depth);up=depth-bot
 leaves=[];entries=[];bodies=[];arena=0
 for i in range(n):
  e=raw[64+64*i:128+64*i];off,bl,code,co,nr,argc,lo,hi,fl,u=struct.unpack_from('<Q8IQ',e)
  assert fl in (0,2) and e[48:]==bytes(16)
  assert co==16+8*nr and bl==co+code+32*bot+(32*up if fl else 0)
  assert off%16==0 and first<=off<off+bl<=size and first<=u<=u+32*up<=size
  assert (u+32*up==off+bl) if fl else (u+32*up<=off or u>=off+bl)
  body=raw[off:off+co+code];assert body[:16]==b'KRBK0164'+struct.pack('<II',i,0)
  leaf=H(b'\0'+struct.pack('<I',i)+e+body);leaves.append(leaf);entries.append((off,bl,co,code,u));bodies.append(body);arena+=(len(body)+15)&~15
 leaves.extend(H(b'\2'+struct.pack('<I',i)) for i in range(n,l))
 def root(xs):
  if len(xs)==1:return xs[0]
  h=len(xs)//2;return H(b'\1'+root(xs[:h])+root(xs[h:]))
 expected=root(leaves);assert expected.hex()==cat['root'] and arena==budget
 for i,(off,bl,co,code,u) in enumerate(entries):
  p=raw[off+co+code:off+co+code+32*bot]+raw[u:u+32*up]
  z=leaves[i]
  for level in range(depth):
   sib=p[level*32:level*32+32];z=H(b'\1'+(sib+z if (i>>level)&1 else z+sib))
  assert z==expected
 old=R.parent/'Kru-R163-Baseline/runtime/pack163';oldraw=(old/'math163.kpack').read_bytes();oldcat=json.loads((old/'catalog.json').read_text())
 for body,e in zip(bodies,oldcat['entries']):
  off=e['file_offset'];assert body[8:]==oldraw[off+8:off+e['code_offset']+e['code_bytes']]
 assert (d/'provider.elf').read_bytes()==(old/'provider.elf').read_bytes()
 ROWS.append(dict(case='independent-recursive-Merkle-and-frozen-stencil-proof',leaves=n,all_paths=154,depth=depth,scratch_max_bytes=depth*32,pack_bytes=size,stencil_payload_bytes=sum(x[3] for x in entries),status='PASS'))

def final_pins_and_importer():
 pinned=R/'compiler/prebuilt/kru-ssa37.elf';b=pinned.read_bytes()
 off=struct.unpack_from('<Q',b,32)[0];size,n=struct.unpack_from('<HH',b,54)
 segments=[];stack=None
 for i in range(n):
  kind,flags,fpos,va,pa,fs,ms,al=struct.unpack_from('<II6Q',b,off+i*size)
  if kind==1:segments.append(dict(flags=flags,start=va,end=va+ms,file_start=fpos,file_bytes=fs))
  elif kind==0x6474e551:stack=flags
 assert stack==6 and sorted(x['flags'] for x in segments)==[4,5,6]
 for i,a in enumerate(segments):
  assert a['flags']&3!=3
  for c in segments[i+1:]:
   # Separate OS pages ensure no permission union creates writable text.
   assert ((a['end']+4095)&~4095)<=c['start']//4096*4096 or ((c['end']+4095)&~4095)<=a['start']//4096*4096
 image=R/'compiler/prebuilt/kru-image.elf';target=D/'ssa-materialized';target.mkdir(exist_ok=True)
 material=good([image,'--exec',target,'ssa-r2.elf'],(R/'compiler/ssa/ssa37.bundle.hex').read_bytes())
 assert (target/'ssa-r2.elf').read_bytes()==b
 d=D/'importer';src=d/'main.kru';flat=d/'flat.kru'
 good(['bash','-c','root=$1; source "$root/tools/modules/resolve.sh"; kru_resolve_source "$2" "$3"','_',R,src,flat])
 text=flat.read_text();assert 'az.x,pair::x(2u64)' in text and 'az::x' not in text,text
 modes=[]
 for mode in ('fast-build','build','object'):
  good([R/'kru',mode,src,d/('out-'+mode)])
  if mode!='object':assert run([d/('out-'+mode)]).returncode==0
  modes.append(mode)
 ROWS.append(dict(case='final-SSA-pin-R2-layout-and-importer-retest',SSA_sha256=H(b).hex(),ELF_bytes=len(b),binary_bundle_bytes=len(bytes.fromhex((R/'compiler/ssa/ssa37.bundle.hex').read_text())),R2_materialized_identical=True,PT_LOAD=segments,GNU_STACK_flags=stack,importer_suffix_repro_modes=modes,status='PASS'))

def main():
 build_stages();optimizer_execution();direct_machine();capacity_boundaries();merkle_control();final_pins_and_importer()
 report=dict(status='PASS',checks=ROWS,production_sources={str(p.relative_to(R)):H(p.read_bytes()).hex() for p in [R/'compiler/frontend/source37.S',R/'compiler/ssa/ssa37.S',R/'compiler/ssa/ssa_demand.S',R/'compiler/ssa/rewrite_prune.S',R/'compiler/machine/machine37.S',R/'compiler/pack164/loader.S',R/'tools/development/build_pack164.py']})
 REPORT.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
if __name__=='__main__':main()
