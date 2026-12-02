#!/usr/bin/env python3
"""Emission budgets catch reintroduced redundant normalized TwoProduct work."""
import argparse,json,re,subprocess,tempfile
from pathlib import Path
from complex_support import NativeComplex,ROOT
p=argparse.ArgumentParser();p.add_argument('--direct-sse2',action='store_true');args=p.parse_args()
with NativeComplex('prod') as fn,tempfile.TemporaryDirectory() as td:
 p=Path(td)/'prod.elf';p.write_bytes(fn.blob)
 dis=subprocess.run(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={fn.kernel_offset}',str(p)],capture_output=True,text=True,check=True).stdout
 body=[]
 for line in dis.splitlines():
  body.append(line)
  if re.search(r'\bret\b',line):break
 text='\n'.join(body)+'\n'
 ops=re.findall(r'\b(?:addsd|subsd|mulsd|divsd)\b',text)
 direct=re.findall(r'\bmovq\s+%r(?:8|9|10|11|12|13|14|15|bx|di),%xmm[01]',text)
 memory=re.findall(r'\b(?:addsd|subsd|mulsd|divsd)\s+[^\n]*\(%rbp\)',text)
 result={'normalized_two_product_scalar_fp_instructions':len(ops),'r164_fp_instructions':17,'budget':11,'direct_colored_register_sse2_inputs':len(direct),'folded_memory_sse2_inputs':len(memory),'target':'actual emitted native code','isa':'SSE2'}
 out=ROOT/'docs/evidence/r165/complex/structure.json';out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(result,indent=2)+'\n')
 (out.parent/'prod-disassembly.txt').write_text(text)
 print(json.dumps(result))
 assert len(ops)<=11,('redundant Dekker splitter floating operations',len(ops))
 assert not re.search(r'\b(?:vfm\w*|ymm\d+|zmm\d+)\b',text)
 if args.direct_sse2:
  assert len(direct)>=4,('missing direct colored-register SSE2 inputs',len(direct))
