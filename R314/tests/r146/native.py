#!/usr/bin/env python3
"""Development GNU linker executes pinned guarded runtime objects with no libc."""
from pathlib import Path
import tempfile,subprocess as S,random,json
R=Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory() as td:
 d=Path(td);rng=random.Random(146);n=1025;a=rng.getrandbits(64*n);b=rng.getrandbits(64*n)
 for name,data in [('a',a.to_bytes(n*8,'little')),('b',b.to_bytes(n*8,'little')),('gold',(a*b).to_bytes(n*16,'little'))]:(d/(name+'.bin')).write_bytes(data)
 src=d/'start.S';src.write_text('''.intel_syntax noprefix
.text
.globl _start
_start:
 mov edi,1025
 mov esi,1025
 call kru_mp52_speed_scratch_limbs
 cmp rax,16384
 jne bad
 sub rsp,16
 mov [rsp+8],rax
 lea rax,[rip+work]
 mov [rsp],rax
 lea rdi,[rip+a]
 mov esi,1025
 lea rdx,[rip+b]
 mov ecx,1025
 lea r8,[rip+out]
 mov r9d,2050
 call kru_mp52_mul_speed
 test eax,eax
 jnz bad
 lea rdi,[rip+out]
 lea rsi,[rip+gold]
 mov ecx,2050
 repe cmpsq
 jne bad
 xor edi,edi
 jmp finish
bad:mov edi,17
finish:mov eax,60
 syscall
.data
a:.incbin "a.bin"
b:.incbin "b.bin"
gold:.incbin "gold.bin"
.bss
.p2align 5
out:.skip 16400
work:.skip 131072
.section .note.GNU-stack,"",@progbits
''')
 start=d/'start.o';S.run(['as','--64','-I',d,'-o',start,src],check=True)
 for family in ['math52','bigint53']:
  obj=d/(family+'.o');S.run([R/'kru',family+'-object',obj],check=True,capture_output=True)
  elf=d/(family+'.elf');S.run(['ld','-static','-z','noexecstack','-o',elf,start,obj],check=True);S.run([elf],check=True)
print('PASS both pinned runtime objects through development GNU static linker, exact2050-limb result')
