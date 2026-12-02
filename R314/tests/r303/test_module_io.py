"""Check compact module layout, helper thresholds, error results and exact effects."""
from pathlib import Path
import json,os,shutil,struct,sys,tempfile
from test_calls import Packet,build,module,run

def fixture(reads,writes):
    main=Packet();out=main.var();main.emit(5,out,1,0,0);main.emit(6,out)
    f=Packet();value=f.const(65)
    for _ in range(reads):
        f.emit(43,value)
    status=f.const(19)
    for _ in range(writes):
        f.emit(38,status,value)
    f.emit(6,status)
    return module([(main,0,1),(f,0,1)])

def exercise(d):
    cases=images=runs=0
    for reads in (0,1,2,3,4,9):
        for writes in (0,1,2,3,4,9):
            cases+=1
            for flags in ([],['--stack-only']):
                exe=build(d,f'io{reads}-{writes}',fixture(reads,writes),flags)
                b=exe.read_bytes()
                entry=struct.unpack_from('<Q',b,24)[0]-0x400000
                assert entry==176 and b[entry]==0xe8 and struct.unpack_from('<Q',b,96)[0]==len(b)
                first=entry+5+struct.unpack_from('<i',b,entry+1)[0]
                helpers=b[entry+14:first]
                assert helpers.count(b'\xc3')==(reads>=3)+(writes>=3)
                assert helpers.count(b'\x0f\x05')==(reads>=3)+2*(writes>=3)
                images+=1
                data=bytes(range(17,17+reads))
                last=data[-1] if data else 65
                for inp,status,stdout in [(data,1 if writes else 19,bytes([last])*writes),
                     (b'',101 if reads and writes else 1 if writes else 19,b'' if reads else b'A'*writes)]:
                    q=run([exe],inp);assert (q.returncode,q.stdout,q.stderr)==(status,stdout,b''),(reads,writes,q)
                    runs+=1
                if writes:
                    q=run([exe],data,preexec_fn=lambda:os.close(1));assert (q.returncode,q.stdout,q.stderr)==(247,b'',b'')
                    runs+=1
    print(json.dumps({'threshold_combinations':cases,'ELF_layout_and_helper_counts':images,'effect_or_errno_executions':runs},indent=2))

if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru303-module-io-'))
    try:exercise(d)
    except BaseException:
        print('Retained failing inputs in',d,file=sys.stderr);raise
    else:shutil.rmtree(d)
