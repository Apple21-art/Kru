#!/usr/bin/env python3
"""Offline deterministic origination. Runtime never invokes Python/as/ld."""
from pathlib import Path
import hashlib, json, subprocess
ROOT = Path(__file__).resolve().parents[2]
BUILD = ROOT / 'build/modules165-origin'
BUILD.mkdir(parents=True, exist_ok=True)
SRC = ROOT / 'compiler/modules165'
OUT = ROOT / 'compiler/prebuilt/kru-modules165.elf'
subprocess.run(['as', '--64', '-o', str(BUILD/'copy.o'), str(SRC/'tail.S')], check=True)
subprocess.run(['ld', '-s', '--build-id=none', '-z', 'noexecstack', '-T', str(SRC/'layout.ld'), '-o', str(OUT), str(BUILD/'copy.o')], check=True)
# ELF section metadata is unnecessary for loading. Keep only the loadable bytes.
data = bytearray(OUT.read_bytes())
end = int.from_bytes(data[64+32:64+40], 'little')
data = data[:end]
data[40:48] = bytes(8)
data[58:64] = bytes(6)
OUT.write_bytes(data)
OUT.chmod(0o755)
digest = hashlib.sha256(data).hexdigest()
(SRC/'pins.sh').write_text('# Pinned, reproduced by tools/development/build_modules165.py.\nmodules165_digest='+digest+'\n')
print(json.dumps({'path': str(OUT.relative_to(ROOT)), 'bytes':len(data), 'sha256':digest}))
