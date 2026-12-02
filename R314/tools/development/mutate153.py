"""Known non-equivalent native faults in every new ISA,isolated source copies."""
from pathlib import Path
import subprocess as S,tempfile,os,json
R=Path(__file__).resolve().parents[2];source=(R/'runtime/linalg152/linalg152.S').read_text();rows=[]
mutants=[('sse2_product',' mulpd xmm13,xmm12',' addpd xmm13,xmm12',0,'matrix'),('avx_ordered',' vmulpd ymm11,ymm10,ymm8',' vaddpd ymm11,ymm10,ymm8',1,'matrix'),('avx_fma',' vfmadd231pd ymm0,ymm10,ymm8',' vfmadd231pd ymm0,ymm10,ymm9',1,'matrix'),('fma_gate',' test dword ptr [rip+.cpu512],4\n jnz .b_256_fma',' test dword ptr [rip+.cpu512],4\n jmp .b_256_fma',1,'portable'),('direct_tail_guard','cmp rax,1\n jne .tail_ready','cmp rax,1\n nop',0,'matrix'),('bulk_copy_source',' movupd xmm0,[r13+0]',' movupd xmm0,[r13+16]',0,'qemu'),('illegal_sse2_avx','.kernel_sse2:\n','.kernel_sse2:\n vzeroupper\n',0,'qemu')]
with tempfile.TemporaryDirectory() as td:
 for name,a,b,cap,kind in mutants:
  assert a in source,name
  qemu=Path(envq) if (envq:=os.environ.get('KRU_QEMU153')) else R.parent/'dev-qemu153/usr/bin/qemu-x86_64-static'
  if kind=='qemu' and not qemu.exists():rows.append(dict(mutant=name,killed=None,status='SKIP development QEMU unavailable'));continue
  p=Path(td)/(name+'.S');p.write_text(source.replace(a,b,1));env=os.environ.copy();env.update(KRU_LA152_SOURCE=str(p),KRU_LA153_CAP=str(cap),KRU_LA153_SOURCE=str(p),KRU_QEMU_MODELS153='qemu64')
  if kind=='matrix':cmd=['python3','-m','unittest','tests.r152.test_matrix','-q']
  elif kind=='portable':
   # Portable test reads the source directly; copy its text into a temporary
   # module with R kept at this real project root,then substitute our source.
   test=(R/'tests/r153/test_portable.py').read_text().replace('R=Path(__file__).resolve().parents[2]','R=Path('+repr(str(R))+')').replace("(R/'runtime/linalg152/linalg152.S').read_text()",'Path('+repr(str(p))+').read_text()');f=Path(td)/'test_mutant.py';f.write_text(test);cmd=['python3','-m','unittest','discover','-s',td,'-p','test_mutant.py','-q']
  else:cmd=['python3','-m','tests.r153.emulated']
  run=S.run(cmd,cwd=R,env=env,capture_output=True,timeout=60);log=(run.stdout+run.stderr).decode(errors='replace');assert 'Assembler messages' not in log,(name,log);row=dict(mutant=name,killed=run.returncode!=0,exit=run.returncode,diagnostic=log[-1800:]);rows.append(row);assert row['killed'],name
(R/'evidence/r153/mutations.json').write_text(json.dumps(rows,indent=2)+'\n');print('R153 new-subsystem mutants',sum(r.get('killed') is True for r in rows),'/',sum(r.get('killed') is not None for r in rows),'detected; skipped',sum(r.get('killed') is None for r in rows))
