"""Protected call stack for both residual shapes and all flags/ISA caps."""
from pathlib import Path
import subprocess as S,tempfile,resource,json,struct
R=Path(__file__).resolve().parents[2];base=(R/'examples/native/linalg152.S').read_text();rows=[]
def nocore():resource.setrlimit(resource.RLIMIT_CORE,(0,0))
with tempfile.TemporaryDirectory() as td:
 d=Path(td)
 for cap in range(3):
  S.run(['as','--64','--defsym',f'LA153_MAX_ISA={cap}','-o',d/'la.o',R/'runtime/linalg152/linalg152.S'],check=True,capture_output=True)
  for m,n,k in ((8,17,65),(7,15,129),(3,7,65),(8,25,65)):
   brs=2*n+1;bc=k*brs
   for flags in range(4):
    prefix=base[:base.index('.data')].replace('mov ecx,128',f'mov ecx,{m*n}').replace('mov rax,0x4031000000000000',f'mov rax,{int.from_bytes(struct.pack("d",float(k)),"little")}')
    source=prefix+f'\n.data\n.balign 8\nav: .quad a,{m*k},0,{m},{k},{k},1\nbv: .quad b,{bc},{2*(n-1)},{k},{n},{brs},-2\ncv: .quad out,{m*n},0,{m},{n},{n},1\na: .rept {m*k}\n.double 1\n.endr\nb: .rept {bc}\n.double 1\n.endr\n.bss\n.balign 64\nout: .skip {m*n*8}\nworkspace: .skip 16384\n.section .note.GNU-stack,"",@progbits\n';(d/'main.S').write_text(source)
    S.run(['as','--64','--defsym',f'MATRIX_FLAGS={flags}','-o',d/'main.o',d/'main.S'],check=True,capture_output=True);S.run(['ld','-s','-z','noexecstack','--build-id=none','-o',d/'main',d/'main.o',d/'la.o'],check=True,capture_output=True);p=S.run([d/'main'],capture_output=True,preexec_fn=nocore,timeout=4);rows.append(dict(cap=cap,shape=[m,n,k],flags=flags,stack=512,exit=p.returncode));assert p.returncode==0,rows[-1]
    if cap==2 and m==8 and n==17 and flags==0:
     S.run(['as','--64','--defsym','MATRIX_FLAGS=0','--defsym','STACK_BUDGET=496','-o',d/'bad.o',d/'main.S'],check=True,capture_output=True);S.run(['ld','-s','-z','noexecstack','--build-id=none','-o',d/'bad',d/'bad.o',d/'la.o'],check=True,capture_output=True);p=S.run([d/'bad'],capture_output=True,preexec_fn=nocore,timeout=4);assert p.returncode==-11;rows.append(dict(stack=496,exit=p.returncode,expected=-11))
(R/'evidence/r154/stack.json').write_text(json.dumps(rows,indent=2)+'\n');print('Protected stack48positive+496Bnegative PASS')
