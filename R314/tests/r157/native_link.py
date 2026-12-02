"""Read-only R157 independent native-link helper packet; scratch artifacts only."""
from pathlib import Path
import tempfile, subprocess as S, struct, json, hashlib, os
R=Path(__file__).resolve().parents[2]
Q=Path(os.environ.get('KRU_QEMU153',str(R.parent/'dev-qemu153/usr/bin/qemu-x86_64-static')))
scratch=tempfile.TemporaryDirectory(prefix='r157-native-packet-');d=Path(scratch.name)
src=d/'helpers.S';src.write_text((R/'runtime/bigint53/submul148.S').read_text()+'\n'+(R/'runtime/bigint53/submul157.S').read_text())
S.run(['as','--64','-o',d/'helpers.o',src],check=True)
S.run(['strip','--strip-unneeded','-o',d/'cut.o',d/'helpers.o'],check=True)
start=d/'start.S';start.write_text('''.intel_syntax noprefix
.text
.globl _start
_start:
 and rsp,-16
 xor edi,edi
 xor esi,esi
 xor edx,edx
 mov rcx,-1
 call kru_submul148
 test eax,eax
 jnz fail
 mov r12d,2
again:
 lea rdi,[rip+u]
 mov ecx,34
 xor eax,eax
 rep stosq
 lea rdi,[rip+u]
 lea rsi,[rip+v]
 mov edx,33
 mov rcx,-1
 call kru_submul148
 cmp eax,1
 jne fail
 cmp qword ptr [rip+u],-1
 jne fail
 lea rsi,[rip+u+8]
 mov ecx,32
check:
 cmp qword ptr [rsi],0
 jne fail
 add rsi,8
 dec ecx
 jnz check
 cmp qword ptr [rsi],1
 jne fail
 dec r12d
 jnz again
 xor edi,edi
 jmp done
fail: mov edi,1
done: mov eax,60
 syscall
.data
v:
.rept 33
.quad -1
.endr
.bss
.p2align 3
u: .skip 272
.section .note.GNU-stack,"",@progbits
''')
S.run(['as','--64','-o',d/'start.o',start],check=True)
outputs=[]
for n in ['helpers','cut']:
 objs=[(d/'start.o').read_bytes(),(d/(n+'.o')).read_bytes()]
 packet=b'KRULNK35'+struct.pack('<II',2,0)+struct.pack('<II',*[len(x) for x in objs])+b''.join(objs)
 (d/(n+'.packet')).write_bytes(packet)
 p=S.run([R/'compiler/prebuilt/kru-elf-link37.elf'],input=packet,capture_output=True,check=True)
 out=d/(n+'.elf');out.write_bytes(p.stdout);out.chmod(0o755);S.run([out],check=True);outputs.append(p.stdout)
assert outputs[0]==outputs[1]
models=['qemu64','core2duo','Haswell','Broadwell','max,+bmi2,-adx','max,-bmi2,+adx','max,-bmi2,-adx','max,+bmi2,+adx']
rows=[]
for m in models:
 p=S.run([Q,'-cpu',m,d/'cut.elf'],capture_output=True,timeout=15)
 assert p.returncode==0,(m,p.returncode,p.stderr)
 rows.append({'model':m,'exit':p.returncode,'diagnostic':p.stderr.decode(errors='replace')})
report={'status':'PASS','scope':'standalone exact helper sources; raw/stripped identical native linker output, native and emulated zero/cold/cached n33 maxcarry result','raw_helper_object_bytes':(d/'helpers.o').stat().st_size,'stripped_helper_object_bytes':(d/'cut.o').stat().st_size,'native_linked_bytes':len(outputs[0]),'linked_sha256':hashlib.sha256(outputs[0]).hexdigest(),'models':rows,'full_bigint_native_link_scope':'preexisting 16384-byte native linker limit excludes whole R156 and R157 bigint objects'}
(d/'report.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report))
