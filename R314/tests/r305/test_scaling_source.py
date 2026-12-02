"""Compile identical generated source and typed transport at the old boundary."""
from pathlib import Path
import json
import shutil
import struct
import sys
import tempfile

from test_capacity import ROOT, CLI, BASE, compile_file, chunks, run
sys.path.insert(0,str(ROOT/'benchmarks/r305'))
from scaling import sources, oracle, SEEDS


def main(d):
    template=json.loads((ROOT/'R304-Inline-Benchmarks.json').read_text())['cases']['affine_helper']
    frozen305=next((ROOT/'.kru-releases').glob('r305-*'))/'kru'
    runs=0
    results=[]
    for stages in (32,125,126,128,256):
        case=d/str(stages);case.mkdir()
        src=case/'program.kru';src.write_text(sources(stages,template)[0])
        ir=case/'program.ir'
        raw=compile_file(CLI,'emit-ir32',src,ir)
        functions,records=struct.unpack_from('<II',raw,8)
        assert functions==2+2*stages
        main_regs=struct.unpack_from('<I',raw,16+16*functions+20*records+33)[0]
        assert main_regs==6+2*stages
        out=case/'release.elf'
        blob=compile_file(CLI,'cfg-native',src,out)
        assert compile_file(CLI,'cfg-native',ir,case/'transport.elf')==blob
        release305=case/'r305.elf'
        reference=compile_file(frozen305,'cfg-native',src,release305)
        assert len(reference)-len(blob)==55*stages
        old=case/'frozen.elf'
        q=run([BASE,'cfg-native',src,old])
        if stages<=125:
            assert q.returncode==0 and old.read_bytes()==reference
        else:
            assert q.returncode>0 and q.stderr and not old.exists()
        stack=case/'stack.elf'
        compile_file(CLI,'cfg-native',src,stack,['--stack-only'])
        assert compile_file(frozen305,'cfg-native',src,case/'r305-stack.elf',['--stack-only'])==stack.read_bytes()
        for exe in ((out,stack,release305,old) if stages<=125 else (out,stack,release305)):
            for n in SEEDS:
                q=run([exe],b'' if n<0 else bytes([n]))
                assert (q.returncode,q.stdout,q.stderr)==(19,oracle(stages,n),b'')
                runs+=1
        audit=compile_file(CLI,'emit-cfg-loops',src,case/'loops')
        tables=chunks(audit,4)
        assert len(tables)==functions
        assert sum(struct.unpack_from('<I',payload,20)[0] for _,_,payload in tables)==stages
        results.append({'stages':stages,'functions':functions,'entry_virtual_registers':main_regs,'image_bytes':len(blob)})
    print(json.dumps({'scale_fixtures':results,'exact_executions':runs},indent=2))


if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru305-source-'))
    try:main(d)
    except BaseException:
        print('Failed inputs retained at',d,file=sys.stderr);raise
    else:shutil.rmtree(d)
