#!/usr/bin/env python3
"""Explicit development-only GNU assembly -> pinned images. No C regeneration."""
from pathlib import Path
import hashlib,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory() as td:
 for folder,stem in [('math52','libkru_mp52'),('bigint53','libkru_bigint53')]:
  obj=Path(td)/(folder+'.o');source=ROOT/'runtime'/folder/('kru_mp52.S' if folder=='math52' else 'kru_bigint53.S')
  subprocess.run(['as','--64','-I',ROOT,'-o',obj,source],check=True)
  subprocess.run(['python3',ROOT/'runtime'/folder/'development_images.py',obj],check=True)
  assert not subprocess.check_output(['nm','-u',obj])
 p=ROOT/'runtime/objects.tsv';lines=[]
 for line in p.read_text().splitlines():
  parts=line.split()
  if parts and parts[0] in ('math52','bigint53'):
   parts[3]=hashlib.sha256((ROOT/parts[1]).read_bytes()).hexdigest();parts[4]=hashlib.sha256((ROOT/parts[2]).read_bytes()).hexdigest();parts[5]=hashlib.sha256(bytes.fromhex((ROOT/parts[1]).read_text())).hexdigest();line=' '.join(parts)
  lines.append(line)
 p.write_text('\n'.join(lines)+'\n')
