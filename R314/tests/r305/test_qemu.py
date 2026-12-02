"""Emulated native compilation and execution at and near packed table limits."""
from pathlib import Path
import json
import os
import shutil
import sys
import tempfile
from test_capacity import ROOT, CLI, normalized, pressure, shape, run
sys.path.insert(0,str(ROOT/'tests/r299'))
from test_qemu_compat import MODELS

def main(d):
    q=os.environ.get('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')
    if not q:raise RuntimeError('QEMU x86-64 required')
    results={}
    for model in MODELS:
        builds=executions=0
        for raw,vectors in [(normalized(2048),[(b'',3,b'')]),pressure(),
                            (shape(1024,64),[(bytes([n]),n,bytes([n])) for n in (0,191,255)])]:
            src=d/'in';src.write_bytes(raw)
            for flags in ([],['--stack-only']):
                host=d/'host';guest=d/'guest'
                host.unlink(missing_ok=True);guest.unlink(missing_ok=True)
                h=run([CLI,'cfg-native',src,host,*flags])
                g=run([q,'-cpu',model,ROOT/'kru-wide180',src,guest,'--cfg-native',*flags])
                assert h.returncode==g.returncode==0 and host.read_bytes()==guest.read_bytes(),(model,h,g)
                builds+=1
                for data,status,want in vectors:
                    p=run([q,'-cpu',model,guest],data)
                    assert (p.returncode,p.stdout,p.stderr)==(status,want,b''),(model,p)
                    executions+=1
        results[model]={'identical_guest_builds':builds,'guest_executions':executions}
    print(json.dumps(results,indent=2))

if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru305-qemu-'))
    try:main(d)
    except BaseException:
        print('Failed artifacts retained at',d,file=sys.stderr);raise
    else:shutil.rmtree(d)
