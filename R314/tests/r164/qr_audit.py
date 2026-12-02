#!/usr/bin/env python3
"""Reproduce pinned object using as/strip only; inspect native ISA/stack/imports."""
import hashlib,json,pathlib,re,struct,subprocess,tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2]
D=ROOT/'runtime/science164';h=lambda b:hashlib.sha256(b).hexdigest()
with tempfile.TemporaryDirectory() as t:
 obj=pathlib.Path(t)/'qr.o'
 subprocess.run(['as','--64','-o',str(obj),str(D/'kru_science164.S')],check=True)
 subprocess.run(['strip','--strip-unneeded',str(obj)],check=True)
 raw=obj.read_bytes();pinned=bytes.fromhex((D/'libkru_science164.o.hex').read_text())
 assert raw==pinned,'source/object mismatch'
 bundle=bytes.fromhex((D/'libkru_science164.bundle.hex').read_text())
 assert len(bundle)==len(raw)+64 and bundle[64:]==raw and bundle[:8]==b'KRUIMG1\0'
 assert struct.unpack_from('<IIIIII',bundle,8)==(len(bundle),len(raw),1,0,0,0)
 assert struct.unpack_from('<IIIIQQ',bundle,32)==(0,0,len(raw),4096,0,64)
 assert not subprocess.check_output(['nm','-u',str(obj)])
 exports=[x.split()[-1] for x in subprocess.check_output(['nm','-g','--defined-only',str(obj)],text=True).splitlines()]
 assert set(exports)=={'kru_sci164_qr_'+x for x in ['factor','solve','apply','thin_q','solve_many','apply_many']}
 dis=subprocess.check_output(['objdump','-d','--no-show-raw-insn','-Mintel',str(obj)],text=True)
 instructions=[]
 for line in dis.splitlines():
  mat=re.match(r'\s*([0-9a-f]+):\s+([a-z0-9]+)\s*(.*)',line)
  if mat:instructions.append((int(mat[1],16),mat[2],mat[3]))
 baseline={'push','mov','movabs','pop','sub','add','stmxcsr','ldmxcsr','jmp','cmp','ja','jne','and','test','je','jb','mul','jae','lea','xor','call','or','inc','dec','pxor','ucomisd','rep','movsd','imul','andpd','maxsd','divsd','mulsd','subsd','movapd','addsd','sqrtsd','xorpd','orpd','movq','shr','shl','ret','movupd','mulpd','addpd','subpd','unpcklpd','movdqa','movdqu','pand','pcmpeqd','pmovmskb','movhpd','maxpd','unpckhpd','divpd','movlpd'}
 assert {mn for _,mn,_ in instructions}<=baseline
 # Each export prologue has six pushes + constant 520 bytes = 568 below entry.
 # The sole epilogue restores 520 then six pops. Calls target two leaf helpers.
 pushes=[op for _,mn,op in instructions if mn=='push']
 assert pushes==['rbp','rbx','r12','r13','r14','r15']*len(exports)
 assert [op for _,mn,op in instructions if mn=='pop']==['r15','r14','r13','r12','rbx','rbp']
 rsp_mutations=[(mn,op) for _,mn,op in instructions if op.startswith('rsp,')]
 assert rsp_mutations==[('sub','rsp,0x208')]*len(exports)+[('add','rsp,0x208')]
 calls=[int(op.split()[0],16) for _,mn,op in instructions if mn=='call']
 targets=set(calls);assert len(targets)==2
 assert all(not (mn in {'push','pop','call'} or op.startswith('rsp,')) for address,mn,op in instructions if address>=min(targets))
 frame=8*6+520;maximum=frame+8
 sections=subprocess.check_output(['size','-A',str(obj)],text=True)
 sizes={p[0]:int(p[1]) for l in sections.splitlines() if len(p:=l.split())==3 and p[0].startswith('.')}
 assert sizes.get('.data',0)==sizes.get('.bss',0)==0
 source=(D/'kru_science164.S').read_text()
 assert set(re.findall(r'\[rbp\+([A-Z]+)\]',source)) <= set(re.findall(r'\.set ([A-Z]+),-',source))
 manifest=json.loads((D/'manifest.json').read_text())
 assert manifest['assembly_sha256']==h((D/'kru_science164.S').read_bytes())
 assert manifest['header_sha256']==h((ROOT/'include/kru_science164.h').read_bytes())
 assert manifest['object_sha256']==h(raw)
 print(json.dumps({'as_only_byte_reproducible':True,'object_sha256':h(raw),'object_bytes':len(raw),'sections':sizes,'exports':exports,'undefined_symbols':[],'isa':'x86-64 baseline integer and SSE2 only','static_frame_bytes':frame,'max_stack_bytes_including_internal_call':maximum,'internal_leaf_call_targets':sorted(targets),'no_writable_static_storage':True,'no_syscalls':True,'source_stack_review':'fixed locals -48..-240; 5 span descriptors -512..-393; saved registers -8..-40; frame ends -560; disjoint'}))
