#!/usr/bin/env python3
"""Development-only assembler image originator; not part of normal Kru builds.
Releases the byte-accurate driver as R0 materializable hex, pinned by SHA256.
"""
from pathlib import Path
import hashlib, subprocess, re
root=Path(__file__).resolve().parents[2]
source=root/'compiler/native_driver/driver75.S'
# Generate compile-time descriptors from exact current release images.
subprocess.run(['python3',str(root/'tools/development/build_support165.py')],check=True)
pins=(root/'compiler/pins.sh').read_text()
fused=(root/'compiler/fused/pins.sh').read_text()
def pin(name,data):
 m=re.search(r'^'+name+r'=(\w+)$', data, re.M)
 if not m: raise SystemExit(f'missing {name}')
 return m.group(1)
values={'.pin_fused':pin('fused74_digest',fused),'.pin_front':pin('source37_bundle_digest',pins),'.pin_ssa':pin('ssa37_bundle_digest',pins),'.pin_machine':pin('machine37_bundle_digest',pins),'.pin_object_bin':pin('mach34_obj_elf_digest',pins),'.pin_object_bundle':pin('mach34_obj_bundle_digest',pins),'.pin_link_bin':pin('link37_elf_digest',pins),'.pin_link_bundle':pin('link37_bundle_digest',pins)}
for n in (41,42):
 stream=(root/f'runtime/numeric{n}/stream.sh').read_text()
 for symbol,suffix in [('binary','cli_digest'),('bundle','cli_bundle_digest'),('image','cli_image_digest')]:
  values[f'.pin_numeric{n}_{symbol}']=pin(f'numeric{n}_{suffix}',stream)
s=source.read_text()
for marker, digest in values.items():
 assert len(digest)==64
 old=marker+': .space 32,0'
 new=marker+': .byte '+', '.join('0x'+digest[i:i+2] for i in range(0,64,2))
 assert old in s, marker
 s=s.replace(old,new)
out=root/'build/native-driver-dev'
out.mkdir(parents=True,exist_ok=True)
(out/'driver75.S').write_text(s)
subprocess.run(['as','--64','-I',str(root),'-o',str(out/'driver75.o'),str(out/'driver75.S')],check=True)
subprocess.run(['ld','-z','noexecstack','-o',str(out/'kru'),str(out/'driver75.o')],check=True)
subprocess.run(['strip','-s',str(out/'kru')],check=True)
binary=(out/'kru').read_bytes()
(root/'kru').write_bytes(binary)
(root/'kru').chmod(0o755)
chunks=[]
for i, pos in enumerate(range(0,len(binary),32768)):
 part=binary[pos:pos+32768]
 path=root/f'compiler/native_driver/driver75.part{i}.hex'
 path.write_text('# Kru R75 native CLI seed chunk\n'+'\n'.join(' '.join(f'{b:02x}' for b in part[j:j+32]) for j in range(0,len(part),32))+'\n')
 chunks.append((i, hashlib.sha256(path.read_bytes()).hexdigest()))
native_pin_text='native75_digest='+hashlib.sha256(binary).hexdigest()+'\n'+''.join(f'native75_part{i}_digest={sha}\n' for i,sha in chunks)
(root/'compiler/native_driver/pins.sh').write_text(native_pin_text)
(root/'compiler/native_driver/native165.pins').write_text(native_pin_text)
for stale in (root/'compiler/native_driver').glob('driver75.part*.hex'):
 if stale.name not in {f'driver75.part{i}.hex' for i,_ in chunks}:stale.unlink()
print('native driver:',len(binary),'bytes,',len(chunks),'R0 chunks')

# Independent compile-time deployment profile. No runtime downgrade switch.
subprocess.run(['as','--64','--defsym','KRU_IMAGE_ONLY=1','-I',str(root),'-o',str(out/'image-only141.o'),str(out/'driver75.S')],check=True)
subprocess.run(['ld','-z','noexecstack','-o',str(out/'image-only141'),str(out/'image-only141.o')],check=True)
subprocess.run(['strip','-s',str(out/'image-only141')],check=True)
binary=(out/'image-only141').read_bytes()
image=root/'compiler/prebuilt/kru-image-only141.elf'
image.write_bytes(binary);image.chmod(0o755)
chunks=[]
for i,pos in enumerate(range(0,len(binary),32768)):
 part=binary[pos:pos+32768]
 path=root/f'compiler/native_driver/image_only141.part{i}.hex'
 path.write_text('# Kru R141 image-only CLI seed chunk\n'+'\n'.join(' '.join(f'{b:02x}' for b in part[j:j+32]) for j in range(0,len(part),32))+'\n')
 chunks.append((i,hashlib.sha256(path.read_bytes()).hexdigest()))
image_pin_text='image_only141_digest='+hashlib.sha256(binary).hexdigest()+'\n'+''.join(f'image_only141_part{i}_digest={sha}\n' for i,sha in chunks)
(root/'compiler/native_driver/image_only141-pins.sh').write_text(image_pin_text)
(root/'compiler/native_driver/image_only165.pins').write_text(image_pin_text)
for stale in (root/'compiler/native_driver').glob('image_only141.part*.hex'):
 if stale.name not in {f'image_only141.part{i}.hex' for i,_ in chunks}:stale.unlink()
print('image-only driver:',len(binary),'bytes,',len(chunks),'R0 chunks')
