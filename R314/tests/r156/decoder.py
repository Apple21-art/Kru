from pathlib import Path
import sys,subprocess as S,tempfile,hashlib,json
R=Path(__file__).resolve().parents[2];sys.path.insert(0,str(R));from tools.development.audit_x86 import decode
obj=R/'build/r155/pinned.o';obj.parent.mkdir(parents=True,exist_ok=True);S.run([R/'kru','bigint53-object',obj],check=True,capture_output=True)
with tempfile.TemporaryDirectory() as td:
 p=Path(td)/'text.bin';S.run(['objcopy','-O','binary','--only-section=.text',obj,p],check=True);blob=p.read_bytes();a=decode('objdump',['-D','-b','binary','-m','i386:x86-64','--disassemble-zeroes','--insn-width=16',str(p)],'GNU',0);b=decode('llvm-objdump',['-d','--disassemble-zeroes','--triple=x86_64-pc-linux-gnu',str(obj)],'LLVM',0);assert a==b;cursor=0
 for pos,raw in sorted(a.items()):assert pos==cursor and blob[pos:pos+len(raw)]==raw;cursor+=len(raw)
 assert cursor==len(blob)
 print(json.dumps(dict(scope='Whole BigInt object .text independent GNU/LLVM boundary/byte consistency; no instruction semantic/ABI proof.',instructions=len(a),text_bytes=len(blob),object_bytes=obj.stat().st_size,object_sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),text_sha256=hashlib.sha256(blob).hexdigest())))
