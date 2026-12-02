#!/usr/bin/env python3
"""Developer-only native syscall recording when ptrace is unavailable.

The wrapper records requested pread offsets/lengths and mmap/mprotect flags,
then performs the actual Linux syscall. Emitted ELF bytes must match normal.
"""
from pathlib import Path
import hashlib,json,re,struct,subprocess as S
from selector import selector
R=Path(__file__).resolve().parents[2];D=R/'build/pack164-audit';D.mkdir(parents=True,exist_ok=True)
src=(R/'compiler/pack164/loader.S').read_text()
src,n=re.subn(r'(?m)^([ \t]*)syscall\s*$',r'\1call audit164_syscall',src);assert n>=8,n
src+='''
.bss
.balign 8
audit164_event: .skip 32
.text
audit164_syscall:
 cmp eax,9
 je audit164_log
 cmp eax,10
 je audit164_log
 cmp eax,17
 je audit164_log
 cmp eax,11
 je audit164_log
 syscall
 ret
audit164_log:
 push rax
 push rdi
 push rsi
 push rdx
 push r10
 push r8
 push r9
 push r12
 push r13
 movabs r11,0x343631445541524b
 mov [rip+audit164_event],r11
 mov [rip+audit164_event+8],rax
 cmp eax,17
 jne audit164_memory
 mov [rip+audit164_event+16],r10
 jmp audit164_length
audit164_memory:
 mov [rip+audit164_event+16],rsi
audit164_length:
 mov [rip+audit164_event+24],rdx
 lea r12,[rip+audit164_event]
 mov r13d,32
audit164_write:
 mov eax,1
 mov edi,2
 mov rsi,r12
 mov rdx,r13
 syscall
 cmp rax,-4
 je audit164_write
 test rax,rax
 jle audit164_fail
 add r12,rax
 sub r13,rax
 jnz audit164_write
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
audit164_fail:
 mov eax,60
 mov edi,111
 syscall
'''
(D/'audit.S').write_text(src)
S.run(['as','--64','-I',R,'-o',D/'audit.o',D/'audit.S'],check=True)
S.run(['ld','-s','-o',D/'audit.elf',D/'audit.o'],check=True)
cat=json.loads((R/'runtime/pack164/catalog.json').read_text());entries=cat['entries'];ids={r['name']:r['id'] for r in entries}
pack=R/'runtime/pack164/math164.kpack';loader=R/'runtime/pack164/loader.elf';rows=[]
for label,ident,args in [('abs',ids['math::real160::bits::abs'],[13838435755002691584]),
                         ('isqrt',ids['math::disc160::int::isqrt'],[(1<<64)-1]),('all67',1,[])]:
    closure=set();todo=[ident]
    while todo:
        k=todo.pop()
        if k in closure:continue
        closure.add(k);todo.extend(t for p,t in entries[k]['relocations'])
    expected=[(0,64)];loaded=set();cached=set();cached_anchors=[]
    def visit(k):
        if k in loaded:return
        loaded.add(k);e=entries[k];group=k//4;fresh=group not in cached
        expected.append((64+64*k,64))
        n=e['code_offset']+e['code_bytes']+32*cat['bottom_proof_depth']
        if e['anchor'] and fresh:n+=32*cat['upper_proof_depth']
        elif e['anchor']:cached_anchors.append(k)
        expected.append((e['file_offset'],n))
        if fresh and not e['anchor'] and cat['upper_proof_depth']:
            expected.append((e['upper_proof_offset'],32*cat['upper_proof_depth']))
        cached.add(group)
        for pos,target in e['relocations']:visit(target)
    visit(ident)
    assert loaded==closure
    p=S.run([D/'audit.elf',pack,selector(pack.parent,ident),*map(str,args)],capture_output=True);assert p.returncode==0,(label,p.stderr[-100:])
    assert len(p.stderr)%32==0
    events=[]
    for off in range(0,len(p.stderr),32):
        magic,syscall,x,y=struct.unpack_from('<8sQQQ',p.stderr,off);assert magic==b'KRAUD164'
        events.append((syscall,x,y))
    reads=[(x,y) for call,x,y in events if call==17]
    assert sorted(reads)==sorted(expected),(label,reads,expected)
    mm=[(call,x,y) for call,x,y in events if call in (9,10)]
    assert len(mm)==2 and mm[0][0]==9 and mm[0][2]==3 and mm[1][0]==10 and mm[1][2]==5
    trims=[(x,y) for call,x,y in events if call==11]
    assert mm[0][1]-mm[1][1]==sum(x for x,y in trims)
    assert mm[1][1]==((sum((entries[k]['code_bytes']+15)&~15 for k in closure)+4095)&~4095)
    assert all(prot!=7 for call,length,prot in mm)
    regular=S.run([loader,pack,selector(pack.parent,ident),*map(str,args)],capture_output=True)
    assert (regular.returncode,regular.stdout)==(p.returncode,p.stdout)
    audit_emit=S.run([D/'audit.elf','--emit',pack,selector(pack.parent,ident)],capture_output=True)
    regular_emit=S.run([loader,'--emit',pack,selector(pack.parent,ident)],capture_output=True)
    assert audit_emit.returncode==regular_emit.returncode==0 and audit_emit.stdout==regular_emit.stdout
    if label=='abs':assert len(reads)==3
    if label=='all67' and cat.get('format_only'):
        old=json.loads((R/'docs/evidence/r163/pack-io.json').read_text())
        before=next(r for r in old['rows'] if r['case']=='all67')
        assert sum(y for x,y in reads)==before['bytes_requested'],(sum(y for x,y in reads),before['bytes_requested'])
    rows.append(dict(case=label,selected_id=ident,loaded_functions=sorted(closure),loaded_count=len(closure),
                     catalog_functions=cat['function_count'],pread_calls=len(reads),bytes_requested=sum(y for x,y in reads),cached_anchor_upper_omissions=cached_anchors,pread_ranges=reads,
                     file_bytes=cat['file_bytes'],memory_syscalls=mm,munmap_events=trims,emitted_bytes=len(regular_emit.stdout),
                     audit_and_regular_results_identical=True,audit_and_regular_ELF_identical=True))
