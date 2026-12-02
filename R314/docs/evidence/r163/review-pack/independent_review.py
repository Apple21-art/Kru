#!/usr/bin/env python3
"""Independent raw-wire and immutable-R162 equivalence review; no production edits."""
from pathlib import Path
import hashlib,json,struct,subprocess as S,copy
R=Path(__file__).resolve().parents[4]
E=Path(__file__).resolve().parent
D=R/'build/review-pack163';D.mkdir(parents=True,exist_ok=True)
B=R.parent/'Kru-R162-Baseline'
H=lambda x:hashlib.sha256(x).digest()
A=lambda n:(n+15)&~15
SOURCE=(R/'compiler/pack163/loader.S').read_text()
report={}
def run(v):return S.run([str(x) for x in v],capture_output=True,timeout=5)
def wire(path):
 raw=path.read_bytes();h=struct.unpack_from('<8s4I5Q',raw);count=h[2];depth=h[3].bit_length()-1;bottom=min(depth,2) if h[1]==2 else depth
 out=[]
 for i in range(count):
  e=raw[64+64*i:128+64*i];off,n,cs,co,nr,argc,low,high,flags=struct.unpack_from('<Q8I',e)
  payload=raw[off:off+co+cs];code=payload[co:];rel=list(struct.iter_unpack('<II',payload[16:co]));assert len(rel)==nr
  out.append(dict(entry=e,offset=off,n=n,payload=payload,code=code,rel=rel,argc=argc,low=low,high=high,proof=raw[off+co+cs:off+n]))
 return raw,h,depth,bottom,out
raw,h,depth,bottom,rows=wire(R/'runtime/pack163/math163.kpack')
old,oh,od,ob,orows=wire(B/'runtime/pack162/math162.kpack')
assert len(rows)==len(orows)==154
# Regenerate the full authenticated tree from raw directory and payload bytes.
levels=[[H(b'\0'+struct.pack('<I',i)+rows[i]['entry']+rows[i]['payload']) if i<len(rows) else H(b'\2'+struct.pack('<I',i)) for i in range(h[3])]]
while len(levels[-1])>1:
 x=levels[-1];levels.append([H(b'\1'+x[i]+x[i+1]) for i in range(0,len(x),2)])
root=levels[-1][0]
inc=(R/'compiler/pack163/catalog.inc').read_text();embedded=bytes(map(int,inc.split('.Lpack_root:\n.byte ')[1].strip().split(',')))
assert root==embedded
for i,r in enumerate(rows):
 assert r['proof']==b''.join(levels[j][(i>>j)^1] for j in range(bottom))
 g=i//4;shared=raw[h[6]+g*(depth-bottom)*32:h[6]+(g+1)*(depth-bottom)*32]
 assert shared==b''.join(levels[j][(i>>j)^1] for j in range(bottom,depth))
 a=orows[i]
 for field in ('code','rel','argc','low','high'):assert r[field]==a[field],(i,field)
