"""Controlled missing-CPU/XCR0 fallbacks and real guard-stack checks."""
from pathlib import Path
import subprocess as S,tempfile,os,json,resource,hashlib
R=Path(__file__).resolve().parents[2];source=(R/'runtime/linalg152/linalg152.S').read_text();rows=[]
def nocore():resource.setrlimit(resource.RLIMIT_CORE,(0,0))
with tempfile.TemporaryDirectory() as td:
 d=Path(td)
 for name,a,b in [('cpu_unsupported','cmp ecx,0x18000000\n jne .detect_no','cmp ecx,0x18000000\n jmp .detect_no'),('xstate_missing','and eax,0xe6','xor eax,eax')]:
  assert a in source;p=d/(name+'.S');p.write_text(source.replace(a,b));env=os.environ.copy();env['KRU_LA152_SOURCE']=str(p)
  run=S.run(['python3','-m','unittest','tests.r152.test_matrix','-q'],cwd=R,env=env,capture_output=True,timeout=45);rows.append(dict(gate=name,exit=run.returncode));assert run.returncode==0,(name,run.stderr[-1500:])
 S.run(['as','--64','-o',d/'la.o',R/'runtime/linalg152/linalg152.S'],check=True)
 S.run(['strip','--strip-unneeded',d/'la.o'],check=True)
 for budget,flags,expect in [(512,0,0),(512,1,0),(512,2,0),(496,0,-11)]:
  S.run(['as','--64','--defsym',f'STACK_BUDGET={budget}','--defsym',f'MATRIX_FLAGS={flags}','-o',d/'main.o',R/'examples/native/linalg152.S'],check=True);S.run(['ld','-s','-z','noexecstack','--build-id=none','-o',d/'main',d/'main.o',d/'la.o'],check=True)
  p=S.run([d/'main'],capture_output=True,preexec_fn=nocore,timeout=4);rows.append(dict(stack_budget=budget,flags=flags,exit=p.returncode,expected=expect));assert p.returncode==expect,rows[-1]
 # Development assembly equals the production reconstructed object byte for byte.
 p=S.run([R/'kru','runtime','object','linalg152',d/'pinned.o'],capture_output=True);assert p.returncode==0,p.stderr;assert (d/'pinned.o').read_bytes()==(d/'la.o').read_bytes()
 # Freestanding caller executable's maintained ledger reproduces offline output.
 S.run(['as','--64','-o',d/'main.o',R/'examples/native/linalg152.S'],check=True);S.run(['ld','-s','-z','noexecstack','--build-id=none','-o',d/'main',d/'main.o',d/'la.o'],check=True)
 assert (d/'main').read_bytes()==bytes.fromhex((R/'examples/native/linalg152.elf.hex').read_text())
 rows.append(dict(gate='pinned_object_and_demo_replay',exit=0))
(R/'evidence/r152/platform.json').write_text(json.dumps(rows,indent=2)+'\n');print('Platform/stack/reconstruction PASS',rows)
