"""Independent words, sparse register identities, matrix boundaries and image parity."""
from collections import Counter
from pathlib import Path
import json
import os
import random
import shutil
import struct
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
sys.path[:0]=[str(ROOT/'tests/r303'), str(ROOT/'tests/r304'), str(ROOT/'tools/verification')]
from test_calls import CLI, MODES, Packet, chunks, module, parse_graph, run
from test_boundaries import arity_case
from test_inlining import binary_case
from loop_packets import program
from verify_loop_summaries298 import verify

BASE=next((ROOT/'.kru-releases').glob('r304-*'))/'kru'
COUNT=Counter()


def compile_file(tool,mode,src,out,flags=()):
    q=run([tool,mode,src,out,*flags])
    assert (q.returncode,q.stdout,q.stderr)==(0,b'',b''),(mode,src,flags,q)
    return out.read_bytes()


def reject(src):
    for mode in MODES:
        out=src.with_suffix('.rejected')
        q=run([CLI,mode,src,out])
        assert q.returncode>0 and q.stderr and not q.stdout and not os.path.lexists(out),(src,mode,q)
        COUNT['diagnosed_rejections']+=1


def validate(d,name,raw,vectors,*,bad=False,old_equal=False,proof=False):
    folder=d/name
    folder.mkdir()
    src=folder/'in'
    src.write_bytes(raw)
    if bad:
        reject(src)
        return
    blobs={}
    for mode in MODES:
        data=compile_file(CLI,mode,src,folder/mode)
        blobs[mode]=data
        if old_equal:
            assert data==compile_file(BASE,mode,src,folder/(mode+'.old')),(name,mode)
            COUNT['r304_byte_parity']+=1
    graph=blobs['emit-cfg-ssa']
    packets=chunks(graph,2) if graph.startswith(b'KSMD303!') else [(0,1,graph)]
    for _,_,g in packets:
        parse_graph(g)
        COUNT['graphs']+=1
    if proof:
        assert len(verify(graph,blobs['emit-cfg-alloc'],blobs['emit-cfg-loops']))>0
        COUNT['independent_loop_proofs']+=1
    for flags in ((),('--stack-only',)):
        if flags:
            exe=folder/'stack'
            compile_file(CLI,'cfg-native',src,exe,flags)
            if old_equal:
                assert exe.read_bytes()==compile_file(BASE,'cfg-native',src,folder/'old-stack',flags)
                COUNT['r304_byte_parity']+=1
        else:exe=folder/'cfg-native'
        for data,status,wanted in vectors:
            got=run([exe],data)
            assert (got.returncode,got.stdout,got.stderr)==(status,wanted,b''),(name,flags,data,got,wanted)
            COUNT['executions']+=1
            COUNT['oracle_bytes']+=len(wanted)
    COUNT['valid_fixtures']+=1


def sparse(raw,width,seed):
    """Permute all source vreg identities, including a guaranteed last slot."""
    n=struct.unpack_from('<I',raw,12)[0]
    footer=32+20*n
    count=struct.unpack_from('<I',raw,footer+33)[0]
    rng=random.Random(seed)
    ids=rng.sample(range(width-1),count-1)+[width-1]
    rng.shuffle(ids)
    tags=bytearray([1]*width)
    for old,new in enumerate(ids):tags[new]=raw[footer+37+old]
    data=bytearray(raw[:footer+33])+struct.pack('<I',width)+tags+b'\0'
    for pc in range(n):
        offset=32+20*pc
        op,d,a,b,k=struct.unpack_from('<5I',data,offset)
        if op==8:a=ids[a]
        elif op!=7:
            d=ids[d]
            if op not in (1,25,6,43):
                a=ids[a]
                if op not in (11,38):b=ids[b]
        struct.pack_into('<5I',data,offset,op,d,a,b,k)
    return bytes(data)


def shape(width,blocks,marker=None):
    p=Packet()
    p.tags=[1]*width
    last=width-1
    if marker is None:p.emit(43,last)
    else:p.emit(1,last,imm=marker)
    for i in range(1,blocks):
        p.jump(str(i))
        p.label(str(i))
    p.emit(38,0,last)
    p.emit(6,last)
    return p.finish()


