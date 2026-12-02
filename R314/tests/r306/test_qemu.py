"""Build with the emulated backend and run the exact resulting image under the same CPU model."""
from pathlib import Path
import json
import os
import shutil
import sys
import tempfile

from test_returns import ROOT, CLI, fixture, run
sys.path.insert(0,str(ROOT/'tests/r299'))
from test_qemu_compat import MODELS

def main(d):
    q=os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')
    if not q:raise RuntimeError('QEMU is required by the full gate')
    summary={}
    cases=[fixture(1,0,3,17,0,257),fixture(3,15,3,-76543,0,35),
           fixture(2,6,-128,-1),fixture(4,4,0,-1,0,11),
           fixture(1,5,3,17,0,3,kind='entry_trap'),fixture(3,13,5,1,0,7,kind='body_read')]
    for model in MODELS:
        matches=runs=0
        for raw,vectors,_,_ in cases:
            src=d/'input.ir'
            src.write_bytes(raw)
            for flags in ([],['--stack-only']):
                host,guest=d/'host',d/'guest'
                host.unlink(missing_ok=True)
                guest.unlink(missing_ok=True)
                h=run([CLI,'cfg-native',src,host,*flags])
                g=run([q,'-cpu',model,ROOT/'kru-wide180',src,guest,'--cfg-native',*flags])
                assert h.returncode==g.returncode==0 and host.read_bytes()==guest.read_bytes(),(model,h,g)
                matches+=1
                for data,status,out in vectors:
                    r=run([q,'-cpu',model,guest],data)
                    assert (r.returncode,r.stdout,r.stderr)==(status,out,b''),(model,r,out)
                    runs+=1
        summary[model]={'byte_identical_guest_builds':matches,'emulated_executions':runs}
    print(json.dumps(summary,indent=2))

if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru306-cpu-'))
    try:main(d)
    except BaseException:
        print('Failed inputs retained at',d,file=sys.stderr)
        raise
    else:shutil.rmtree(d)
