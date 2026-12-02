#!/usr/bin/env python3
"""Developer-only deterministic origination of the syscall-only R165 resolver."""
from pathlib import Path
import hashlib, json, subprocess
ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'compiler/resolver165'
BUILD = ROOT / 'build/resolver165-origin'
BUILD.mkdir(parents=True, exist_ok=True)
OUT = ROOT / 'compiler/prebuilt/kru-resolver165.elf'
stdlib = ROOT / 'stdlib'
files = sorted((p for p in stdlib.rglob('*.kru') if p.is_file()),
               key=lambda p: p.relative_to(stdlib).as_posix())
rows = [f'.set stdlib_count,{len(files)}', '.section .rodata', '.balign 8', 'stdlib_table:']
rows.extend(f' .quad stdlib_name_{i}, stdlib_digest_{i}' for i in range(len(files)))
for i, path in enumerate(files):
    name = json.dumps(path.relative_to(stdlib).as_posix())
    digest = ','.join(map(str, hashlib.sha256(path.read_bytes()).digest()))
    rows.extend((f'stdlib_name_{i}: .asciz {name}', f'stdlib_digest_{i}: .byte {digest}'))
(SRC/'stdlib169.inc').write_text('\n'.join(rows)+'\n')
subprocess.run(['as', '--64', '-I', str(ROOT), '-o', str(BUILD/'resolve.o'), str(SRC/'resolve.S')], check=True)
subprocess.run(['ld', '-s', '--build-id=none', '-z', 'noexecstack', '-e', '_start', '-o', str(OUT), str(BUILD/'resolve.o')], check=True)
data = bytearray(OUT.read_bytes())
# Omit section metadata. ELF loading uses program headers exclusively.
phoff = int.from_bytes(data[32:40], 'little')
phentsize = int.from_bytes(data[54:56], 'little')
phnum = int.from_bytes(data[56:58], 'little')
end = max(int.from_bytes(data[p+8:p+16], 'little') + int.from_bytes(data[p+32:p+40], 'little')
          for p in range(phoff, phoff + phentsize * phnum, phentsize))
data = data[:end]
data[40:48] = bytes(8)
data[58:64] = bytes(6)
OUT.write_bytes(data)
OUT.chmod(0o755)
digest = hashlib.sha256(data).hexdigest()
(SRC/'pins.sh').write_text('# Developer origination: tools/development/build_resolver165.py\nresolver165_digest='+digest+'\n')
print(json.dumps({'path': str(OUT.relative_to(ROOT)), 'bytes': len(data), 'sha256': digest}))
