#!/usr/bin/env python3
"""R177: validate physical transfers on real frontend optimizer output."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r173'))
sys.path.insert(0,str(ROOT/'tools/development'))
from test_for173 import CASES
from verify_physical177 import verify

KRU=ROOT/'kru'
ENV={**os.environ,'PATH':'/nonexistent'}
RESULT={'source_cases':0,'physical_checks':0,'native_checks':0,
        'build_paths':('build','fast-build'),'max_physical_steps':0,
        'unsupported':[],'runtime_traps':0,'trap_physical_checks':0}

with tempfile.TemporaryDirectory(prefix='kru-r177-source-') as tmp:
    tmp=Path(tmp)
    src=tmp/'case.kru'; output=tmp/'result'
    for name,code,expected in CASES:
        src.write_text(code+'\n')
        built=[]
        for command in ('build','fast-build'):
            p=subprocess.run([str(KRU),command,str(src),str(output)],
                             capture_output=True,env=ENV,timeout=20)
            assert p.returncode==0,(name,command,p.stderr.decode(errors='replace'))
            output.chmod(0o700)
            native=subprocess.run([str(output)],capture_output=True,env=ENV,timeout=5)
            assert native.returncode==expected, (name,command,'native',native.returncode,expected)
            RESULT['native_checks']+=1
            evidence=verify(output,fuel=250_000)
            assert evidence['exit_code']==expected,(name,command,'physical',evidence,expected)
            RESULT['physical_checks']+=1
            RESULT['max_physical_steps']=max(RESULT['max_physical_steps'],evidence['steps'])
            built.append(output.read_bytes())
        assert built[0]==built[1],(name,'build outputs diverge')
        RESULT['source_cases']+=1
    # The compiler's intentional integer traps must remain observable, even
    # when the current function has not returned to the process entry stub.
    trap_sources=(
        'fn main()->i32 {let a:=9; let b:=0; ret a/b;}',
        'fn main()->i32 {let a:=-2147483648; let b:=-1; ret a/b;}',
        'fn main()->i32 {let a:=1; let b:=32; ret a<<b;}',
    )
    for source in trap_sources:
        src.write_text(source+'\n')
        built=[]
        for command in ('build','fast-build'):
            p=subprocess.run([str(KRU),command,str(src),str(output)],
                             capture_output=True,env=ENV,timeout=20)
            assert p.returncode==0,(command,source,p.stderr)
            output.chmod(0o700)
            native=subprocess.run([str(output)],capture_output=True,env=ENV,timeout=5)
            assert (native.returncode,native.stderr)==(101,b'kru: invalid integer operation\n')
            observation=verify(output)
            assert (observation['exit_code'],observation['stderr'])==(101,'kru: invalid integer operation\n')
            RESULT['trap_physical_checks']+=1
            built.append(output.read_bytes())
        assert built[0]==built[1],('trap output differs between compiler paths',source)
        RESULT['runtime_traps']+=1

path=ROOT/'docs/evidence/r177/source-physical.json'
path.write_text(json.dumps(RESULT,indent=2,sort_keys=True)+'\n')
print(json.dumps(RESULT,indent=2,sort_keys=True))
