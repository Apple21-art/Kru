"""Build under guest ISA controls and execute the resulting recurrence bodies."""
from pathlib import Path
import json
import os
import shutil
import sys
import tempfile
from test_recurrence import CLI, ROOT, fixture, run
sys.path.insert(0,str(ROOT/'tests/r299'))
from test_qemu_compat import MODELS

def main(d):
    q=os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')
    if not q:raise RuntimeError('full verification requires QEMU x86-64 user mode')
    results={}
    for model in MODELS:
        builds=runs=0
        for tag,t,p,weight,m,b,hi,kind in [
                (1,2,1,1,1,0,(1<<31)-1,'pure'),(2,6,-117,19,4,-98,(1<<63)-1,'pure'),
                (3,2,(1<<63)+7,-5,0,89,(1<<64)-1,'pure'),(4,7,-3,0,7,9,(1<<32)-1,'pure'),
                (3,7,5,3,13,7,(1<<64)-1,'pure'),(4,3,8,4,7,-1,(1<<32)-1,'pure'),
                (2,9,2,135,-9,3,(1<<63)-1,'pure'),(1,9,135,9,3,5,(1<<31)-1,'pure'),
                (1,3,5,-9,1,2,8,'step_read'),(1,2,1,1,1,0,9,'base_trap')]:
            raw,expected,_,_=fixture(tag,p,weight,m,b,t,t+3,hi,kind=kind)
            src=d/'input.ir';src.write_bytes(raw)
            for flags in ([],['--stack-only']):
                host,guest=d/'host',d/'guest'
                host.unlink(missing_ok=True);guest.unlink(missing_ok=True)
                h=run([CLI,'cfg-native',src,host,*flags])
                g=run([q,'-cpu',model,ROOT/'kru-wide180',src,guest,'--cfg-native',*flags])
                assert g.returncode==h.returncode==0 and guest.read_bytes()==host.read_bytes(),(model,h,g)
                builds+=1
                for data in (b'\0\x9fZ',b'\1\xfeK',b''):
                    if flags and kind=='pure' and data[:1]!=b'\0':continue
                    code,stdout=expected(data)
                    r=run([q,'-cpu',model,guest],data)
                    assert (r.returncode,r.stdout,r.stderr)==(code,stdout,b''),(model,data,r)
                    runs+=1
        results[model]={'identical_emulated_builds':builds,'emulated_executions':runs}
    print(json.dumps(results,indent=2))

if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru307-qemu-'))
    try:main(d)
    except BaseException:
        print('Failed inputs retained at',d,file=sys.stderr)
        raise
    else:shutil.rmtree(d)
