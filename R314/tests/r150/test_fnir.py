import unittest,subprocess as S,tempfile,os
from pathlib import Path
from tools.development import fnir150
R=Path(__file__).resolve().parents[2]
class LocalIR(unittest.TestCase):
 @classmethod
 def setUpClass(c):
  c.temp=tempfile.TemporaryDirectory();c.old=Path(c.temp.name)/"old-ssa"
  c.old.write_bytes(bytes.fromhex((R/"tests/r150/ssa149_1.elf.hex").read_text()));c.old.chmod(0o755)
  import hashlib
  assert hashlib.sha256(c.old.read_bytes()).hexdigest()=="c0e73e9e48d375ff7b9ab532ff46a845727b5c0d593c2ac5389bd9b60a8e8491"
  c.samples=[]
  for n in ['examples/showcase/01_mixed_integers.kru','examples/showcase/04_control_flow.kru','tests/conformance/fixtures/l3_two_gpr_aggregate_return_r128.kru']:
   with tempfile.TemporaryDirectory() as td:
    p=Path(td)/'ssa';S.run([R/'kru','typed-ssa',R/n,p],check=True,capture_output=True);c.samples.append(p.read_bytes())
 def test_reference_exact_roundtrip(self):
  for s in self.samples:
   b=fnir150.pack_ssa(s);self.assertEqual(b[:8],b'KRFN0150');self.assertEqual(fnir150.unpack_ssa(b),s)
 def test_reference_rejects_damage(self):
  b=bytearray(fnir150.pack_ssa(self.samples[1]));b[-1]^=1
  with self.assertRaises(ValueError):fnir150.unpack_ssa(bytes(b))
 def test_native_produces_and_consumes_local_values(self):
  stage=Path(os.environ.get('KRU_SSA150_STAGE',R/'compiler/prebuilt/kru-ssa37.elf'))
  for s in self.samples:
   p=S.run([stage,'--function-ir'],input=s,capture_output=True);self.assertEqual(p.returncode,0,p.stderr);self.assertEqual(p.stdout,fnir150.pack_ssa(s))
   again=S.run([stage,'--function-ir'],input=p.stdout,capture_output=True);self.assertEqual((again.returncode,again.stdout),(0,p.stdout),again.stderr)
   old=S.run([self.old],input=s,capture_output=True);new=S.run([stage],input=p.stdout,capture_output=True);self.assertEqual((new.returncode,new.stdout),(old.returncode,old.stdout),new.stderr)

 def test_generated_loop_and_parameter_matrix(self):
  stage=Path(os.environ.get('KRU_SSA150_STAGE',R/'compiler/prebuilt/kru-ssa37.elf'))
  for seed in range(120):
   ty='u64' if seed%2 else 'u32';n=seed%11+1;step=seed%9+1;mask=(1<<(64 if ty=='u64' else 32))-1;x=seed+3;acc=x
   for i in range(n):acc=((acc^i)*step+x)&mask
   code=f'fn mix(x: {ty}, n: {ty}) -> {ty} {{var i: {ty} := 0;var a: {ty} := x;while i<n {{a=(a^i)*{step}{ty}+x;i=i+1;}}ret a;}}\npub fn main()->i32 {{assert_equal(mix({x}{ty},{n}{ty}),{acc}{ty});ret 0;}}\n'
   with tempfile.TemporaryDirectory() as td:
    src=Path(td)/'p.kru';ssa=Path(td)/'p.ssa';src.write_text(code);p=S.run([R/'kru','typed-ssa',src,ssa],capture_output=True);self.assertEqual(p.returncode,0,p.stderr);raw=ssa.read_bytes()
    packed=S.run([stage,'--function-ir'],input=raw,capture_output=True);self.assertEqual(packed.returncode,0,(seed,packed.stderr));self.assertEqual(packed.stdout,fnir150.pack_ssa(raw),seed)
    machine=S.run([stage],input=packed.stdout,capture_output=True);baseline=S.run([self.old],input=raw,capture_output=True);self.assertEqual((machine.returncode,machine.stdout),(baseline.returncode,baseline.stdout),(seed,machine.stderr))

 def test_native_rejects_corruption_before_output(self):
  import struct,hashlib
  stage=Path(os.environ.get('KRU_SSA150_STAGE',R/'compiler/prebuilt/kru-ssa37.elf'))
  raw=self.samples[1];packet=fnir150.pack_ssa(raw);nf,nn,np=struct.unpack_from('<3I',packet,12);prefix=72+16*nf+8*np;h=struct.unpack_from('<I',raw,8)[0];nodes=prefix+32+h
  cases=[packet[:i] for i in [0,7,39,71,72,len(packet)-1]]+[packet+b'\0']
  for off in [8,12,16,20,24,28,32,36,40,72,76,80,84,prefix+28,nodes+8,nodes+12]:
   b=bytearray(packet);struct.pack_into('<I',b,off,0xffffffff);cases.append(bytes(b))
  for b in cases:
   p=S.run([stage],input=b,capture_output=True,timeout=3);self.assertEqual(p.returncode,1);self.assertEqual(p.stdout,b'')
  # Rehash a structurally well-sized stream whose value is outside its local scope.
  b=bytearray(packet);struct.pack_into('<I',b,nodes+8,0x10000000|512)
  p=S.run([stage],input=b,capture_output=True,timeout=3);self.assertEqual(p.returncode,1);self.assertEqual(p.stdout,b'')

 def test_cli_full_native_roundtrip_and_atomic_rejection(self):
  with tempfile.TemporaryDirectory() as td:
   d=Path(td);src=R/'examples/showcase/04_control_flow.kru';fn=d/'p.fn';machine=d/'p.machine';elf=d/'p.elf';direct=d/'direct'
   for cmd in [[R/'kru','typed-fnir',src,fn],[R/'kru','fnir-machine',fn,machine],[R/'kru','fnir-build',fn,elf],[R/'kru','fast-build',src,direct]]:
    p=S.run(cmd,capture_output=True,timeout=20);self.assertEqual(p.returncode,0,p.stderr)
   self.assertEqual(elf.read_bytes(),direct.read_bytes());self.assertEqual(S.run([elf],capture_output=True).returncode,0)
   fn.write_bytes(fn.read_bytes()[:-1]);elf.write_bytes(b'SENTINEL')
   p=S.run([R/'kru','fnir-build',fn,elf],capture_output=True,timeout=20);self.assertEqual(p.returncode,1);self.assertEqual(elf.read_bytes(),b'SENTINEL');self.assertFalse(list(d.glob('.kru-unified37.*')))

 def test_source_fixture_matrix(self):
  stage=Path(os.environ.get('KRU_SSA150_STAGE',R/'compiler/prebuilt/kru-ssa37.elf'))
  import json
  cases=json.loads((R/'tests/conformance/cases.json').read_text())['cases']
  paths=sorted(set(R/c['source'] for c in cases if c['expect']=='implemented'))
  paths+=sorted((R/'tests/r120/fixtures').glob('*.kru'))+sorted((R/'tests/r121/fixtures').glob('*.kru'))+sorted((R/'tests/r125/fixtures').glob('*.kru'))
  checked=0
  for src in paths:
   with tempfile.TemporaryDirectory() as td:
    d=Path(td);ssa=d/'p.ssa';hir=d/'p.hir'
    p=S.run([R/'kru','typed-ssa',src,ssa],capture_output=True,timeout=20)
    self.assertEqual(p.returncode,0,(src,p.stderr))
    raw=ssa.read_bytes();expected=fnir150.pack_ssa(raw)
    p=S.run([stage,'--function-ir'],input=raw,capture_output=True,timeout=3);self.assertEqual((p.returncode,p.stdout),(0,expected),(src,p.stderr))
    p=S.run([R/'kru','typed-hir',src,hir],capture_output=True,timeout=20);self.assertEqual(p.returncode,0,p.stderr)
    p=S.run([stage,'--function-ir'],input=hir.read_bytes(),capture_output=True,timeout=3);self.assertEqual((p.returncode,p.stdout),(0,expected),(src,p.stderr))
    baseline=S.run([self.old],input=raw,capture_output=True,timeout=3);p=S.run([stage],input=expected,capture_output=True,timeout=3);self.assertEqual((p.returncode,p.stdout),(baseline.returncode,baseline.stdout),(src,p.stderr));self.assertEqual(p.returncode,0,src)
    checked+=1
  self.assertGreaterEqual(checked,50)
  print("R150 native source fixtures:",checked)

 def test_digest_valid_semantic_corruption_is_rejected(self):
  # A matching SHA only checks identity. Independent reconstruction must still
  # reject a legal local reference that changes the claimed SSA computation.
  import struct
  raw=bytearray(self.samples[0]);base=32+struct.unpack_from('<I',raw,8)[0]
  original=struct.unpack_from('<I',raw,base+17*96+12)[0]
  self.assertNotEqual(original,1);struct.pack_into('<I',raw,base+17*96+12,1)
  packet=fnir150.pack_ssa(bytes(raw));self.assertEqual(fnir150.unpack_ssa(packet),bytes(raw))
  stage=Path(os.environ.get('KRU_SSA150_STAGE',R/'compiler/prebuilt/kru-ssa37.elf'))
  p=S.run([stage],input=packet,capture_output=True,timeout=3);self.assertEqual(p.returncode,1);self.assertEqual(p.stdout,b'')

 def test_tag_boundaries_and_generated_mutations(self):
  import struct,random
  packet=fnir150.pack_ssa(self.samples[1]);nf,nn,np=struct.unpack_from('<3I',packet,12);prefix=72+16*nf+8*np;nodes=prefix+32+struct.unpack_from('<I',self.samples[1],8)[0]
  stage=Path(os.environ.get('KRU_SSA150_STAGE',R/'compiler/prebuilt/kru-ssa37.elf'))
  # Zero payloads, unknown classes, and class-specific one-past-the-end.
  for v in [0x10000000,0x20000000,0x30000000,0x40000001,0xf0000001,0x100001ff,0x20000011,0x30000201]:
   b=bytearray(packet);struct.pack_into('<I',b,nodes+8,v);p=S.run([stage],input=b,capture_output=True,timeout=3);self.assertEqual(p.returncode,1,hex(v));self.assertFalse(p.stdout)
  rng=random.Random(150)
  for i in range(400):
   b=bytearray(packet);off=rng.randrange(len(b));b[off]^=1<<rng.randrange(8)
   p=S.run([stage],input=b,capture_output=True,timeout=3);self.assertEqual(p.returncode,1,(i,off));self.assertFalse(p.stdout)

 def test_rejection_harness_detects_native_crash(self):
  import sys
  with tempfile.TemporaryDirectory() as td:
   crash=Path(td)/'crash';crash.write_text('#!/bin/sh\nulimit -c 0\nkill -SEGV "$$"\n');crash.chmod(0o755)
   env=os.environ.copy();env['KRU_SSA150_STAGE']=str(crash)
   names=['test_native_rejects_corruption_before_output','test_tag_boundaries_and_generated_mutations','test_digest_valid_semantic_corruption_is_rejected']
   p=S.run([sys.executable,'-m','unittest',*[f'tests.r150.test_fnir.LocalIR.{n}' for n in names]],cwd=R,env=env,capture_output=True,timeout=20)
   self.assertEqual(p.returncode,1,'rejection tests falsely accepted a native SIGSEGV')
   self.assertIn(b'FAILED (failures=3)',p.stderr)
