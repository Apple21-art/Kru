#!/usr/bin/env python3
"""R141 observable deployment, integrity, byte parity and footprint gates."""
import hashlib, os, shutil, subprocess, sys, tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/development'))
from slim_release import create

def run(args,code=0,env=None):
 p=subprocess.run(list(map(str,args)),capture_output=True,env=env)
 assert p.returncode==code,(args,p.returncode,p.stderr)
 return p

def main():
 with tempfile.TemporaryDirectory(prefix='kru-r141-test-') as td:
  t=Path(td)
  fixture=ROOT/'tests/conformance/fixtures/l0_modular.kru'
  for profile in ('image-direct','image-linked'):
   a=t/profile; b=t/(profile+'-again')
   arc=t/(profile+'.tgz');arc2=t/(profile+'-again.tgz')
   m=create(profile,a,arc,150000)
   create(profile,b,arc2,150000)
   assert arc.read_bytes()==arc2.read_bytes()
   assert len(m['files'])==(2 if profile=='image-direct' else 4)
   assert not list(a.rglob('*.bundle.hex'))
   modes=('fast-build',) if profile=='image-direct' else ('fast-build','object','build')
   for mode in modes:
    dest=t/(profile+'-'+mode); ref=t/('ref-'+mode)
    run([a/'kru',mode,fixture,dest],env={'PATH':'/nonexistent'})
    run([ROOT/'kru',mode,fixture,ref])
    assert dest.read_bytes()==ref.read_bytes(),mode
    if mode!='object': run([dest])
   # Every used stage is independently checked before publication.
   stages=['kru-fused74.elf']+([] if profile=='image-direct' else ['kru-elf-object34.elf','kru-elf-link37.elf'])
   dest=t/'protected'; dest.write_bytes(b'KEEP')
   for name in stages:
    victim=a/'compiler/prebuilt'/name; data=victim.read_bytes()
    mode='fast-build' if 'fused' in name else 'build'
    for change in ('corrupt','missing'):
     if change=='corrupt': victim.write_bytes(data[:500]+bytes([data[500]^1])+data[501:])
     else: victim.unlink()
     run([a/'kru',mode,fixture,dest],78)
     assert dest.read_bytes()==b'KEEP'
     victim.write_bytes(data);victim.chmod(0o755)
   imported=t/'imports.kru';imported.write_text('use kru::io\nfn main() -> i32 { ret 0 }\n')
   for args,env in [(['check',fixture,dest],None),(['numeric','i32-sum',fixture,dest],None),(['fast-build',imported,dest],None),(['fast-build',fixture,dest],dict(os.environ,KRU_FUSED='0')),(['fast-build',fixture,dest],dict(os.environ,KRU_STAGE_FLOW='files'))]:
    p=run([a/'kru',*args],78,env)
    assert b'image-only deployment' in p.stderr,p.stderr
    assert dest.read_bytes()==b'KEEP'
   # The source driver is authenticated by packaging, not self-authentication.
   import slim_release
   source=ROOT/'compiler/prebuilt/kru-image-only141.elf'
   old=source.read_bytes()
   try:
    source.write_bytes(old+b'X')
    try: create(profile,t/'must-not-publish',None,None)
    except ValueError as e: assert 'pin mismatch' in str(e)
    else: raise AssertionError('modified driver packaged')
    assert not (t/'must-not-publish').exists()
   finally: source.write_bytes(old);source.chmod(0o755)
  # First-party R0 materialization, no host assembler used in reconstruction.
  seed=t/'seed';seed.mkdir()
  with (ROOT/'compiler/native_driver/image_only141.part0.hex').open('rb') as data:
   subprocess.run([ROOT/'compiler/bootstrap/seed/kru-seed.elf','--exec',seed,'kru'],stdin=data,check=True)
  assert (seed/'kru').read_bytes()==(ROOT/'compiler/prebuilt/kru-image-only141.elf').read_bytes()
  # A wrong high bit with the same low exit byte must be observable as a panic.
  wrong=t/'wrong.kru'
  wrong.write_text('pub fn main()->i32{let x:=65537;assert_equal(x,1);ret 0}')
  for mode in ('fast-build','build'):
   dest=t/('wrong-'+mode)
   run([a/'kru',mode,wrong,dest])
   p=run([dest],101);assert b'kru:' in p.stderr.lower()
  # Full profile cannot silently acquire reduced checks when a bundle is absent.
  full=t/'full';create('direct',full,None,None)
  (full/'compiler/ssa/ssa37.bundle.hex').unlink()
  run([full/'kru','fast-build',fixture,t/'full-bad'],78)
  assert not (t/'full-bad').exists()
 print('R141 PASS: deterministic image-only deploy, byte parity, stage tamper/missing, explicit unsupported paths, full checks retained')
if __name__=='__main__':main()
