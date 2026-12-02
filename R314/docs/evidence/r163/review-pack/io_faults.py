#!/usr/bin/env python3
"""Developer-only syscall shim: repeated synthetic EINTR and actual short preads.
This is instrumented native assembly, not a ptrace/strace claim. Production bytes
are never edited; output must exactly match the shipped native loader.
"""
from pathlib import Path
import hashlib,json,re,subprocess as S
R=Path(__file__).resolve().parents[4];E=Path(__file__).resolve().parent
D=R/'build/review-pack163/io-faults';D.mkdir(parents=True,exist_ok=True)
src=(R/'compiler/pack163/loader.S').read_text()
src,n=re.subn(r'(?m)^([ \t]*)syscall\s*$',r'\1call review_syscall',src);assert n>=8
# Alternate one EINTR with one actual read of at most7 bytes. Preserve RDX
# across the syscall so .Lpread_exact sees the original remaining length.
src+='''
.bss
review_flip: .skip 1
.text
review_syscall:
 cmp eax,17
 jne review_actual
 xor byte ptr [rip+review_flip],1
 cmp byte ptr [rip+review_flip],1
 jne review_short
 mov rax,-4
 ret
review_short:
 push rdx
 cmp rdx,7
 jbe review_short_ready
 mov edx,7
review_short_ready:
 syscall
 pop rdx
 ret
review_actual:
 syscall
 ret
'''
(D/'loader.S').write_text(src)
for cmd in (['as','--64','-I',R,'-o',D/'loader.o',D/'loader.S'],['ld','-s','-z','noexecstack','--build-id=none','-o',D/'loader',D/'loader.o']):
 p=S.run(list(map(str,cmd)),capture_output=True,timeout=5);assert p.returncode==0,p.stderr
pack=R/'runtime/pack163/math163.kpack';loader=R/'runtime/pack163/loader.elf'
cat=json.loads((pack.parent/'catalog.json').read_text());ids={e['name']:e['id'] for e in cat['entries']}
rows=[]
for label,i,args in [('abs',ids['math::real160::bits::abs'],[13838435755002691584]),('isqrt',ids['math::disc160::int::isqrt'],[18446744073709551615]),('all67',1,[])]:
 for emit in (False,True):
  options=['--emit',pack,str(i)] if emit else [pack,str(i),*map(str,args)]
  expected=S.run([loader,*options],capture_output=True,timeout=5)
  actual=S.run([D/'loader',*options],capture_output=True,timeout=10)
  assert (actual.returncode,actual.stdout,actual.stderr)==(expected.returncode,expected.stdout,expected.stderr),(label,emit,actual,expected)
  rows.append(dict(case=label,emit=emit,status='PASS',stdout_bytes=len(actual.stdout),stdout_sha256=hashlib.sha256(actual.stdout).hexdigest()))
report=dict(status='PASS',method='Native assembly syscall shim alternates synthetic -EINTR with actual pread calls capped at seven bytes. Results and emitted files match unmodified runtime loader exactly.',loader_sha256=hashlib.sha256(loader.read_bytes()).hexdigest(),cases=rows)
(E/'io-faults.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
