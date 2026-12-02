'''First-party synthetic catalogs; each malformed catalog is pinned at build time.
No runtime root override or mutation of production catalog is used.'''
import hashlib,json,pathlib,struct,subprocess
base=pathlib.Path('build/pack162-loader/auth-invalid'); base.mkdir(parents=True,exist_ok=True)
source=pathlib.Path('compiler/pack162/loader.S').read_text()
H=lambda b:hashlib.sha256(b).digest()
code=[bytes.fromhex('b83c000000bf650000000f05'),bytes.fromhex('b82a000000c3'),bytes.fromhex('488d4707c3'),bytes.fromhex('b807000000c3e800000000e800000000')]
def build(name,edit=None):
 p=base/name;p.mkdir(exist_ok=True)
 rows=[]
 for i,c in enumerate(code):
  r=[(7,3),(12,2)] if i==3 else []
  rows.append(dict(id=i,reserved=0,rel=r,code=c,argc=[0,0,1,0][i],low=[0,4,3,4][i],high=0,flags=0,padding=bytes(24)))
 if edit:edit(rows)
 entries=[];bodies=[];off=320;budget=0
 for i,row in enumerate(rows):
  r=row['rel']; body=struct.pack('<8sII',b'KRBK0162',row['id'],row['reserved'])+b''.join(struct.pack('<II',*v) for v in r)+row['code']; n=len(body)+64
  vals=[off,n,len(row['code']),16+8*len(r),len(r),row['argc'],row['low'],row['high'],row['flags']]
  for k,v in row.get('entry',{}).items():vals[k]=v
  e=struct.pack('<Q8I',*vals)+row['padding'];entries.append(e);bodies.append(body);off=(off+n+15)&~15;budget+=(n+15)&~15
 # For every test except deliberately inconsistent lengths, code end equals the
 # actual body end. Inconsistent lengths are rejected before any leaf hashing.
 leaves=[H(b'\0'+struct.pack('<I',i)+e+b) for i,(e,b) in enumerate(zip(entries,bodies))]
 lev=[leaves]
 while len(lev[-1])>1:
  x=lev[-1];lev.append([H(b'\1'+x[i]+x[i+1]) for i in range(0,len(x),2)])
 header=struct.pack('<8s4I5Q',b'KRUPK162',1,4,4,1,64,0,320,off,budget)
 data=bytearray(off);data[:64]=header;data[64:320]=b''.join(entries)
 for i,(e,b) in enumerate(zip(entries,bodies)):
  pos=struct.unpack_from('<Q',e)[0];proof=b''.join(lev[j][(i>>j)^1] for j in range(2));data[pos:pos+len(b)+64]=b+proof
 (p/'pack').write_bytes(data)
 (p/'catalog.inc').write_text('.section .rodata\n.Lpack_header: .byte '+','.join(map(str,header))+'\n.Lpack_root: .byte '+','.join(map(str,lev[-1][0]))+'\n')
 (p/'loader.S').write_text(source.replace('compiler/pack162/catalog.inc',str((p/'catalog.inc').resolve())))
 subprocess.run(['as','--64','-o',str(p/'loader.o'),str(p/'loader.S')],check=True,capture_output=True);subprocess.run(['ld','-o',str(p/'loader'),str(p/'loader.o')],check=True,capture_output=True)
 r=subprocess.run([str(p/'loader'),str(p/'pack'),'3'],capture_output=True,timeout=3)
 return dict(case=name,status=r.returncode,stdout_hex=r.stdout.hex(),stderr=r.stderr.decode(),pack_sha256=H(data).hex(),root=lev[-1][0].hex())
def change(**kw):return lambda rows:rows[3].update(kw)
tests={
 'relocation_target_count':change(rel=[(7,4),(12,2)]),
 'relocation_out_of_code':change(rel=[(7,3),(13,2)]),
 'relocation_u32_wrap':change(rel=[(7,3),(0xffffffff,2)]),
 'relocation_overlap':change(rel=[(7,3),(8,2)]),
 'relocation_duplicate':change(rel=[(7,3),(7,2)]),
 'relocation_descending':change(rel=[(12,3),(7,2)]),
 'block_wrong_id':change(id=2),
 'block_reserved':change(reserved=1),
 'entry_flags':change(flags=1),
 'entry_padding':change(padding=bytes(23)+b'\1'),
 'abi_arity17':change(argc=17),
 'abi_low0':change(low=0),
 'abi_low7':change(low=7),
 'abi_high7':change(high=7),
 'external_pair':change(high=1),
 'external_sse':change(low=5),
 'code_offset_mismatch':change(entry={3:24}),
 'relocation_count_overflow':change(entry={4:0x20000000,3:16}),
 'code_bytes_zero':change(entry={2:0}),
 'block_length_mismatch':change(entry={1:111}),
 'block_too_large':change(entry={1:65537}),
}
results=[build('control')];assert results[0]['status']==0 and results[0]['stdout_hex']=='0700000000000000',results[0]
for name,edit in tests.items():
 r=build(name,edit);assert r['status']==1 and not r['stdout_hex'],r;results.append(r)
# These have mathematically valid proofs and complete structure but invalid
# scalar external ABI; the loader must reject before any stdout/execution.
pathlib.Path('evidence/r162/loader/authenticated-invalid.json').write_text(json.dumps(results,indent=2)+'\n')
print('control cycle accepted; %d signed malformed/unsupported catalogs rejected'%len(tests))
