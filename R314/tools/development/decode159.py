"""Whole native text: two independent decoder boundaries, not an ISA proof."""
from pathlib import Path
import subprocess as S,re,json,hashlib
R=Path(__file__).resolve().parents[2];D=R/'build/r159';E=R/'evidence/r159';obj=D/'pinned.o';raw=D/'text.bin'
S.run(['objcopy','-O','binary','--only-section=.text',obj,raw],check=True);blob=raw.read_bytes()
pat=re.compile(r'^\s*([0-9a-f]+):\s+((?:[0-9a-f]{2}[ \t]+)*[0-9a-f]{2})\s+(\S.*)$',re.I)
cmds=[['objdump','-d','-j','.text','--disassemble-zeroes','--insn-width=16',obj],['llvm-objdump','-d','-j','.text','--disassemble-zeroes',obj]];decoded=[]
for cmd in cmds:
 text=S.check_output(cmd,text=True);rows={}
 for line in text.splitlines():
  m=pat.match(line)
  if m:
   addr=int(m[1],16);code=bytes.fromhex(m[2]);assert not any(x in m[3] for x in ['(bad)','<unknown>','.byte']);assert addr not in rows;rows[addr]=code
 cursor=0
 for a,b in sorted(rows.items()):assert a==cursor and blob[a:a+len(b)]==b;cursor+=len(b)
 assert cursor==len(blob);decoded.append(rows)
assert decoded[0]==decoded[1]
result=dict(object_sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),object_bytes=obj.stat().st_size,text_sha256=hashlib.sha256(blob).hexdigest(),text_bytes=len(blob),matching_instruction_boundaries=len(decoded[0]),tools=[S.check_output([c[0],'--version'],text=True).splitlines()[0] for c in cmds],scope='Whole .text byte/length/boundary agreement only; not machine semantics, ABI, memory or whole-language proof.')
(E/'decoder.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
