#!/usr/bin/env python3
"""Check R237 source, typed-Machine and CLI observable parity; packet SIMD gap noted."""
from pathlib import Path
import re,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[1]
WIDE=ROOT/'kru-wide180';CLI=ROOT/'kru'
SOURCES={
 'triple':'''fn f(d:buffer,s:buffer,n:i32,a:i32,b:i32,c:i32)->i32 {
  for i in 0..n {d[i]=((s[i]^a)&b)|c;}ret n;
 }fn main()->i32 {let s:buffer=buf(300);let d:buffer=buf(300);
 let ok:i32=fillbuf(s,85,300);let n:i32=f(d,s,256,17,127,32);ret d[123];}''',
 'dual':'''fn f(d:buffer,s:buffer,t:buffer,n:i32)->i32 {
  for i in 0..n {d[i]=s[i]^t[i];}ret n;
 }fn main()->i32 {let s:buffer=buf(300);let t:buffer=buf(300);let d:buffer=buf(300);
 let ok:i32=fillbuf(s,85,300);let ko:i32=fillbuf(t,29,300);
 let n:i32=f(d,s,t,256);ret d[123];}''',
}
def execute(args):
 p=subprocess.run([str(x) for x in args],capture_output=True,timeout=30)
 assert p.returncode==0,(args,p.returncode,p.stdout,p.stderr)

def disas(path):
 return subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64','-M','intel','--start-address=256',str(path)],text=True,timeout=10)

def main():
 with tempfile.TemporaryDirectory(prefix='kru-r237-replay-') as td:
  t=Path(td)
  for name,src in SOURCES.items():
   source=t/(name+'.kru'); packet=t/(name+'.krmach');source.write_text(src)
   direct=t/(name+'-source'); replay=t/(name+'-machine'); cli=t/(name+'-cli');scalar=t/(name+'-scalar')
   execute([WIDE,source,direct,'--baseline','--ssa-cfg'])
   execute([CLI,'emit-ssa-machine',source,packet])
   execute([WIDE,packet,replay,'--baseline','--ssa-cfg'])
   execute([CLI,'wide-build',packet,cli,'--baseline','--ssa-cfg'])
   execute([WIDE,packet,scalar,'--scalar-loops'])
   assert replay.read_bytes()==cli.read_bytes(),('pinned CLI vs Machine replay bytes',name)
   p=subprocess.run([str(direct)],capture_output=True,timeout=3)
   q=subprocess.run([str(scalar)],capture_output=True,timeout=3)
   packet_result=subprocess.run([str(replay)],capture_output=True,timeout=3)
   result=lambda x:(x.returncode,x.stdout,x.stderr)
   assert result(p)==result(q)==result(packet_result),('source/packet/scalar runtime',name)
   asm=disas(direct)
   expected=r'\bpor\s+xmm0,xmm5\b' if name=='triple' else r'\bpxor\s+xmm0,xmm2\b'
   assert re.search(expected,asm),('missing SIMD',name)
 print('R237 typed-Machine SSA replay: 2 source/packet/scalar semantic-parity cases PASS')
 print('NOTE: source and SSA-Machine ELF bytes differ; packet path does not emit R237 SIMD on these shapes.')
if __name__=='__main__':main()
