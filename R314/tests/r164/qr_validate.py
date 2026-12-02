#!/usr/bin/env python3
"""Fresh QR evidence using the pinned object or an independently emitted object."""
import argparse,hashlib,json,pathlib,subprocess,sys,tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--object',type=pathlib.Path);p.add_argument('--evidence',type=pathlib.Path);args=p.parse_args()
raw=args.object.read_bytes() if args.object else bytes.fromhex((ROOT/'runtime/science164/libkru_science164.o.hex').read_text())
with tempfile.TemporaryDirectory() as t:
 d=pathlib.Path(t);obj=d/'qr.o';abi=d/'abi.o';shared=d/'qr.so';obj.write_bytes(raw)
 subprocess.run(['as','--64','-o',str(abi),str(ROOT/'tests/r164/qr_abi.S')],check=True)
 subprocess.run(['ld','-shared','-z','noexecstack','-o',str(shared),str(obj),str(abi)],check=True)
 evidence={}
 for name in ['contract','reference','audit','benchmark']:
  command=[sys.executable,str(ROOT/('tests/r164/qr_'+name+'.py'))]
  if name in ['contract','reference']:command.append(str(shared))
  evidence[name]=json.loads(subprocess.check_output(command,text=True))
 identities={str(path.relative_to(ROOT)):hashlib.sha256(path.read_bytes()).hexdigest() for path in [ROOT/'runtime/science164/kru_science164.S',ROOT/'include/kru_science164.h',*[ROOT/('tests/r164/qr_'+n) for n in ['abi.S','contract.py','reference.py','audit.py','benchmark.py','benchmark.c','validate.py']],ROOT/'tools/development/build_science164.py']}
 evidence['identity']={'validated_object_sha256':hashlib.sha256(raw).hexdigest(),'validated_object_bytes':len(raw),'sources':identities}
 if args.evidence:
  args.evidence.mkdir(parents=True,exist_ok=True)
  for name,result in evidence.items():(args.evidence/('qr-'+name+'.json')).write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(evidence,indent=2))
