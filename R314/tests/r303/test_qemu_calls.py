"""Run the backend itself, then the resulting call-heavy programs, on five simulated CPUs."""
from pathlib import Path
import json,os,shutil,sys,tempfile
from test_calls import ROOT,CLI,run,varied
sys.path.insert(0,str(ROOT/'tests/r299'))
from test_qemu_compat import MODELS

def main(d):
    q=os.environ.get('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')
    if not q:raise RuntimeError('qemu-x86_64 required for compatibility tests')
    results={}
    for cpu in MODELS:
        images=executions=0
        inputs=[varied(n,303+n,3) for n in (0,6,7,8,15,16)]
        inputs.append(((ROOT/'tests/r303/recursive.kru').read_bytes(),[(b'',55,b'')]))
        for data,cases in inputs:
            src=d/'in';src.write_bytes(data)
            for flags in ([],['--stack-only']):
                host=d/'host';guest=d/'guest'
                host.unlink(missing_ok=True);guest.unlink(missing_ok=True)
                p=run([CLI,'cfg-native',src,host,*flags]);assert p.returncode==0,p
                p=run([q,'-cpu',cpu,ROOT/'kru-wide180',src,guest,'--cfg-native',*flags])
                assert p.returncode==0 and host.read_bytes()==guest.read_bytes(),(cpu,p)
                images+=1
                for inp,status,want in cases:
                    p=run([q,'-cpu',cpu,guest],inp)
                    assert (p.returncode,p.stdout,p.stderr)==(status,want,b''),(cpu,p)
                    executions+=1
        results[cpu]={'byte_identical_images':images,'exact_executions':executions}
    print(json.dumps(results,indent=2))

if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru303-qemu-'))
    try:main(d)
    except BaseException:
        print('Failure artifacts retained in',d,file=sys.stderr);raise
    else:shutil.rmtree(d)
