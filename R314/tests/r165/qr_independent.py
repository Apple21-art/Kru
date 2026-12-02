#!/usr/bin/env python3
"""Run the original independent R164 review against an explicit R165 object.

Only its input object/pin and output/root paths are adapted. Its validation,
arithmetic, protected-page and 180-digit numerical probes are unchanged.
"""
import argparse, hashlib, pathlib
ROOT=pathlib.Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--object',type=pathlib.Path,required=True);p.add_argument('--sha256',required=True);p.add_argument('--evidence',type=pathlib.Path,required=True);args=p.parse_args()
raw=args.object.read_bytes();assert hashlib.sha256(raw).hexdigest()==args.sha256
args.evidence.mkdir(parents=True,exist_ok=True)
source=ROOT/'docs/evidence/r164/review-qr/independent_qr_review.py'
code=source.read_text()
replacements={
 'HERE = Path(__file__).resolve().parent':f'HERE = Path({str(args.evidence.resolve())!r})',
 'ROOT = HERE.parents[3]':f'ROOT = Path({str(ROOT)!r})',
 "PIN = '79eaafaaaec2ad4813b3be4b89b08b6d87eed6498de6acb9e0ba1f62b457f4f6'":f'PIN = {args.sha256!r}',
 "raw=bytes.fromhex((ROOT/'runtime/science164/libkru_science164.o.hex').read_text())":f'raw=Path({str(args.object.resolve())!r}).read_bytes()'}
for old,new in replacements.items():
 assert code.count(old)==1,('original review changed',old)
 code=code.replace(old,new)
exec(compile(code,str(source),'exec'),{'__file__':str(source),'__name__':'__main__'})
