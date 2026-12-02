from pathlib import Path
import hashlib
r=Path(__file__).resolve().parents[2];base=(r/'tests/r154/baselines/r153.S').read_text();s=base
(r/'tests/r154/baselines/r153.S').write_text(base)
definition='.ifndef LA153_MAX_ISA\n.equ LA153_MAX_ISA,2\n.endif\n';assert s.count(definition)==1;s=s.replace(definition,'');s=s.replace('.intel_syntax noprefix\n','.intel_syntax noprefix\n'+definition,1)
s=s.replace(' cmp qword ptr [rsp+16],8\n jb .choose_packing\n call .detect512',''' /* Narrow columns benefit only from the masked wide residual. Retain the
  * old shortcut when this build/CPU cannot use it. Initial cache=-1 probes. */
.if LA153_MAX_ISA < 2
 cmp qword ptr [rsp+16],8
 jb .choose_packing
.else
 cmp qword ptr [rsp+16],8
 jae .vector_detect
 test dword ptr [rip+.cpu512],2
 jz .choose_packing
.endif
.vector_detect:
 call .detect512''',1)
s=s.replace('.b_tail_call512:\n call .cell_vector\n.b_tail_after:\n inc r12\n cmp r12,r13','''.b_tail_call512:
 mov rax,r13
 sub rax,r12
 mov r9d,4
 cmp qword ptr [rsp+280],8
 ja .b_tail_limit_set
 mov r9d,8
.b_tail_limit_set:
 cmp rax,r9
 cmova rax,r9
.b_tail_rows_set:
 mov [rsp+304],rax
 call .cell_vector
 add r12,[rsp+304]
 jmp .b_tail_rows_next
.b_tail_after:
 inc r12
.b_tail_rows_next:
 cmp r12,r13''',1)
a=s.index('/* Masked one-row tail');b=s.index('\n.cell_scalar:',a);old=s[a:b];pre=old[:old.index(' vpxord zmm0')]
pre=pre.replace('/* Masked one-row tail,1..16columns. Only valid B/C lanes are loaded/stored.\n * rdi=frame,rsi=i,rdx=j,rcx=kstart,r8=klength. */','''/* Eight accumulators:1..8rows x1..8cols,or1..4rows x9..16cols.
 * Frame304 is active rows. Narrow loops use embedded scalar A broadcasts.
 * B loads are shared; each active accumulator preserves ascending K.
 * Row-bound branches precede every additional A/C access. No extra stack.
 * rdi=frame,rsi=i,rdx=j,rcx=kstart,r8=klength. */''')
body=pre+'\n\n'+''.join(f' vpxord zmm{v},zmm{v},zmm{v}\n' for v in range(8))
body+=''' mov ecx,[rdi+280]
 mov esi,1
 shl esi,cl
 dec esi
 kmovw k1,esi
 shr esi,8
 kmovw k2,esi
 cmp qword ptr [rdi+224],0
 je .cv_start
 mov rax,r10
 cmp qword ptr [rdi+280],8
 jbe .cv_one_load
'''
for row in range(4):
 body+=f' vmovupd zmm{2*row}{{k1}}{{z}},[rax]\n vmovupd zmm{2*row+1}{{k2}}{{z}},[rax+64]\n'
 if row<3:body+=f' cmp qword ptr [rdi+304],{row+1}\n je .cv_start\n add rax,[rdi+24]\n'
body+=' jmp .cv_start\n.cv_one_load:\n'
for row in range(8):
 body+=f' vmovupd zmm{row}{{k1}}{{z}},[rax]\n'
 if row<7:body+=f' cmp qword ptr [rdi+304],{row+1}\n je .cv_start\n add rax,[rdi+24]\n'
body+='''.cv_start:
 mov rcx,[rdi+88]
 mov rsi,[rdi+80]
 cmp qword ptr [rdi+280],8
 jbe .cv_one_select
 test dword ptr [rdi+208],1
 jz .cv_ordered
 test dword ptr [rip+.cpu512],4
 jnz .cv_fma
 jmp .cv_ordered
.cv_one_select:
 test dword ptr [rdi+208],1
 jz .cv_one_ordered
 test dword ptr [rip+.cpu512],4
 jnz .cv_one_fma
 jmp .cv_one_ordered
'''
for narrow in (False,True):
 for fused in (False,True):
  label=('one_' if narrow else '')+('fma' if fused else 'ordered');body+=f'.cv_{label}:\n vmovupd zmm8{{k1}}{{z}},[rdx]\n'
  if not narrow:body+=' vmovupd zmm9{k2}{z},[rdx+64]\n'
  body+=' mov rax,r11\n';count=8 if narrow else 4
  for row in range(count):
   if narrow:
    if fused:body+=f' vfmadd231pd zmm{row},zmm8,[rax]{{1to8}}\n'
    else:body+=f' vmulpd zmm11,zmm8,[rax]{{1to8}}\n vaddpd zmm{row},zmm{row},zmm11\n'
   else:
    body+=' vbroadcastsd zmm10,[rax]\n'
    for half in range(2):
     acc=2*row+half;src=8+half
     if fused:body+=f' vfmadd231pd zmm{acc},zmm10,zmm{src}\n'
     else:body+=f' vmulpd zmm11,zmm10,zmm{src}\n vaddpd zmm{acc},zmm{acc},zmm11\n'
   if row<count-1:body+=f' cmp qword ptr [rdi+304],{row+1}\n je .cv_{label}_next\n add rax,rsi\n'
  body+=f'.cv_{label}_next:\n add r11,rcx\n add rdx,r9\n dec r8\n jnz .cv_{label}\n jmp .cv_store\n'
body+='.cv_store:\n cmp qword ptr [rdi+280],8\n jbe .cv_one_store\n'
for row in range(4):
 body+=f' vmovupd [r10]{{k1}},zmm{2*row}\n vmovupd [r10+64]{{k2}},zmm{2*row+1}\n'
 if row<3:body+=f' cmp qword ptr [rdi+304],{row+1}\n je .cv_done\n add r10,[rdi+24]\n'
body+=' jmp .cv_done\n.cv_one_store:\n'
for row in range(8):
 body+=f' vmovupd [r10]{{k1}},zmm{row}\n'
 if row<7:body+=f' cmp qword ptr [rdi+304],{row+1}\n je .cv_done\n add r10,[rdi+24]\n'
body+='.cv_done:\n vzeroupper\n ret\n';s=s[:a]+body+s[b:]
(r/'runtime/linalg152/linalg152.S').write_text(s)
h=hashlib.sha256(s.encode()).hexdigest();print(h);assert h=='d5f6c4759f776c7d5b6453ada38955a0c96b202eba454abf37ed189b7129c8d2','Reconstruction differs from reviewed source'
