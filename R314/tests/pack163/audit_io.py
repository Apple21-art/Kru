#!/usr/bin/env python3
"""Developer-only native syscall recording when ptrace is unavailable.

The wrapper records requested pread offsets/lengths and mmap/mprotect flags,
then performs the actual Linux syscall. Emitted ELF bytes must match normal.
"""
from pathlib import Path
import hashlib,json,re,struct,subprocess as S
R=Path(__file__).resolve().parents[2];D=R/'build/pack163-audit';D.mkdir(parents=True,exist_ok=True)
src=(R/'compiler/pack163/loader.S').read_text()
src,n=re.subn(r'(?m)^([ \t]*)syscall\s*$',r'\1call audit163_syscall',src);assert n>=8,n
src+='''
.bss
.balign 8
audit163_event: .skip 32
.text
audit163_syscall:
 cmp eax,9
 je audit163_log
 cmp eax,10
 je audit163_log
 cmp eax,17
 je audit163_log
 cmp eax,11
 je audit163_log
 syscall
 ret
audit163_log:
 push rax
 push rdi
 push rsi
 push rdx
 push r10
 push r8
 push r9
 push r12
 push r13
 movabs r11,0x333631445541524b
 mov [rip+audit163_event],r11
 mov [rip+audit163_event+8],rax
 cmp eax,17
 jne audit163_memory
 mov [rip+audit163_event+16],r10
 jmp audit163_length
audit163_memory:
 mov [rip+audit163_event+16],rsi
audit163_length:
 mov [rip+audit163_event+24],rdx
 lea r12,[rip+audit163_event]
 mov r13d,32
audit163_write:
 mov eax,1
 mov edi,2
 mov rsi,r12
 mov rdx,r13
 syscall
 cmp rax,-4
 je audit163_write
 test rax,rax
 jle audit163_fail
 add r12,rax
 sub r13,rax
 jnz audit163_write
 pop r13
 pop r12
 pop r9
 pop r8
 pop r10
 pop rdx
 pop rsi
 pop rdi
 pop rax
 syscall
 ret
audit163_fail:
 mov eax,60
 mov edi,111
 syscall
'''
(D/'audit.S').write_text(src)
S.run(['as','--64','-I',R,'-o',D/'audit.o',D/'audit.S'],check=True)
S.run(['ld','-s','-o',D/'audit.elf',D/'audit.o'],check=True)
cat=json.loads((R/'runtime/pack163/catalog.json').read_text());entries=cat['entries'];ids={r['name']:r['id'] for r in entries}
pack=R/'runtime/pack163/math163.kpack';loader=R/'runtime/pack163/loader.elf';rows=[]
for label,ident,args in [('abs',ids['math::real160::bits::abs'],[13838435755002691584]),
                         ('isqrt',ids['math::disc160::int::isqrt'],[(1<<64)-1]),('all67',1,[])]:
    closure=set();todo=[ident]
    while todo:
        k=todo.pop()
        if k in closure:continue
        closure.add(k);todo.extend(t for p,t in entries[k]['relocations'])
    expected=[(0,64)]
    for k in closure:expected += [(64+64*k,64),(entries[k]['file_offset'],entries[k]['block_bytes'])]
    for group in {k//4 for k in closure}:expected += [(cat['shared_proof_offset']+group*cat['upper_proof_depth']*32,cat['upper_proof_depth']*32)]
    p=S.run([D/'audit.elf',pack,str(ident),*map(str,args)],capture_output=True);assert p.returncode==0,(label,p.stderr[-100:])
    assert len(p.stderr)%32==0
    events=[]
    for off in range(0,len(p.stderr),32):
        magic,syscall,x,y=struct.unpack_from('<8sQQQ',p.stderr,off);assert magic==b'KRAUD163'
        events.append((syscall,x,y))
    reads=[(x,y) for call,x,y in events if call==17]
    assert sorted(reads)==sorted(expected),(label,reads,expected)
    mm=[(call,x,y) for call,x,y in events if call in (9,10)]
    assert len(mm)==2 and mm[0][0]==9 and mm[0][2]==3 and mm[1][0]==10 and mm[1][2]==5
    trims=[(x,y) for call,x,y in events if call==11]
    assert mm[0][1]-mm[1][1]==sum(x for x,y in trims)
    assert mm[1][1]==((sum((entries[k]['code_bytes']+15)&~15 for k in closure)+4095)&~4095)
    assert all(prot!=7 for call,length,prot in mm)
    regular=S.run([loader,pack,str(ident),*map(str,args)],capture_output=True)
    assert (regular.returncode,regular.stdout)==(p.returncode,p.stdout)
    audit_emit=S.run([D/'audit.elf','--emit',pack,str(ident)],capture_output=True)
    regular_emit=S.run([loader,'--emit',pack,str(ident)],capture_output=True)
    assert audit_emit.returncode==regular_emit.returncode==0 and audit_emit.stdout==regular_emit.stdout
    rows.append(dict(case=label,selected_id=ident,loaded_functions=sorted(closure),loaded_count=len(closure),
                     catalog_functions=cat['function_count'],pread_calls=len(reads),bytes_requested=sum(y for x,y in reads),
                     file_bytes=cat['file_bytes'],memory_syscalls=mm,munmap_events=trims,emitted_bytes=len(regular_emit.stdout),
                     audit_and_regular_results_identical=True,audit_and_regular_ELF_identical=True))
out=R/'docs/evidence/r163/pack-io.json'
out.write_text(json.dumps(dict(status='PASS',method='Developer-only native syscall wrapper logs every requested pread range and mmap/mprotect flags, then executes that syscall. Ordinary loader results and emitted bytes are compared exactly. ptrace/strace was blocked; this is not a strace trace.',rows=rows),indent=2)+'\n')
print(json.dumps(rows))