controls=[]
wrapper=src[src.index('\n.bss\n.balign 8\naudit164_event:'):]
for version in (162,163):
    olddir=R/f'runtime/pack{version}';oldcat=json.loads((olddir/'catalog.json').read_text())
    oldid=next(e['id'] for e in oldcat['entries'] if e['name']=='math::real160::bits::abs')
    oldsrc,n=re.subn(r'(?m)^([ \t]*)syscall\s*$',r'\1call audit164_syscall',(R/f'compiler/pack{version}/loader.S').read_text());assert n>=8
    source=D/f'control{version}.S';obj=D/f'control{version}.o';binary=D/f'control{version}.elf'
    source.write_text(oldsrc+wrapper)
    S.run(['as','--64','-I',R,'-o',obj,source],check=True)
    S.run(['ld','-s','-z','noexecstack','-o',binary,obj],check=True)
    p=S.run([binary,olddir/f'math{version}.kpack',str(oldid),'13838435755002691584'],capture_output=True)
    q=S.run([olddir/'loader.elf',olddir/f'math{version}.kpack',str(oldid),'13838435755002691584'],capture_output=True)
    assert (p.returncode,p.stdout)==(q.returncode,q.stdout)==(0,struct.pack('<d',3.5))
    records=[struct.unpack_from('<8sQQQ',p.stderr,k) for k in range(0,len(p.stderr),32)]
    assert all(e[0]==b'KRAUD164' for e in records)
    reads=[(x,y) for _,call,x,y in records if call==17]
    controls.append(dict(version=version,case='abs',pread_calls=len(reads),bytes_requested=sum(y for x,y in reads),pread_ranges=reads,audit_and_regular_results_identical=True))
assert next(r['pread_calls'] for r in controls if r['version']==163)==4
assert next(r['pread_calls'] for r in rows if r['case']=='abs')==3
release=(R/'VERSION').read_text().strip().lower()
out=R/'docs/evidence'/release/'pack-io.json'
out.write_text(json.dumps(dict(status='PASS',method='Developer-only native syscall wrapper logs every requested pread range and mmap/mprotect flags, then executes that syscall. Ordinary loader results and emitted bytes are compared exactly. ptrace/strace was blocked; this is not a strace trace.',controls=controls,rows=rows),indent=2)+'\n')
print(json.dumps(dict(status='PASS',controls=controls,rows=[{k:r[k] for k in ('case','loaded_count','pread_calls','bytes_requested')} for r in rows])))
