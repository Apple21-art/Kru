#!/usr/bin/env python3
"""R165 general SSE2 emission: exact R164 result/MXCSR wire differential.

Direct typed Machine construction exercises mutable operands, high register
banks, shared spills, joins, backward edges and scalar/pair calls. Every
accepted case must match complete MXCSR, not only result bits. No timings.
"""
from baseline import baseline_root

import argparse,ctypes as C,hashlib,importlib.util,json,mmap,os,random,re,struct,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('typed_pair',ROOT/'tests/r124/test_typed_pair.py');typed=importlib.util.module_from_spec(spec);spec.loader.exec_module(typed)
U=C.c_uint64
class Function:
 def __init__(self,blob,n):
  self.mem=mmap.mmap(-1,len(blob),prot=mmap.PROT_READ|mmap.PROT_WRITE);self.mem.write(blob)
  base=C.addressof(C.c_char.from_buffer(self.mem));libc=C.CDLL(None);libc.mprotect.argtypes=[C.c_void_p,C.c_size_t,C.c_int];assert libc.mprotect(base,len(blob),mmap.PROT_READ|mmap.PROT_EXEC)==0
  off=0x209+struct.unpack_from('<i',blob,0x205)[0]
  with tempfile.NamedTemporaryFile() as t:
   t.write(blob);t.flush();dis=subprocess.run(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',f'--stop-address={off+512}',t.name],capture_output=True,text=True,check=True).stdout
  target=re.search(r'\bcall\s+0x([0-9a-f]+)',dis);assert target,dis
  off=int(target.group(1),16);self.fn=C.CFUNCTYPE(U,*([U]*n))(base+off)
 def close(self):self.fn=None;self.mem.close()
def packet(kind):
 ops=[]
 def add(op,d=0,x=0,y=0,k=0):ops.append((op,d,x,y,k))
 # All twelve parameters remain live across the first FP operations, forcing
 # spills in the leaf bank. Every parameter carries binary64 bits.
 add(46,20,0,11);add(44,21,1,10);add(45,22,2,9);add(47,23,3,8)
 add(44,20,20,4);add(45,21,5,21);add(46,22,22,6);add(47,23,7,23)
 add(44,24,20,21);add(44,25,22,23);add(45,26,24,25)
 if kind=='loop':
  add(1,40,k=0);add(1,41,k=1);add(1,42,k=9)
  begin=len(ops);add(33,43,40,42);br=len(ops);add(8,0,43,k=0)
  add(44,26,26,0);add(45,26,26,0);add(2,40,40,41);add(7,k=begin)
  ops[br]=(8,0,43,0,len(ops))
 if kind=='join':
  add(9,40,0,1);br=len(ops);add(8,0,40,k=0)
  add(45,26,26,2);go=len(ops);add(7,k=0)
  ops[br]=(8,0,40,0,len(ops));add(45,26,3,26)
  ops[go]=(7,0,0,0,len(ops));add(44,26,26,4)
 if kind=='call':
  # Two staged scalar args. CALL changes to the callee-save color bank.
  add(11,70,26);add(11,71,0);add(5,27,1,70,2);add(44,26,27,1)
  add(11,72,26);add(11,73,2);add(39,28,2,72,2);add(45,26,28,29)
 add(6,26)
 regs={i:3 for i in range(74)};regs.update({i:0 for i in range(70,74)})
 main=[(1,0,0,0,0)]+[(11,70+j,0,0,0) for j in range(12)]+[(5,1,1,70,12),(6,1,0,0,0)]
 ops=[(op,d,x+1 if op in (5,39) else x,y,k+len(main) if op in (7,8) else k) for op,d,x,y,k in ops]
 functions=[(main,0),(ops,12)];witnesses=[(3,[],{0:3,1:3}),(3,[3]*12,regs)];second=[0,0]
 if kind=='call':
  functions += [([(46,0,0,1,0),(6,0,0,0,0)],2), ([(44,2,0,1,0),(45,3,0,1,0),(38,2,3,0,0)],2)]
  witnesses += [(3,[3,3],{0:3,1:3}),(3,[3,3],{0:3,1:3,2:3,3:3})];second += [0,3]
 return typed.wire(functions,witnesses,second)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--machine',type=Path,default=Path(os.environ.get('KRU_COMPLEX165_MACHINE',ROOT/'build/r165-complex/machine37.elf')));ap.add_argument('--cases',type=int,default=1500);a=ap.parse_args()
 baseline=baseline_root(required=('compiler/prebuilt/kru-machine37.elf',))/'compiler/prebuilt/kru-machine37.elf'
 report={'cases_per_shape':a.cases,'checks':0,'shapes':{},'control_and_exception_flags':'complete MXCSR compared for backend-only changes','failures':[],'candidate_sha256':hashlib.sha256(a.machine.read_bytes()).hexdigest()}
 with tempfile.TemporaryDirectory() as td:
  d=Path(td);(d/'csr.S').write_text('''.intel_syntax noprefix
.text
.globl getcsr
getcsr: sub rsp,8; stmxcsr [rsp]; mov eax,[rsp]; add rsp,8; ret
.globl setcsr
setcsr: push rdi; ldmxcsr [rsp]; pop rax; ret
.section .note.GNU-stack,"",@progbits
''');subprocess.run(['cc','-shared','-fPIC',d/'csr.S','-o',d/'csr.so'],check=True,capture_output=True)
  csr=C.CDLL(str(d/'csr.so'));csr.getcsr.restype=C.c_uint32;csr.setcsr.argtypes=[C.c_uint32];initial=csr.getcsr()
  try:
   for shape in ['straight','loop','join','call']:
    wire=packet(shape);compiled=[]
    for machine in [baseline,a.machine]:
     p=subprocess.run([machine],input=wire,capture_output=True,timeout=10);assert p.returncode==0,(shape,machine,p.stderr)
     compiled.append(p.stdout)
    assert subprocess.run([a.machine],input=wire,capture_output=True,check=True).stdout==compiled[1]
    (d/f'{shape}.elf').write_bytes(compiled[1]);dis=subprocess.run(['objdump','-D','-b','binary','-m','i386:x86-64',d/f'{shape}.elf'],capture_output=True,text=True,check=True).stdout
    functions=[Function(b,12) for b in compiled];rng=random.Random(165770+len(shape))
    try:
     for case in range(a.cases):
      # Include every exponent class, infinities, NaN payloads, signed zeros,
      # plus equal branch inputs. Rounding directions and FTZ/DAZ vary here:
      # backend correctness is broader than the source numerical profile.
      edge=[0,1<<63,1,1<<52,0x7ff0000000000000,0x7ff0000000000001,0x7ff80000cafebabe,0xfff80000abcdefff,0x7fefffffffffffff]
      args=[rng.getrandbits(64) for _ in range(12)] if case%3 else [edge[(case+j)%len(edge)] for j in range(12)]
      if case%5==0:args[1]=args[0]
      mode=0x1f80|((case%4)<<13)|((case%2)<<15)|(((case//2)%2)<<6)|(case%64)
      results=[]
      for f in functions:
       csr.setcsr(mode);got=f.fn(*args);after=csr.getcsr();results.append((got,after))
      assert results[0]==results[1],(shape,case,mode,[hex(x) for x in args],results)
      report['checks']+=1
    finally:
     for f in functions:f.close()
    # Wire type/format rejection remains atomic and unchanged.
    f,n=struct.unpack_from('<II',wire,8);trailer=16+8*f+8*n
    bad=bytearray(wire);bad[trailer+16+17]=1
    for machine in [baseline,a.machine]:
     p=subprocess.run([machine],input=bad,capture_output=True);assert p.returncode!=0 and not p.stdout,(shape,'bad carrier accepted')
    report['shapes'][shape]={'baseline_image_bytes':len(compiled[0]),'candidate_image_bytes':len(compiled[1]),'cases':a.cases,'malformed_carrier_rejected':True}
  finally:csr.setcsr(initial)
 out=ROOT/'docs/evidence/r165/complex/machine.json';out.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
if __name__=='__main__':main()
