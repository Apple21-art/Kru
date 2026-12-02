#!/usr/bin/env python3
"""Actual full-domain mod module expands beyond the old aggregate wire ceiling."""
import argparse, hashlib, json, struct, tempfile
from pathlib import Path
from intrinsic import ROOT, build, wire, compile_source, execute, checked, OUT, rejected, changed, record_offsets

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--no-build',action='store_true');args=ap.parse_args()
    if not args.no_build:build()
    path=ROOT/'docs/evidence/r164/compiler/mod-capacity-repro.kru';source=path.read_text()
    h,s,m=wire(source)
    assert h[:8]==b'KRHIR059' and s[:8]==b'KRSSA059', (h[:8],s[:8])
    assert m[:8]==b'KRMAC161' and struct.unpack_from('<I',m,12)[0]>511
    with tempfile.TemporaryDirectory(prefix='kru-capacity164-') as td:
        for mode in ('standalone','fused'):execute(compile_source(source,mode),Path(td),mode)
    # Ordinary integer-only HIR also promotes to the pair-capable large envelope.
    plain='\n'.join('fn f%d(x:u64)->u64{var e:=1u64;if x==0u64{e=2u64}if x!=1u64{if e<3u64{e=3u64}}ret e}'%i for i in range(13))+'\npub fn main()->u64{ret f0(9u64)-3u64}'
    ph,ps,pm=wire(plain)
    assert ph[:8]==b'KRHIR059' and pm[:8]==b'KRMAC161'
    with tempfile.TemporaryDirectory(prefix='kru-plain-capacity164-') as td:
        for mode in ('standalone','fused'):execute(compile_source(plain,mode),Path(td),'plain-'+mode)
    # Promoted output still enforces per-function record and operand bounds.
    rejected(OUT/'machine37.elf',changed(m,18,512,'H'),'large function over 511')
    f,n,base,offs=record_offsets(m);op=next(o for o in offs if m[o]==60)
    rejected(OUT/'machine37.elf',changed(m,op+4,1,'I'),'promoted reserved immediate')
    report={'source':str(path.relative_to(ROOT)),'source_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'HIR_records':struct.unpack_from('<I',h,12)[0],'Machine_records':n,'ordinary_integer_HIR_records':struct.unpack_from('<I',ph,12)[0],'ordinary_integer_Machine_records':struct.unpack_from('<I',pm,12)[0],'executions':4,'wire_negatives':2,'oracle':'((2^64-1)^2 mod (2^64-59)) = 58^2 = 3364','compiler_sha256':hashlib.sha256((ROOT/'compiler/ssa/ssa37.S').read_bytes()).hexdigest()}
    (ROOT/'docs/evidence/r164/compiler/capacity.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
if __name__=='__main__':main()
