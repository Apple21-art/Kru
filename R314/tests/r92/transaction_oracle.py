#!/usr/bin/env python3
"""Independent Python oracle for R92 first-party native graph transactions.
Python never runs in the compiler or the native test path.
"""
import argparse,collections,importlib.util,json,random,struct,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
P=argparse.ArgumentParser();P.add_argument('--stage',default=str(ROOT/'compiler/prebuilt/kru-ssa37.elf'));P.add_argument('--report',default=str(ROOT/'docs/verification/r92/transaction-oracle.json'));args=P.parse_args()

def load(label,path):
 s=importlib.util.spec_from_file_location(label,ROOT/path);m=importlib.util.module_from_spec(s);s.loader.exec_module(m);return m
r84=load('r84','tests/r84/arena_oracle.py')
r90=load('r90','tests/r90/graph_oracle.py') if False else None
r91=load('r91','tests/r91/cse_oracle.py')

def stage(data,*flags,ok=True):
 p=subprocess.run([args.stage,*flags],input=data,capture_output=True,timeout=12)
 assert (p.returncode==0)==ok,(flags,p.returncode,p.stderr[:200])
 if not ok:assert not p.stdout,'partial stdout emitted on invalid input'
 return p.stdout

def U32(data,offset):return struct.unpack_from('<I',data,offset)[0]
def fnv(data):
 n=0xcbf29ce484222325
 for c in data:n=((n^c)*0x100000001b3)&((1<<64)-1)
 return n

def uses_from_ssa(ssa):
 assert ssa[:8]==b'KRSSA059'
 hsize,nn,np=struct.unpack_from('<III',ssa,8)
 off=32+hsize
 out=[]
 for i in range(nn):
  b=off+96*i;op=U32(ssa,b+4)
  if op in (0,1,24,7):continue
  if op==5:
   out.extend((i+1,U32(ssa,b+32+4*slot),slot) for slot in range(U32(ssa,b+24)))
  else:
   out.append((i+1,U32(ssa,b+12),0))
   if op not in (6,8,11):out.append((i+1,U32(ssa,b+16),1))
 off+=96*nn
 for _ in range(np):
  value,nedge=U32(ssa,off),U32(ssa,off+12);off+=16
  for _ in range(nedge):
   pred,operand=struct.unpack_from('<II',ssa,off);off+=8
   out.append((value,operand,65536+pred))
 assert ssa[off:off+8]==b'KRTYP059'
 return out

def check(ssa,g):
 assert len(g)>=64 and g[:8]==b'KRUGR092'
 ver,nval,nedges,nphi,hsh,extent,nchanged,oldgen,newgen,journalpos,flags,reserved=struct.unpack_from('<IIIIQIIIIIIQ',g,8)
 assert ver==2 and 0<nval<=4096 and nedges<=81920 and nchanged<=4096
 assert hsh==fnv(ssa) and extent==len(g) and flags==1 and reserved==0
 assert (oldgen,newgen)==(1,2 if nchanged else 1)
 assert journalpos==64+12*(nval+nedges)
 assert len(g)==journalpos+16*nchanged
 nodes=[struct.unpack_from('<III',g,64+12*i) for i in range(nval)]
 edges=[struct.unpack_from('<III',g,64+12*nval+12*i) for i in range(nedges)]
 journal=[struct.unpack_from('<IIII',g,journalpos+16*i) for i in range(nchanged)]
 live={id for id,gen,nuses in nodes}
 assert len(live)==nval and all(0<id<4096 and gen==newgen for id,gen,nuses in nodes)
 assert all(operand in live for _,operand,_ in edges)
 counts=collections.Counter(operand for _,operand,_ in edges)
 assert all(nuses==counts[id] for id,gen,nuses in nodes)
 changed={old:new for old,new,a,b in journal}
 assert len(changed)==nchanged
 assert all(old not in live and new in live and a==1 and b==2 for old,new,a,b in journal)
 assert nphi==U32(ssa,20)-2048
 def resolve(id):
  for _ in range(4096):
   if id not in changed:return id
   id=changed[id]
  raise AssertionError('alias cycle')
 expected=[(site,resolve(operand),slot) for site,operand,slot in uses_from_ssa(ssa) if site not in changed]
 assert collections.Counter(expected)==collections.Counter(edges),('edge mismatch',collections.Counter(expected)-collections.Counter(edges),collections.Counter(edges)-collections.Counter(expected))
 return nodes,edges,journal,hsh

