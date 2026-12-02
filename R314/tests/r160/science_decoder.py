"""Independent object instruction-boundary check;not an ISA/relocation proof."""
from pathlib import Path
import subprocess as S,hashlib,json,tempfile,shutil
from tools.development.audit_x86 import decode
R=Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory() as td:
 d=Path(td);obj=d/'science160.o';S.run([R/'kru','runtime','object','science160',obj],check=True);raw=d/'text.bin';S.run(['objcopy','-O','binary','--only-section=.text',obj,raw],check=True);blob=raw.read_bytes()
 a=decode('objdump',['-D','-b','binary','-m','i386:x86-64','--disassemble-zeroes','--insn-width=16',str(raw)],'GNU',0)
 b=decode('llvm-objdump',['-d','--disassemble-zeroes','--triple=x86_64-pc-linux-gnu',str(obj)],'LLVM',0)
 for label,items in [('GNU',a),('LLVM',b)]:
  cursor=0
  for at,code in sorted(items.items()):assert at==cursor and blob[at:at+len(code)]==code,(label,at,cursor);cursor+=len(code)
  assert cursor==len(blob),(label,cursor,len(blob))
 assert a==b,'Decoder disagreement'
 report=dict(status='PASS',instructions=len(a),text_bytes=len(blob),object_sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),text_sha256=hashlib.sha256(blob).hexdigest(),scope='GNU/LLVM object .text byte/boundary agreement. Relocation fields are placeholders;not a proof of instruction intent,ABI or linked semantics.',gnu=S.check_output(['objdump','--version'],text=True).splitlines()[0],llvm=S.check_output(['llvm-objdump','--version'],text=True).splitlines()[0]);(R/'evidence/r160/science/decoder-final.json').write_text(json.dumps(report,indent=2)+'\n');print(report)
