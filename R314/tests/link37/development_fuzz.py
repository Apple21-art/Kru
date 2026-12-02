#!/usr/bin/env python3
"""Offline deterministic structural mutation qualification; no host toolchain."""
import pathlib,random,struct,subprocess,sys
P=pathlib.Path(__file__).resolve().parent
fixtures=[bytes.fromhex((P/'fixtures'/name).read_text()) for name in ('writer.o.hex','storage.o.hex')]
rng=random.Random(37);accepted=rejected=0
for case in range(1000):
 objects=[bytearray(o) for o in fixtures]
 obj=objects[rng.randrange(2)]
 if case%3==0:
  sh=struct.unpack_from('<Q',obj,40)[0];n=struct.unpack_from('<H',obj,60)[0]
  off=sh+rng.randrange(n)*64+rng.choice((0,4,8,16,24,32,40,44,48,56))
 else:off=rng.randrange(len(obj))
 for _ in range(rng.randrange(1,4)):
  obj[(off+_)%len(obj)]^=rng.randrange(1,256)
 packet=b'KRULNK35'+struct.pack('<II',len(objects),0)+b''.join(struct.pack('<I',len(o)) for o in objects)+b''.join(objects)
 p=subprocess.run([sys.argv[1]],input=packet,capture_output=True,timeout=1)
 assert p.returncode in (0,1),(case,p.returncode)
 if p.returncode:
  rejected+=1;assert not p.stdout
 else:
  accepted+=1;raw=p.stdout
  assert 64<=len(raw)<=262144
  phoff=struct.unpack_from('<Q',raw,32)[0];num=struct.unpack_from('<H',raw,56)[0]
  assert num in (2,3,4)
  for i in range(num):
   t,flags,off,vaddr,pa,filesz,memsz,align=struct.unpack_from('<IIQQQQQQ',raw,phoff+56*i)
   if t!=1:continue
   assert flags in (4,5,6) and off+filesz<=len(raw) and filesz<=memsz<=1048576
   assert align==4096 and off%4096==vaddr%4096
print(f'link37 mutation PASS: 1000 deterministic cases, {accepted} accepted, {rejected} rejected, no signals/timeouts or malformed output segments')