def query(g,id,gen,hsh,valid):
 p=stage(g+struct.pack('<IIQ',id,gen,hsh),'--experimental-ssa-check-handle')
 assert p==bytes([int(valid)]),(id,gen,p,valid)

def main():
 rep=dict(cases=[],aliases=0,edges=0,checks=0,rejections=0,generation_advances=0)
 with tempfile.TemporaryDirectory(prefix='kru-r92-') as w:
  w=Path(w)
  for ty in r84.TYPES:
   for shape in ('branch_add','nested_add','branch_mul','branch_xor','branch_sub','branch_or','nonidentical','cross_function'):
    src,_=r91.source(ty,shape);(w/'case.kru').write_text(src)
    r84.cmd(ROOT/'kru','typed-hir',w/'case.kru',w/'case.hir')
    hir=(w/'case.hir').read_bytes();ssa=stage(hir)
    g=stage(ssa,'--experimental-ssa-txn-graph');assert stage(ssa,'--experimental-ssa-txn-graph')==g
    nodes,edges,journal,h=check(ssa,g)
    assert stage(ssa,'--experimental-ssa-graph')[:8]==b'KRUGR090'
    assert stage(ssa,'--experimental-ssa-cse')[:8]==b'KRMACH60'
    assert stage(hir,'--experimental-ssa-txn-graph')==ssa,'must not change HIR mode'
    live_id,live_gen,_=nodes[0]
    for id,gen,hashval,result in [(live_id,live_gen,h,1),(live_id,live_gen+1,h,0),(live_id,live_gen,h^1,0),(0,live_gen,h,0),(4096,live_gen,h,0)]:
     query(g,id,gen,hashval,result);rep['checks']+=1
    if journal:
     old,new,_,_=journal[0]
     for id,gen,expected in [(old,1,0),(old,2,0),(new,2,1),(new,1,0)]:
      query(g,id,gen,h,expected);rep['checks']+=1
    for off in (0,8,12,16,32,36,40,44,48,52,56,64):
     bad=bytearray(g);bad[off]^=255
     try: stage(bytes(bad)+struct.pack('<IIQ',live_id,live_gen,h),'--experimental-ssa-check-handle',ok=False)
     except AssertionError as e: raise AssertionError((ty,shape,'mutation_offset',off)) from e
     rep['rejections']+=1
    # Truncated and length-extended artifacts must be rejected atomically.
    for data in (b'',g[:63],g[:-1],g+b'!'):
     stage(data+struct.pack('<IIQ',live_id,live_gen,h),'--experimental-ssa-check-handle',ok=False)
     rep['rejections']+=1
    rep['aliases']+=len(journal);rep['edges']+=len(edges);rep['generation_advances']+=bool(journal)
    rep['cases'].append(dict(type=ty,shape=shape,values=len(nodes),edges=len(edges),aliases=len(journal),bytes=len(g)))
    print('PASS',ty,shape,'edges',len(edges),'aliases',len(journal),flush=True)
 out=Path(args.report);out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(rep,indent=2,sort_keys=True)+'\n')
 print('R92 PASS:',len(rep['cases']),'programs,',rep['edges'],'edges,',rep['aliases'],'merges,',rep['checks'],'native handle checks,',rep['rejections'],'malformed blobs rejected')
if __name__=='__main__':main()
