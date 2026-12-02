from pathlib import Path
import subprocess as S,tempfile,os,json
R=Path(__file__).resolve().parents[2];s=(R/'runtime/linalg152/linalg152.S').read_text();a=s.index('.cell_vector:');b=s.index('.cell_scalar:',a);body=s[a:b];rows=[]
faults=[('active_row_bound',' cmp qword ptr [rdi+304],3',' cmp qword ptr [rdi+304],4'),('narrow_row_bound',' cmp qword ptr [rdi+304],7',' cmp qword ptr [rdi+304],8'),('a_row_stride',' mov rsi,[rdi+80]',' mov rsi,[rdi+88]'),('c_row_stride',' add r10,[rdi+24]',' add r10,[rdi+32]'),('upper_width_mask',' shr esi,8',' shr esi,7'),('continuation',' cmp qword ptr [rdi+224],0\n je .cv_start',' cmp qword ptr [rdi+224],0\n jmp .cv_start'),('fma_feature',' test dword ptr [rip+.cpu512],4\n jnz .cv_fma',' test dword ptr [rip+.cpu512],4\n jmp .cv_fma'),('narrow_fma_feature',' test dword ptr [rip+.cpu512],4\n jnz .cv_one_fma',' test dword ptr [rip+.cpu512],4\n jmp .cv_one_fma')]
with tempfile.TemporaryDirectory() as td:
 for name,old,new in faults:
  assert old in body;path=Path(td)/(name+'.S');path.write_text(s[:a]+body.replace(old,new,1)+s[b:]);env=os.environ.copy();env['KRU_LA152_SOURCE']=str(path);p=S.run(['python3','-m','unittest','tests.r154.test_residual','-q'],cwd=R,env=env,capture_output=True,timeout=60);log=(p.stdout+p.stderr).decode(errors='replace');assert 'Assembler messages' not in log;rows.append(dict(mutant=name,killed=p.returncode!=0,exit=p.returncode,diagnostic=log[-2200:]));assert p.returncode!=0,name
(R/'evidence/r154/mutations.json').write_text(json.dumps(rows,indent=2)+'\n');print('Residual mutants8/8detected')
