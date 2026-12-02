#!/usr/bin/env python3
"""Native fault injection between private copying and hashing, and mid-pread.
The instrumentation only mutates a private test copy of the pack on disk.
"""
from pathlib import Path
import json,shutil,struct,subprocess as S
R=Path(__file__).resolve().parents[2];D=R/'build/pack163-lifetime';D.mkdir(parents=True,exist_ok=True)
CAT=json.loads((R/'runtime/pack163/catalog.json').read_text());ABS=next(e['id'] for e in CAT['entries'] if e['name']=='math::real160::bits::abs')
SOURCE=(R/'compiler/pack163/loader.S').read_text()
regs=['rax','rcx','rdx','rsi','rdi','r8','r9','r10','r11','r12','r13','r14','r15','rbx','rbp']
save='\n'.join(' push '+r for r in regs);restore='\n'.join(' pop '+r for r in reversed(regs))
open_write='''
 mov eax,2
 mov rdi,[rip+.Lpath]
 mov esi,0xa0001
 xor edx,edx
 syscall
 test rax,rax
 js .Lfail
 mov r8,rax
'''

def build(label,src):
    d=D/label;d.mkdir(exist_ok=True);(d/'loader.S').write_text(src)
    S.run(['as','--64','-I',R,'-o',d/'loader.o',d/'loader.S'],check=True,capture_output=True)
    S.run(['ld','-s','-z','noexecstack','-o',d/'loader',d/'loader.o'],check=True,capture_output=True)
    shutil.copyfile(R/'runtime/pack163/math163.kpack',d/'pack')
    return d

# Mutate selected on-disk code to INT3 after the full block has been copied,
# before the loader hashes its private bytes. The copied abs must still execute.
needle='    mov r10,[rbx]\n    call .Lpread_exact\n'
assert SOURCE.count(needle)==1
src=SOURCE.replace(needle,needle+'    call attack163_mutate\n')
src+='\n.text\nattack163_mutate:\n'+save+open_write+'''
 mov eax,18
 mov rdi,r8
 lea rsi,[rip+attack163_byte]
 mov edx,1
 mov r10,[rbx]
 mov ecx,[rbx+16]
 add r10,rcx
 syscall
 cmp rax,1
 jne .Lfail
 mov eax,3
 mov rdi,r8
 syscall
'''+restore+'''
 ret
.section .rodata
attack163_byte: .byte 0xcc
'''
d=build('mutate-after-copy',src);before=(d/'pack').read_bytes()
p=S.run([d/'loader',d/'pack',str(ABS),'13838435755002691584'],capture_output=True,timeout=5)
assert (p.returncode,p.stdout)==(0,struct.pack('<d',3.5)),p
after=(d/'pack').read_bytes();entry=CAT['entries'][ABS];where=entry['file_offset']+entry['code_offset']
assert after[where]==0xcc and before[:where]==after[:where] and before[where+1:]==after[where+1:]

# First payload pread is deliberately short; truncate immediately after that
# successful read. pread_exact must reject the following EOF without SIGBUS,
# emitted bytes, or calling the partially copied code.
needle='.Lpread_loop:\n    mov eax,17\n    mov rdi,[rip+.Lfd]\n    syscall\n'
assert SOURCE.count(needle)==1
src=SOURCE.replace(needle,'.Lpread_loop:\n    call attack163_pread\n')
src+='''
.bss
attack163_done: .skip 1
.text
attack163_pread:
 push rdx
 cmp byte ptr [rip+attack163_done],0
 jne attack163_read
 cmp r10,[rip+.Lpack_header+40]
 jb attack163_read
 shr rdx,1
attack163_read:
 mov eax,17
 mov rdi,[rip+.Lfd]
 syscall
 pop rdx
 cmp byte ptr [rip+attack163_done],0
 jne attack163_return
 cmp r10,[rip+.Lpack_header+40]
 jb attack163_return
 test rax,rax
 jle attack163_return
 mov byte ptr [rip+attack163_done],1
'''+save+open_write+'''
 mov eax,77
 mov rdi,r8
 xor esi,esi
 syscall
 test rax,rax
 jnz .Lfail
 mov eax,3
 mov rdi,r8
 syscall
'''+restore+'''
attack163_return:
 ret
'''
d=build('truncate-mid-pread',src)
p=S.run([d/'loader',d/'pack',str(ABS),'13838435755002691584'],capture_output=True,timeout=5)
assert p.returncode==1 and not p.stdout and (d/'pack').stat().st_size==0,p
report=dict(status='PASS',cases=[dict(case='on-disk code mutated after copy before hashing',status='PASS',native_result_hex=struct.pack('<d',3.5).hex(),mutated_file_offset=where),dict(case='truncate during deliberately short payload pread',status='PASS',exit_status=p.returncode,no_stdout=True,no_SIGBUS=True)],method='Developer native assembly injection into exact production loader; no runtime Python/C/LLVM dependency. Mutations affect only private test pack copies.')
(R/'docs/evidence/r163/pack-lifetime.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
