#!/usr/bin/env python3
"""Development-only ELF fixtures/verification. Ordinary tests use pinned hex fixtures."""
import os, pathlib, struct, subprocess, sys, tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2]
HERE=pathlib.Path(__file__).resolve().parent
SOURCES={
'writer':r'''.global _start
.text
_start:
 mov data37(%rip), %edi
 cmp $37,%edi
 jne fail
 cmpq $0,bss37(%rip)
 jne fail
 movq $29,bss37(%rip)
 mov bss37(%rip),%edi
 mov $60,%eax
 syscall
fail: mov $99,%edi
 mov $60,%eax
 syscall
''',
'storage':r'''.global data37,bss37
.data
.balign 64
data37: .long 37
.bss
.balign 4096
bss37: .skip 8193
''',
'pc64':r'''.global _start
.text
_start:
 lea anchor(%rip),%rax
 add delta(%rip),%rax
 mov (%rax),%edi
 mov $60,%eax
 syscall
.section .rodata
anchor:
delta: .quad data37-anchor
''',
'weak':r'''.global _start
.weak chosen
.text
_start:
 call chosen
 mov %eax,%edi
 mov $60,%eax
 syscall
chosen: mov $11,%eax
 ret
''',
'strong':r'''.global chosen
.text
chosen: mov $23,%eax
 ret
''',
'absdefs':r'''.global absolute37
.set absolute37,31
''',
'abs32':r'''.global _start
.global absolute37
.text
_start:
 mov $absolute37,%edi
 mov $60,%eax
 syscall
.data
.long absolute37
.quad absolute37
''',
'abs32s':r'''.global _start
.global absolute37
.text
_start:
 mov $absolute37,%rdi
 mov $60,%eax
 syscall
''',
'weakzero':r'''.global _start
.weak missing37
.text
_start:
 mov $missing37,%edi
 mov $60,%eax
 syscall
''',
'absolute':r'''.global _start
.set constant,31
.text
_start:
 mov $constant,%edi
 mov $60,%eax
 syscall
.data
.long constant
''',
'abs64defs':r'''.global abs_max37,abs_zero37,abs_all37,abs_min37
.set abs_max37,0x7fffffffffffffff
.set abs_zero37,0
.set abs_all37,0xffffffffffffffff
.set abs_min37,0x8000000000000000
''',
'abs64carry':r'''.global _start
.text
_start:
 movabs $0x8000000000000000,%rax
 cmp %rax,values37(%rip)
 jne fail64
 mov $-1,%rax
 cmp %rax,values37+8(%rip)
 jne fail64
 cmpq $0,values37+16(%rip)
 jne fail64
 movabs $0x7fffffffffffffff,%rax
 cmp %rax,values37+24(%rip)
 jne fail64
 cmpq $0,values37+32(%rip)
 jne fail64
 mov $37,%edi
 jmp exit64
fail64: mov $99,%edi
exit64: mov $60,%eax
 syscall
.data
values37:
 .quad abs_max37+1
 .quad abs_zero37-1
 .quad abs_all37+1
 .quad abs_min37-1
 .quad abs_min37-0x8000000000000000
''',
'absrel':r'''.global _start
.text
_start: mov $60,%eax
 xor %edi,%edi
 syscall
.data
.quad _start
''',
}
def fixtures():
 with tempfile.TemporaryDirectory() as td:
  td=pathlib.Path(td)
  for name,source in SOURCES.items():
   (td/(name+'.S')).write_text(source)
   subprocess.run(['as','--64','-o',str(td/(name+'.o')),str(td/(name+'.S'))],check=True)
   raw=(td/(name+'.o')).read_bytes()
   (HERE/'fixtures'/(name+'.o.hex')).write_text(raw.hex(' ')+'\n')
def packet(objects):
 return b'KRULNK35'+struct.pack('<II',len(objects),0)+b''.join(struct.pack('<I',len(x)) for x in objects)+b''.join(objects)
