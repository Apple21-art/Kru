#!/usr/bin/env python3
"""Independent image/ledger/registry identity checks; developer-only binutils."""
from pathlib import Path
import hashlib,json,subprocess as S,tempfile
R=Path(__file__).resolve().parents[2];D=R/'runtime/science160'
sha=lambda b:hashlib.sha256(b).hexdigest()
m=json.loads((D/'manifest.json').read_text())
assert sha((D/'kru_science160.c').read_bytes())==m['source_sha256']
assert sha((R/'include/kru_science160.h').read_bytes())==m['header_sha256']
assert sha((D/'kru_science160.S').read_bytes())==m['assembly_sha256']
raw=bytes.fromhex((D/'libkru_science160.o.hex').read_text());bundle=bytes.fromhex((D/'libkru_science160.bundle.hex').read_text())
assert raw==bundle[64:] and sha(raw)==m['object_sha256'] and len(raw)==m['object_bytes']
assert m['registry_row'] in (R/'runtime/objects.tsv').read_text().splitlines()
with tempfile.TemporaryDirectory() as td:
 p=Path(td)/'science160.o'
 S.run(['as','--64','-o',p,D/'kru_science160.S'],check=True)
 S.run(['strip','--strip-unneeded',p],check=True)
 assert p.read_bytes()==raw
 assert not S.check_output(['nm','-u',p])
 exports=S.check_output(['nm','-g','--defined-only',p],text=True).splitlines()
 assert exports==m['exports']
 # Independently regenerate GCC originator without mutating the frozen tree.
 s=Path(td)/'originator.S';o=Path(td)/'originator.o'
 S.run(['gcc',*m['flags'],'-S',D/'kru_science160.c','-o',s],check=True,cwd=R)
 S.run(['as','--64','-o',o,s],check=True);S.run(['strip','--strip-unneeded',o],check=True)
 assert o.read_bytes()==raw,'developer originator differs from frozen image; use pinned compiler version'
print(json.dumps(dict(status='PASS',object_bytes=len(raw),text_bytes=m['sections']['.text'],exports=len(exports),sha256=sha(raw),ledger_byte_identical=True,originator_byte_identical=True,no_imports=True)))
