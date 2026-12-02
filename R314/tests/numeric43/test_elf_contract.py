#!/usr/bin/env python3
"""Negative tests: ELF content comparator must reject changed code/relocs."""
from __future__ import annotations
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
FROZEN = Path(sys.argv[1]).resolve()
LOCAL = Path(sys.argv[2]).resolve()
COMPARATOR = ROOT / 'compare_elf_relocatable.py'

def compare(other: Path) -> int:
    r = subprocess.run([sys.executable, str(COMPARATOR), str(FROZEN), str(other)],
                       capture_output=True, text=True)
    return r.returncode

original = bytearray(LOCAL.read_bytes())
assert compare(LOCAL) == 0, 'unmodified development ELF must be accepted'
# Verify failures on corruption to allocatable machine code and relocation addends.
shoff = struct.unpack_from('<Q', original, 0x28)[0]
shent, shnum, shstr = struct.unpack_from('<HHH', original, 0x3a)
assert shent == 64
s = [struct.unpack_from('<IIQQQQIIQQ', original, shoff + i * shent) for i in range(shnum)]
str_sec = s[shstr]
strings = original[str_sec[4]:str_sec[4] + str_sec[5]]
def section(name: bytes):
    for sh in s:
        start = sh[0]; end = strings.find(b'\0', start)
        if end != -1 and strings[start:end] == name:
            return sh
    raise ValueError(f'missing {name}')

with tempfile.TemporaryDirectory() as td:
    for name, shift in (('.text', 11), ('.rela.text', 16), ('.data', 0)):
        sec = section(name.encode())
        assert sec[5] > shift
        changed = bytearray(original)
        changed[sec[4] + shift] ^= 1
        temp = Path(td) / f'corrupt-{name[1:]}.o'
        temp.write_bytes(changed)
        assert compare(temp) != 0, f'comparator failed to reject changed {name}'
print('R43_ELF_NEGATIVE_PASS (code, relocations, data mutations rejected)')