assert (R/'runtime/pack163/provider.elf').read_bytes()==(B/'runtime/pack162/provider.elf').read_bytes()
report['wire']=dict(status='PASS',leaf_proofs_checked=len(rows),shared_groups_checked=(len(rows)+3)//4,root=root.hex(),immutable_r162_payloads_and_metadata_equal=True,provider_ELF_equal=True)

def closure(ident,rr):
 order=[];seen=set()
 def visit(i):
  if i in seen:return
  seen.add(i);order.append(i)
  for _,t in rr[i]['rel']:visit(t)
 visit(ident);return order

def independent_emit(ident):
 order=closure(ident,orows);offset={};n=0
 for i in order:offset[i]=n;n+=A(len(orows[i]['code']))
 body=bytearray(n)
 for i in order:
  c=bytearray(orows[i]['code'])
  for p,t in orows[i]['rel']:struct.pack_into('<i',c,p,offset[t]-(offset[i]+p+4))
  body[offset[i]:offset[i]+len(c)]=c
 total=512+n
 eh=struct.pack('<16sHHIQQQI6H',b'\x7fELF\2\1\1\0'+bytes(8),3,62,1,176,64,0,0,64,56,2,0,0,0)
 ph=struct.pack('<II6Q',1,5,0,0,0,total,total,4096)+struct.pack('<II6Q',0x6474e551,6,0,0,0,0,0,16)
 shim=bytes.fromhex('488b3c24e8')+struct.pack('<i',512+offset[ident]-185)+bytes.fromhex('89c7b83c0000000f05')
 prefix=eh+ph+shim;assert len(prefix)==194
 return prefix+bytes(512-len(prefix))+body
emits=[]
for i,r in enumerate(rows):
 if not(i and r['argc']<=1 and 1<=r['low']<=4 and r['high']==0):continue
 new=run([R/'runtime/pack163/loader.elf','--emit',R/'runtime/pack163/math163.kpack',i]);before=run([B/'runtime/pack162/loader.elf','--emit',B/'runtime/pack162/math162.kpack',i])
 assert new.returncode==before.returncode==0
 expected=independent_emit(i);assert new.stdout==before.stdout==expected,i
 emits.append(dict(id=i,closure_functions=len(closure(i,rows)),bytes=len(expected),sha256=H(expected).hex()))
assert len(emits)==130
report['eligible_emits']=dict(status='PASS',count=len(emits),immutable_baseline=str(B),independently_reconstructed=True,cases=emits)

# A separate tiny origination routine for freshly pinned v2 catalogs.
def publish(name,rr,edit=None):
 d=D/name;d.mkdir(exist_ok=True);count=len(rr);leaves=1<<(count-1).bit_length();dep=leaves.bit_length()-1;bot=min(dep,2);up=dep-bot;ng=(count+3)//4;shared=64+64*count;off=shared+32*ng*up
 bodies=[];entries=[];placements=[];budget=0
 for i,r in enumerate(rr):
  c=r.get('code',bytes.fromhex('b807000000c3'));rels=r.get('rel',[])
  body=struct.pack('<8sII',r.get('magic',b'KRBK0163'),r.get('id',i),r.get('reserved',0))+b''.join(struct.pack('<II',*x) for x in rels)+c
  vals=[off,len(body)+32*bot,len(c),16+8*len(rels),len(rels),r.get('argc',0),r.get('low',0 if i==0 else 3),r.get('high',0),0]
  vals[:]=r.get('vals',vals)
  for k,v in r.get('entry',{}).items():vals[k]=v
  entries.append(struct.pack('<Q8I',*vals)+r.get('padding',bytes(24)));bodies.append(body);placements.append(off);off=A(off+len(body)+32*bot);budget+=A(len(body))
 lev=[[H(b'\0'+struct.pack('<I',i)+entries[i]+bodies[i]) if i<count else H(b'\2'+struct.pack('<I',i)) for i in range(leaves)]]
 while len(lev[-1])>1:
  z=lev[-1];lev.append([H(b'\1'+z[i]+z[i+1]) for i in range(0,len(z),2)])
 header=bytearray(struct.pack('<8s4I5Q',b'KRUPK163',2,count,leaves,1,64,shared,shared+32*ng*up,off,budget))
 if edit:edit(header)
 blob=bytearray(off);blob[:64]=header;blob[64:64+64*count]=b''.join(entries)
 for g in range(ng):blob[shared+32*g*up:shared+32*(g+1)*up]=b''.join(lev[j][((g*4)>>j)^1] for j in range(bot,dep))
 for i,(pos,body) in enumerate(zip(placements,bodies)):blob[pos:pos+len(body)+32*bot]=body+b''.join(lev[j][(i>>j)^1] for j in range(bot))
 (d/'pack').write_bytes(blob);(d/'catalog.inc').write_text('.section .rodata\n.Lpack_header: .byte '+','.join(map(str,header))+'\n.Lpack_root: .byte '+','.join(map(str,lev[-1][0]))+'\n')
 (d/'loader.S').write_text(SOURCE.replace('compiler/pack163/catalog.inc',str(d/'catalog.inc')))
 for cmd in (['as','--64','-I',R,'-o',d/'loader.o',d/'loader.S'],['ld','-s','-z','noexecstack','--build-id=none','-o',d/'loader',d/'loader.o']):
  p=run(cmd);assert p.returncode==0,p.stderr
 return d
base=[dict(code=bytes.fromhex('b83c000000bf650000000f05')),{}, {},dict(code=bytes.fromhex('b807000000c3e800000000e800000000'),rel=[(7,3),(12,2)])]
invalid={
 'target_count':dict(rel=[(7,4),(12,2)]),'target_max':dict(rel=[(7,0xffffffff)]),'offset_wrap':dict(rel=[(0xffffffff,1)]),'offset_end':dict(rel=[(13,1)]),'duplicate':dict(rel=[(7,1),(7,2)]),'overlap':dict(rel=[(7,1),(8,2)]),'descending':dict(rel=[(12,1),(7,2)]),
 'file_offset_wrap':dict(entry={0:0xfffffffffffffff0}),'file_offset_directory':dict(entry={0:64}),'file_offset_unaligned':dict(entry={0:321}),'code_offset_count_wrap':dict(entry={3:16,4:0x20000000}),'reloc_count_max':dict(entry={4:0xffffffff}),'code_empty':dict(code=b''),'code_size_max':dict(entry={2:0xffffffff}),'length_max':dict(entry={1:0xffffffff}),'code_offset_max':dict(entry={3:0xffffffff}),'code_offset_wrong':dict(entry={3:16}),
 'magic':dict(magic=b'KRBK0162'),'wrong_id':dict(id=2),'reserved':dict(reserved=1),'padding':dict(padding=b'\1'+bytes(23)),'flags':dict(entry={8:1}),'argc17':dict(argc=17),'low0':dict(low=0),'low7':dict(low=7),'high7':dict(high=7),'external_pair':dict(high=1),'external_sse':dict(low=5)}
for name,patch in invalid.items():
 rr=copy.deepcopy(base);rr[3].update(patch);d=publish(name,rr);p=run([d/'loader',d/'pack',3]);assert (p.returncode,p.stdout)==(1,b''),(name,p.returncode,p.stdout,p.stderr)
headers={'budget0':(56,'Q',0),'budget_over':(56,'Q',4194305),'budget_short':(56,'Q',16),'count0':(12,'I',0),'count257':(12,'I',257),'leaves3':(16,'I',3),'leaves512':(16,'I',512),'shared_off':(32,'Q',0),'payload_off':(40,'Q',0),'root_id':(20,'I',4),'version':(8,'I',1)}
for name,(pos,fmt,val) in headers.items():
 d=publish(name,copy.deepcopy(base),lambda h:struct.pack_into('<'+fmt,h,pos,val));p=run([d/'loader',d/'pack',3]);assert (p.returncode,p.stdout)==(1,b''),(name,p)
# Maximal IDs, group 63, cycle reservation, proof cache sibling and code compaction.
rr=[base[0]]+[dict(code=bytes.fromhex('b807000000c3e800000000'),rel=[(7,(i+1)%256)]) for i in range(1,256)]
d=publish('max256-cycle',rr);p=run([d/'loader',d/'pack',1]);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',7)),p
# Depth one and tiny three-pass compaction require no shared path.
d=publish('depth1',[base[0],{}]);p=run([d/'loader',d/'pack',1]);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',7)),p
report['fresh_root_catalogs']=dict(status='PASS',independent_originator=True,malformed_rejections=len(invalid)+len(headers),positive_cases=['max256-cycle','depth1'],cases=list(invalid)+list(headers))
paths=['compiler/pack163/loader.S','compiler/pack163/catalog.inc','tools/development/build_pack163.py','tools/development/build_loader163.py','runtime/pack163/loader.elf','runtime/pack163/math163.kpack','runtime/pack163/catalog.json']
report['identity']=[dict(path=p,bytes=(R/p).stat().st_size,sha256=H((R/p).read_bytes()).hex()) for p in paths]
report['baseline_identity']=[dict(path=p,bytes=(B/p).stat().st_size,sha256=H((B/p).read_bytes()).hex()) for p in ['runtime/pack162/loader.elf','runtime/pack162/math162.kpack','runtime/pack162/catalog.json']]
(E/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps({k:({x:y for x,y in v.items() if x!='cases'} if isinstance(v,dict) else len(v)) for k,v in report.items()},indent=2))
