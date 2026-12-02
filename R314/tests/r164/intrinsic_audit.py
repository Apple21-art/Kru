#!/usr/bin/env python3
"""Structural/use/CSE and mutable-wire tests complementary to bigint fuzz."""
import argparse, hashlib, json, struct, tempfile
from pathlib import Path
from intrinsic import *

def graph_edges(blob):
    nv,ne=struct.unpack_from('<II',blob,12)
    return [struct.unpack_from('<III',blob,40+12*nv+12*i) for i in range(ne)]

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--no-build',action='store_true');args=ap.parse_args()
    if not args.no_build:build()
    source='fn f(a:u64,b:u64)->u64{let x:=mul_hi_u64(a,b);let y:=mul_hi_u64(a,b);let z:=mul_hi_u64(a,b+1u64);ret x^y^z} pub fn main()->i32{assert_equal(f(18446744073709551615u64,18446744073709551614u64),18446744073709551614u64);ret 0}'
    h,s,m=wire(source);hs,n=struct.unpack_from('<II',s,8)
    nodes=[struct.unpack_from('<24I',s,32+hs+96*i) for i in range(n)]
    graph=checked(OUT/'ssa37.elf',s,('--experimental-ssa-graph',));edges=graph_edges(graph)
    products=[r for r in nodes if r[1]==60];assert len(products)>=3
    for r in products:
        uses=[e for e in edges if e[0]==r[0]+1]
        assert sorted((e[1],e[2]) for e in uses)==sorted([(r[3],0),(r[4],1)]),(r,uses)
    modes={mode:checked(OUT/'ssa37.elf',s,(mode,)) for mode in ('--experimental-ssa-demand','--experimental-ssa-cse')}
    def countop(blob):return sum(blob[o]==60 for o in record_offsets(blob)[3])
    assert countop(modes['--experimental-ssa-cse'])<len(products)
    tx=checked(OUT/'ssa37.elf',s,('--experimental-ssa-txn-graph',))
    assert tx[:8]==b'KRUGR092' and struct.unpack_from('<I',tx,36)[0]>=2
    executions=0
    with tempfile.TemporaryDirectory(prefix='kru-intrinsic-audit164-') as td:
        d=Path(td)
        for mode,blob in modes.items():execute(checked(OUT/'machine37.elf',blob),d,mode);executions+=1
        # Pair ABI disables the scalar inliners, preserving a real main->op call.
        source='struct P{a:u64,b:u64} fn p()->P{let p:=P{a:0u64,b:0u64};ret p} fn op(a:u64,b:u64)->u64{ret mul_hi_u64(a,b)} pub fn main()->i32{assert_equal(op(18446744073709551615u64,18446744073709551615u64),18446744073709551614u64);ret 0}'
        _,_,m=wire(source);f,n,base,offs=record_offsets(m)
        for dstfield in (2,3):
            bad=bytearray(m)
            # Both op and an inlined copy, if any, are rewritten consistently.
            for fn in range(f):
                start,count=struct.unpack_from('<HH',bad,16+8*fn)
                for j in range(start,start+count):
                    o=base+8*j
                    if bad[o]!=60:continue
                    old,new=bad[o+1],bad[o+dstfield];bad[o+1]=new
                    for k in range(j+1,start+count):
                        r=base+8*k
                        if bad[r]==6 and bad[r+1]==old:bad[r+1]=new
            execute(checked(OUT/'machine37.elf',bad),d,'mutable-'+str(dstfield));executions+=1
        # Exercise call-preserved colors, RDX entry staging and spills under local161.
        padding='\n'.join(f'fn spare{i}(a:u64)->u64{{ret a}}' for i in range(76))+'\n'
        rng=random.Random(0x164A11)
        for i in range(16):
            a,b=rng.getrandbits(64),rng.getrandbits(64)
            source=padding+src_case(a,b,5)
            assert wire(source)[0][:8]==b'KRHIR161'
            for mode in ('standalone','fused'):execute(compile_source(source,mode),d,f'pressure-{i}-{mode}');executions+=1
    report={'new_opcode_SSA_nodes_with_both_reverse_uses':len(products),'demand_with_default_CSE_products':countop(modes['--experimental-ssa-demand']),'CSE_products':countop(modes['--experimental-ssa-cse']),'executions':executions,'mutable_machine_destinations':['dst == a','dst == b'],'large_carrier_pressure_cases':16,'compiler_sha256':hashlib.sha256((ROOT/'compiler/ssa/ssa37.S').read_bytes()).hexdigest()}
    (ROOT/'docs/evidence/r164/intrinsic-audit.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
if __name__=='__main__':main()