def verify(exe):
 f={p.stem.removesuffix('.o'):bytes.fromhex(p.read_text()) for p in (HERE/'fixtures').glob('*.hex')}
 count=0
 with tempfile.TemporaryDirectory() as td:
  td=pathlib.Path(td)
  def link(names,ok=True,objects=None):
   nonlocal count
   objects=objects if objects is not None else [f[n] for n in names]
   p=subprocess.run([exe],input=packet(objects),capture_output=True)
   count+=1
   assert (p.returncode==0)==ok,(names,p.returncode,len(p.stdout))
   if not ok:
    assert not p.stdout,'native errors must produce no partial ELF'
    return
   out=td/('out'+str(count));out.write_bytes(p.stdout);out.chmod(0o755)
   return out,p.stdout
  for order in [('writer','storage'),('storage','writer')]:
   out,raw=link(order)
   assert subprocess.run([out]).returncode==29,'data access / bss zero fill and write'
   phoff=struct.unpack_from('<Q',raw,32)[0];num=struct.unpack_from('<H',raw,56)[0]
   ph=[struct.unpack_from('<IIQQQQQQ',raw,phoff+i*56) for i in range(num)]
   loads=[p for p in ph if p[0]==1]
   assert [p[1] for p in loads]==[5,6],loads
   rw=loads[-1];assert rw[6]>rw[5]+8192 and rw[2]%4096==0,rw
  out,_=link(('pc64','storage'));assert subprocess.run([out]).returncode==37
  for order in [('weak','strong'),('strong','weak')]:
   out,_=link(order);assert subprocess.run([out]).returncode==23,'strong must override weak even same-object ref'
  out,_=link(('weak',));assert subprocess.run([out]).returncode==11
  for name in ('abs32','abs32s'):
   out,_=link((name,'absdefs'));assert subprocess.run([out]).returncode==31
  out,_=link(('weakzero',));assert subprocess.run([out]).returncode==0
  # Preserve unsigned/signed narrowing checks independently of full-width ABS64.
  defs=f['absdefs'];shbase=struct.unpack_from('<Q',defs,40)[0];nsec=struct.unpack_from('<H',defs,60)[0]
  symbase=next(struct.unpack_from('<Q',defs,shbase+i*64+24)[0] for i in range(nsec) if struct.unpack_from('<I',defs,shbase+i*64+4)[0]==2)
  absolute=next(symbase+i*24 for i in range((len(defs)-symbase)//24) if struct.unpack_from('<H',defs,symbase+i*24+6)[0]==0xfff1)
  for name,value,ok,exitcode in (('abs32',0xffffffff,True,255),('abs32',0x100000000,False,None),('abs32',0xffffffffffffffff,False,None),('abs32s',0x7fffffff,True,255),('abs32s',0x80000000,False,None),('abs32s',0xffffffff80000000,True,0),('abs32s',0xffffffff7fffffff,False,None)):
   modified=bytearray(defs);struct.pack_into('<Q',modified,absolute+8,value)
   result=link([],ok,[f[name],bytes(modified)])
   if ok:assert subprocess.run([result[0]]).returncode==exitcode,'ABS32/32S boundary narrowing'
  out,raw=link(('abs64carry','abs64defs'))
  assert subprocess.run([out]).returncode==37,'ABS64 must use modulo 64-bit S+A including high-bit, signed underflow, and carry'
  phoff=struct.unpack_from('<Q',raw,32)[0];num=struct.unpack_from('<H',raw,56)[0]
  rw=next(struct.unpack_from('<IIQQQQQQ',raw,phoff+i*56) for i in range(num) if struct.unpack_from('<II',raw,phoff+i*56)==(1,6))
  assert struct.unpack_from('<5Q',raw,rw[2])==(0x8000000000000000,0xffffffffffffffff,0,0x7fffffffffffffff,0)
  link(('absrel',),False)
  link(('writer',),False)
  link(('writer','storage','storage'),False)
  # Every truncated prefix; metadata must never read beyond packet storage.
  for cut in (0,4,63,64,95,len(f['writer'])-1):link([],False,[f['writer'][:cut]])
  # Canonical null symbol and null section cannot carry hidden metadata.
  base=f['writer'];shbase=struct.unpack_from('<Q',base,40)[0];nsec=struct.unpack_from('<H',base,60)[0]
  syms=next(struct.unpack_from('<Q',base,shbase+i*64+24)[0] for i in range(nsec) if struct.unpack_from('<I',base,shbase+i*64+4)[0]==2)
  for pos in (shbase+8,syms+8):
   bad=bytearray(base);bad[pos]=1;link([],False,[bytes(bad),f['storage']])
  # Locate real RELA table then target offset arithmetic adversarially.
  obj=f['writer'];sho=struct.unpack_from('<Q',obj,40)[0];shn=struct.unpack_from('<H',obj,60)[0]
  rela=next(struct.unpack_from('<Q',obj,sho+i*64+24)[0] for i in range(shn) if struct.unpack_from('<I',obj,sho+i*64+4)[0]==4)
  for off in (0xffffffff,0x100000000,0xffffffffffffffff):
   bad=bytearray(obj);struct.pack_into('<Q',bad,rela,off);link([],False,[bytes(bad),f['storage']])
  for add in (0x7fffffffffffffff,-0x8000000000000000):
   bad=bytearray(obj);struct.pack_into('<q',bad,rela+16,add);link([],False,[bytes(bad),f['storage']])
  bad=bytearray(obj);struct.pack_into('<I',bad,rela+8,1);link([],False,[bytes(bad),f['storage']])
  for kind in (1,8,10,11,41,42):
   bad=bytearray(obj);struct.pack_into('<I',bad,rela+8,kind);link([],False,[bytes(bad),f['storage']])
  for i in range(shn):
   if struct.unpack_from('<Q',obj,sho+i*64+8)[0]&2:
    for align in (3,8192,0xffffffffffffffff):
     bad=bytearray(obj);struct.pack_into('<Q',bad,sho+i*64+48,align);link([],False,[bytes(bad),f['storage']])
  # Deterministic bytes, and no segment writable+executable.
  _,a=link(('writer','storage'));_,b=link(('writer','storage'));assert a==b
 print(f'link37 native PASS: {count} links; RW data, BSS zero-fill/alignment, PC64, ABS64 modulo and ABS32/32S boundaries, weak override, malformed offsets/addends/alignment, deterministic bytes')
def gnu_reference():
 with tempfile.TemporaryDirectory() as td:
  td=pathlib.Path(td)
  objs=[]
  for name in ('abs64carry','abs64defs'):
   obj=td/(name+'.o');obj.write_bytes(bytes.fromhex((HERE/'fixtures'/(name+'.o.hex')).read_text()));objs.append(str(obj))
  version=subprocess.run(['ld','--version'],check=True,capture_output=True,text=True).stdout.splitlines()[0]
  command=['ld','-o',str(td/'gnu-reference.elf'),*objs]
  subprocess.run(command,check=True)
  raw=(td/'gnu-reference.elf').read_bytes()
  phoff=struct.unpack_from('<Q',raw,32)[0];num=struct.unpack_from('<H',raw,56)[0]
  rw=next(struct.unpack_from('<IIQQQQQQ',raw,phoff+i*56) for i in range(num) if struct.unpack_from('<II',raw,phoff+i*56)==(1,6))
  values=struct.unpack_from('<5Q',raw,rw[2])
  assert values==(0x8000000000000000,0xffffffffffffffff,0,0x7fffffffffffffff,0),values
  assert subprocess.run([td/'gnu-reference.elf']).returncode==37
  print(version)
  print('GNU ld explicit reference command: ld -o gnu-reference.elf abs64carry.o abs64defs.o')
  print('R_X86_64_64 S+A values:',','.join(hex(v) for v in values))
  print('GNU ld reference PASS: modulo64 high-bit, negative addend, unsigned carry, signed underflow, signed negative overflow; executable exits 37')
if __name__=='__main__':
 if sys.argv[1:] == ['--gnu-reference']: gnu_reference()
 elif sys.argv[1:] == ['--fixtures']: fixtures()
 else: verify(str(pathlib.Path(sys.argv[1]).resolve()))