def pressure():
    p=Packet()
    p.tags=[1]*1024
    ids=random.Random(305).sample(range(20,1023),347)+[1023]
    for idx in ids:p.emit(43,idx)
    p.emit(43,0)
    p.jump('other',0)
    p.emit(20,ids[0],ids[0],ids[-1])
    p.jump('merge')
    p.label('other')
    p.emit(20,ids[-1],ids[-1],ids[0])
    p.label('merge')
    for idx in reversed(ids):p.emit(38,1,idx)
    p.emit(6,p.const(19,1,0))
    vectors=[]
    for pick in (0,1,129):
        values=bytearray((j*33+193)&255 for j in range(len(ids)))
        inp=bytes(values)+bytes([pick])
        if pick:values[0]^=values[-1]
        else:values[-1]^=values[0]
        vectors.append((inp,19,bytes(reversed(values))))
    return p.finish(),vectors


def normalized(total):
    m,f=Packet(),Packet()
    for i in range(16):
        m.const(i+3)
        f.var()
    f.emit(6,0)
    # The 16-argument calls each consume 17 normalized instructions.
    n=(total-18)//17
    for _ in range(n):m.emit(5,0,1,0,16)
    while 1+len(m.records)+16*n+1<total:m.emit(11,0,0)
    m.emit(6,0)
    assert 1+len(m.records)+16*n==total
    return module([(m,0,1),(f,16,1)])


def main(d):
    for width,blocks,ok in [(255,256,True),(256,256,True),(257,255,True),(257,256,False),
                            (511,128,True),(512,128,True),(513,128,False),(513,127,True),
                            (1023,64,True),(1024,64,True),(1024,65,False),(1025,1,False)]:
        validate(d,f'cells-{width}-{blocks}',shape(width,blocks),
                 [(bytes([v]),v,bytes([v])) for v in (0,37,255)],bad=not ok,old_equal=ok and width<=256)
    for tag,width in enumerate((257,511,769,1024),1):
        bits=64 if tag in (2,3) else 32
        raw,oracle=program(tag,[1<<(bits-1),(1<<bits)-1],-5,93,'affine',[5,-3],pressure=3,step=3)
        vectors=[(x,*oracle(x)) for x in (b'',b'\0abc',b'\1\xff\x80\xfe',b'\xfe')]
        validate(d,'sparse'+str(tag),sparse(raw,width,tag),vectors,proof=True)
        validate(d,'parity'+str(tag),raw,vectors,old_equal=True,proof=True)
    # Isolate malformed high IDs, distinct operand tags and an undefined
    # incoming value. All three graphs are inside the packed capacity.
    for name in ('index','type','undefined'):
        p=Packet()
        p.tags=[1]*1024
        p.emit(1,1023,imm=37)
        if name=='index':p.emit(11,0,1024)
        elif name=='type':
            p.tags[1022]=3
            p.emit(1,1022,imm=1)
            p.emit(2,0,1023,1022)
        else:
            p.emit(43,0)
            p.jump('join',0)
            p.emit(11,1022,1023)
            p.label('join')
            p.emit(11,0,1022)
        p.emit(6,0)
        validate(d,'invalid-'+name,p.finish(),[],bad=True)
    raw,vectors=pressure()
    validate(d,'wide_live_join',raw,vectors)
    for n in (1024,1025,2047,2048,2049):
        validate(d,'normalized'+str(n),normalized(n),[(b'',3,b'')],bad=n>2048,old_equal=n==1024)
    for n in (0,1,6,7,15,16):
        raw,vectors=arity_case(n,3)
        validate(d,'old-arity'+str(n),raw,vectors,old_equal=True)
    for tag,op in ((1,23),(2,30),(3,34),(4,41)):
        raw,vectors=binary_case(tag,op,(1<<(64 if tag in (2,3) else 32))-1,5,11)
        validate(d,'old-shift'+str(tag),raw,vectors,old_equal=True)
    print(json.dumps(COUNT,indent=2))


if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru305-cap-'))
    try:main(d)
    except BaseException:
        print('Failed inputs retained at',d,file=sys.stderr)
        raise
    else:shutil.rmtree(d)
