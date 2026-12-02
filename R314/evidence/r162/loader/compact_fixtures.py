'''Executed self-recursion, sibling calls, a tail call, overlapping downward
memmove, and Linux argc shim with private first-party pinned catalogs.'''
import hashlib,json,pathlib,struct,subprocess
p=pathlib.Path('build/pack162-loader/compact-fixture');p.mkdir(parents=True,exist_ok=True)
H=lambda x:hashlib.sha256(x).digest()
# Authored x86-64 bytes; displacement slots are tracked when emitted.
def edge(c,r,target,opcode=0xe8):
 c.append(opcode);r.append((len(c),target));c.extend(bytes(4))
code=[];rel=[]
code.append(bytes.fromhex('b83c000000bf650000000f05'));rel.append([])
# Keep first code long enough that destination overlaps the original source.
c=bytearray(b'\x53'+b'\x90'*1024+bytes.fromhex('bf04000000'));r=[]
edge(c,r,2);c.extend(bytes.fromhex('4889c3'));edge(c,r,3);c.extend(bytes.fromhex('4801d85bc3'));code.append(c);rel.append(r)
c=bytearray(bytes.fromhex('4885ff0f84'));branch=len(c);c.extend(bytes(4));c.extend(bytes.fromhex('4883ec084883ef01'));r=[]
edge(c,r,2);c.extend(bytes.fromhex('4883c4084883c001c3'));base=len(c);c.extend(bytes.fromhex('31c0c3'));struct.pack_into('<i',c,branch,base-(branch+4));code.append(c);rel.append(r)
c=bytearray();r=[];edge(c,r,4,0xe9);code.append(c);rel.append(r)
code.append(bytes.fromhex('b809000000c3'));rel.append([])
count=5;leaves=8;depth=3;off=64+64*count;entries=[];bodies=[];budget=0
for i,c in enumerate(code):
 r=rel[i];body=struct.pack('<8sII',b'KRBK0162',i,0)+b''.join(struct.pack('<II',*x) for x in r)+c;n=len(body)+32*depth
 entries.append(struct.pack('<Q8I24x',off,n,len(c),16+8*len(r),len(r),int(i==2),0 if i==0 else 3,0,0));bodies.append(body);off=(off+n+15)&~15;budget+=(n+15)&~15
level=[[H(b'\0'+struct.pack('<I',i)+e+b) for i,(e,b) in enumerate(zip(entries,bodies))]+[H(b'\2'+struct.pack('<I',i)) for i in range(count,leaves)]]
while len(level[-1])>1:
 a=level[-1];level.append([H(b'\1'+a[i]+a[i+1]) for i in range(0,len(a),2)])
header=struct.pack('<8s4I5Q',b'KRUPK162',1,count,leaves,1,64,0,64+64*count,off,budget)
data=bytearray(off);data[:64]=header;data[64:64+count*64]=b''.join(entries)
for i,(e,b) in enumerate(zip(entries,bodies)):
 pos=struct.unpack_from('<Q',e)[0];proof=b''.join(level[d][(i>>d)^1] for d in range(depth));data[pos:pos+len(b)+len(proof)]=b+proof
(p/'pack').write_bytes(data);(p/'catalog.inc').write_text('.section .rodata\n.Lpack_header: .byte '+','.join(map(str,header))+'\n.Lpack_root: .byte '+','.join(map(str,level[-1][0]))+'\n')
s=pathlib.Path('compiler/pack162/loader.S').read_text().replace('compiler/pack162/catalog.inc',str((p/'catalog.inc').resolve()));(p/'loader.S').write_text(s)
subprocess.run(['as','--64','-o',str(p/'loader.o'),str(p/'loader.S')],check=True);subprocess.run(['ld','-o',str(p/'loader'),str(p/'loader.o')],check=True)
rows=[]
for ident,args,want in [(1,[],13),(2,['7'],7),(3,[],9)]:
 r=subprocess.run([str(p/'loader'),str(p/'pack'),str(ident),*args],capture_output=True,timeout=3);assert r.returncode==0 and r.stdout==struct.pack('<Q',want),(ident,r)
 r=subprocess.run([str(p/'loader'),'--emit',str(p/'pack'),str(ident)],capture_output=True,timeout=3);assert r.returncode==0,r
 f=p/('emit'+str(ident));f.write_bytes(r.stdout);f.chmod(0o755);runargs=['alpha','beta'] if ident==2 else [];want=3 if ident==2 else want
 run=subprocess.run([str(f),*runargs],capture_output=True,timeout=3);assert run.returncode==want and not run.stdout,(ident,run)
 rows.append(dict(entry=ident,emitted_bytes=len(r.stdout),execution_argv=runargs,execution_exit=run.returncode,emitted_sha256=H(r.stdout).hex()))
report=dict(cases=rows,pack_bytes=len(data),pack_sha256=H(data).hex(),root=level[-1][0].hex(),properties=['executing self-recursion','sibling calls','tail-call fixup','overlapping downward memmove','argc shim'])
pathlib.Path('evidence/r162/loader/compact-fixtures.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
