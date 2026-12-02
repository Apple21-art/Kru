#!/usr/bin/env python3
"""Independent format oracle for the optional first-party native SSA use graph.
No part of this code is executed during production Kru compilation.
"""
import argparse
import collections
import hashlib
import importlib.util
import json
from pathlib import Path
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser()
parser.add_argument('--stage',default=str(ROOT/'compiler/prebuilt/kru-ssa37.elf'))
parser.add_argument('--report',default=str(ROOT/'docs/verification/r90/graph-oracle.json'))
args=parser.parse_args()

r84spec=importlib.util.spec_from_file_location('r84',ROOT/'tests/r84/arena_oracle.py')
r84=importlib.util.module_from_spec(r84spec);r84spec.loader.exec_module(r84)
r88spec=importlib.util.spec_from_file_location('r88',ROOT/'tests/r88/effects_oracle.py')
r88=importlib.util.module_from_spec(r88spec);r88spec.loader.exec_module(r88)
r85spec=importlib.util.spec_from_file_location('r85',ROOT/'tests/r85/prune_oracle.py')
r85=importlib.util.module_from_spec(r85spec);r85spec.loader.exec_module(r85)

def exe(data,*opts,expect=0):
    p=subprocess.run([args.stage,*opts],input=data,capture_output=True,timeout=15)
    assert (p.returncode==0)==(expect==0),(opts,p.returncode,p.stderr[:200])
    if expect != 0: assert not p.stdout, 'published output on rejection'
    return p.stdout

def u32(b,n): return struct.unpack_from('<I',b,n)[0]

def uses_from_ssa(blob):
    assert blob[:8]==b'KRSSA059'
    hirsize, nn, nphi = u32(blob,8),u32(blob,12),u32(blob,16)
    off=32+hirsize
    expected=[]
    for i in range(nn):
        base=off+96*i
        op=u32(blob,base+4)
        if op in (0,1,24,7):continue
        if op==5:
            for slot in range(u32(blob,base+24)):
                expected.append((i+1,u32(blob,base+32+4*slot),slot))
        else:
            expected.append((i+1,u32(blob,base+12),0))
            if op not in (6,8,11):
                expected.append((i+1,u32(blob,base+16),1))
    pos=off+nn*96
    for _ in range(nphi):
        value=u32(blob,pos);nedge=u32(blob,pos+12)
        assert 2048<=value<4096
        pos+=16
        for _ in range(nedge):
            pred,operand=struct.unpack_from('<II',blob,pos)
            pos+=8
            expected.append((value,operand,65536+pred))
    assert blob[pos:pos+8]==b'KRTYP059'
    return expected

def fingerprint(data):
    v=0xcbf29ce484222325
    for c in data:v=(v^c)*0x100000001b3&((1<<64)-1)
    return v

def check_graph(blob,graph):
    assert len(graph)>=40
    magic, version,nval,nedges,nphis,hsh,extent,reserved=struct.unpack_from('<8sIIIIQII',graph)
    assert magic==b'KRUGR090' and version==1 and reserved==0
    assert extent==len(graph)==40+(nval+nedges)*12
    assert hsh==fingerprint(blob), 'snapshot identity mismatch'
    assert nphis==u32(blob,20)-2048, (nphis,u32(blob,20)) # header includes allocated phi high-watermark
    values=[struct.unpack_from('<III',graph,40+i*12) for i in range(nval)]
    edges=[struct.unpack_from('<III',graph,40+(nval+i)*12) for i in range(nedges)]
    assert len({v for v,g,c in values})==nval
    assert all(g==1 and 0<v<4096 for v,g,c in values)
    ids={v for v,g,c in values}
    assert all(e[1] in ids for e in edges)
    assert collections.Counter(edges)==collections.Counter(uses_from_ssa(blob)), 'independently parsed def-use mismatch'
    ctr=collections.Counter(e[1] for e in edges)
    assert all(count==ctr[v] for v,g,count in values), 'bad reverse-use count'
    return nval,nedges, sum(1 for v,g,count in values if count==0)


def main():
    summary={'cases':[],'aggregate_values':0,'aggregate_use_edges':0,'zero_use_definitions':0,'rejections':0}
    with tempfile.TemporaryDirectory(prefix='kru-r90-') as d:
        d=Path(d)
        for typ in r84.TYPES:
            for shape in ('chain','branch','loop','bitwise','compare','live','overwrite','call'):
                src,_=r88.source(typ,shape)
                (d/'test.kru').write_text(src)
                r84.cmd(ROOT/'kru','typed-hir',d/'test.kru',d/'test.hir')
                ssa=exe((d/'test.hir').read_bytes())
                graph=exe(ssa,'--experimental-ssa-graph')
                nval,nedge,unused=check_graph(ssa,graph)
                assert exe(ssa,'--experimental-ssa-graph')==graph,'nondeterministic graph'
                # No hidden transformation on default or experimental graph path.
                assert exe(ssa)[:8]==b'KRMACH60'
                assert exe((d/'test.hir').read_bytes(),'--experimental-ssa-graph')==ssa
                summary['cases'].append({'type':typ,'shape':shape,'values':nval,'use_edges':nedge,'bytes':len(graph),'unused_values':unused})
                summary['aggregate_values']+=nval
                summary['aggregate_use_edges']+=nedge
                summary['zero_use_definitions']+=unused
                print('PASS',typ,shape,'values',nval,'edges',nedge,'bytes',len(graph),flush=True)
        # The existing 511-record wire boundary must remain valid, without
        # graph capacity corruption or accidental over-allocation.
        (d/'capacity.kru').write_text(r84.function_source('u32','literal')[0])
        r84.cmd(ROOT/'kru','typed-hir',d/'capacity.kru',d/'capacity.hir')
        hir=(d/'capacity.hir').read_bytes()
        nf,nn=struct.unpack_from('<II',hir,8)
        start,count,_=struct.unpack_from('<HHI',hir,24)
        pos=start+count-1
        full=r85.insert_dead_records(hir,pos,511-nn,type_tag=4)
        fullssa=exe(full)
        assert u32(fullssa,12)==511
        capacity=exe(fullssa,'--experimental-ssa-graph')
        nval,nedge,unused=check_graph(fullssa,capacity)
        assert exe(fullssa,'--experimental-ssa-graph')==capacity
        summary['capacity_511']={'values':nval,'edges':nedge,'bytes':len(capacity)}
        print('PASS 511-record capacity graph',nval,'values',nedge,'edges',flush=True)
        # Corrupt input must never produce a partial graph.
        ssa=bytearray(ssa)
        for off in (0,8,12,24,len(ssa)-1):
            data=bytearray(ssa);data[off]^=0xff
            exe(bytes(data),'--experimental-ssa-graph',expect=1)
            summary['rejections']+=1
        for data in (b'',b'KRSSA059',b'garbage'):
            exe(data,'--experimental-ssa-graph',expect=1);summary['rejections']+=1
    out=Path(args.report);out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(summary,indent=2)+'\n')
    print('R90 PASS:',len(summary['cases']),'programs,',summary['aggregate_use_edges'],'SSA edges,',summary['rejections'],'rejections',flush=True)

if __name__=='__main__': main()
