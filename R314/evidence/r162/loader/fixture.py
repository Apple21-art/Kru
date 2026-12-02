import hashlib,struct,pathlib,subprocess,json
p=pathlib.Path('build/pack162-loader'); p.mkdir(parents=True,exist_ok=True)
code=[bytes.fromhex('b83c000000bf650000000f05'), bytes.fromhex('b82a000000c3'),bytes.fromhex('488d4707c3'),bytes.fromhex('b807000000c3e800000000e800000000')]
relocs=[[],[],[],[(7,3),(12,2)]]
argc=[0,0,1,0]; tags=[0,4,3,4]; count=4; depth=2
blocks=[]; entries=[]; off=320; budget=0
for i,c in enumerate(code):
 r=relocs[i]; body=struct.pack('<8sII',b'KRBK0162',i,0)+b''.join(struct.pack('<II',*v) for v in r)+c
 n=len(body)+32*depth; e=struct.pack('<Q8I24x',off,n,len(c),16+8*len(r),len(r),argc[i],tags[i],0,0)
 entries.append(e);blocks.append(body);off=(off+n+15)&~15;budget+=(n+15)&~15
leaves=[hashlib.sha256(b'\0'+struct.pack('<I',i)+e+b).digest() for i,(e,b) in enumerate(zip(entries,blocks))]
levels=[leaves]
while len(levels[-1])>1:
 a=levels[-1];levels.append([hashlib.sha256(b'\1'+a[i]+a[i+1]).digest() for i in range(0,len(a),2)])
header=struct.pack('<8s4I5Q',b'KRUPK162',1,count,count,1,64,0,320,off,budget)
data=bytearray(off);data[:64]=header; data[64:320]=b''.join(entries)
for i,(e,b) in enumerate(zip(entries,blocks)):
 proof=b''.join(levels[j][(i>>j)^1] for j in range(depth));pos=struct.unpack_from('<Q',e)[0];data[pos:pos+len(b)+len(proof)]=b+proof
(p/'fixture.pack').write_bytes(data)
cat='.section .rodata\n.Lpack_header: .byte '+','.join(map(str,header))+'\n.Lpack_root: .byte '+','.join(map(str,levels[-1][0]))+'\n'
(p/'catalog.inc').write_text(cat)
s=pathlib.Path('compiler/pack162/loader.S').read_text().replace('compiler/pack162/catalog.inc',str(p.resolve()/'catalog.inc'))
(p/'loader-fixture.S').write_text(s)
subprocess.run(['as','--64','-o',str(p/'loader.o'),str(p/'loader-fixture.S')],check=True)
subprocess.run(['ld','-o',str(p/'loader'),str(p/'loader.o')],check=True)
result=[]
for args,expected in [(['1'],42),(['2','18446744073709551615'],6),(['3'],7)]:
 r=subprocess.run([str(p/'loader'),str(p/'fixture.pack'),*args],capture_output=True); assert r.returncode==0,(args,r); assert int.from_bytes(r.stdout,'little')==expected,(args,r.stdout);result.append([args,expected])
r=subprocess.run([str(p/'loader'),'--emit',str(p/'fixture.pack'),'3'],capture_output=True);assert r.returncode==0,r
(p/'fixture.elf').write_bytes(r.stdout);(p/'fixture.elf').chmod(0o755)
r=subprocess.run([str(p/'fixture.elf')]);assert r.returncode==7,r
bad=[['0'],['256'],['4294967297'],['18446744073709551616'],['1','1'],['2','-1'],['2',''],['2','18446744073709551616']]
for args in bad:
 r=subprocess.run([str(p/'loader'),str(p/'fixture.pack'),*args],capture_output=True);assert r.returncode!=0 and not r.stdout,(args,r)
print(json.dumps({'run':result,'cycle_and_emit_exit':7,'rejected_cli_cases':len(bad)},indent=2))
