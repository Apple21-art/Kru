"""Development-only native mutants, isolated sources; never alter pinned bytes."""
from pathlib import Path
import tempfile,subprocess as S,os,json
R=Path(__file__).resolve().parents[2];source=(R/'runtime/linalg152/linalg152.S').read_text();rows=[]
mutants=[('scalar_product',' mulsd xmm1,[r9]',' addsd xmm1,[r9]'),('extent_bound',' cmp r15,r9\n jae .v_bad',' cmp r15,r9\n ja .v_bad'),('output_alias',' jnz .err2\n mov rdx,[rsp+152]',' nop\n mov rdx,[rsp+152]'),('injective_rows',' cmp rax,[rdi+8]\n jae .i_good',' cmp rax,[rdi+8]\n ja .i_good'),('pack_stride',' add r12,256',' add r12,248'),('pack_offset',' mov rdx,[rdi+264]\n lea rdx,[rdx*8]',' mov rdx,[rdi+264]\n lea rdx,[rdx*4]'),('tail_store',' vmovupd [r10]{k1},zmm0',' vmovupd [r10]{k1},zmm1'),('panel_init',' sete al\n mov [rsp+384]',' setne al\n mov [rsp+384]'),('fma_accumulator',' vfmadd231pd zmm0,zmm26,zmm24',' vfmadd231pd zmm0,zmm26,zmm25'),('descriptor_wrap',' cmp rdi,-56\n jae .v_null',' cmp rdi,-56\n ja .v_null')]
with tempfile.TemporaryDirectory() as td:
 for name,a,b in mutants:
  assert a in source,name;p=Path(td)/(name+'.S');p.write_text(source.replace(a,b,1));env=os.environ.copy();env['KRU_LA152_SOURCE']=str(p)
  run=S.run(['python3','-m','unittest','tests.r152.test_matrix','-q'],cwd=R,env=env,stdout=S.PIPE,stderr=S.STDOUT,timeout=45)
  # Detect actual behavioral assertions/signal; assembly failure is no kill.
  log=run.stdout.decode(errors='replace');assert 'Assembler messages' not in log,(name,log)
  row=dict(mutant=name,killed=run.returncode!=0,returncode=run.returncode,diagnostic=log[-1800:]);rows.append(row);assert row['killed'],name
(R/'evidence/r152/mutations.json').write_text(json.dumps(rows,indent=2)+'\n');print('Native mutations:',sum(r['killed'] for r in rows),'/',len(rows),'detected; bounded touched-subsystem evidence, not200mutants')
