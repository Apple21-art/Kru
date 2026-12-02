#!/usr/bin/env python3
"""Offline-only assembly and literal packaging ledger. Never ordinary bootstrap."""
import hashlib,pathlib,struct,subprocess,tempfile
HERE=pathlib.Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as temp:
 temp=pathlib.Path(temp)
 subprocess.run(['as','--64','-o',str(temp/'link37.o'),str(HERE/'elf-link37.S')],check=True)
 subprocess.run(['ld','-o',str(temp/'link37.elf'),str(temp/'link37.o')],check=True)
 elf=(temp/'link37.elf').read_bytes()
 bundle=b'KRUIMG1\0'+struct.pack('<6I',len(elf)+64,len(elf),1,0,0,0)+struct.pack('<8I',0,0,len(elf),4096,0,0,64,0)+elf
 for suffix,data in [('elf.hex',elf),('bundle.hex',bundle)]:
  (HERE/('elf-link37.'+suffix)).write_text('\n'.join(data[i:i+24].hex(' ') for i in range(0,len(data),24))+'\n')
 (HERE/'SHA256SUMS').write_text(''.join(hashlib.sha256((HERE/name).read_bytes()).hexdigest()+'  '+name+'\n' for name in ['elf-link37.S','elf-link37.elf.hex','elf-link37.bundle.hex']))
 print('ELF bytes:',len(elf),'SHA256:',hashlib.sha256(elf).hexdigest())
 print('Bundle bytes:',len(bundle),'SHA256:',hashlib.sha256(bundle).hexdigest())
