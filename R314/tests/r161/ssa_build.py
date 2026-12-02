#!/usr/bin/env python3
"""Build private candidate SSA stages only; never freezes images or pins."""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'build/r161-ssa'
OUT.mkdir(parents=True, exist_ok=True)
source = (ROOT / 'compiler/ssa/ssa37.S').read_text()
for name, text in [('ssa37', source), ('ssa37-onepass', '.set KRU_FUSED_ONEPASS,1\n' + source)]:
    if name.endswith('onepass'):
        # Match the real fused builder's SSA-section transformation too.
        text = text.replace('.section .bss\n', '.section .bss.kru_ssa,"aw",@nobits\n.balign 4096\n', 1)
    path = OUT / (name + '.S')
    path.write_text(text)
    subprocess.run(['as', '--64', '-I', str(ROOT), '-o', str(OUT / (name + '.o')), str(path)], check=True)
    subprocess.run(['ld', '-s', '-pie', '--no-dynamic-linker', '--build-id=none', '--hash-style=gnu',
                    '-o', str(OUT / (name + '.elf')), str(OUT / (name + '.o'))], check=True)
    print(name, (OUT / (name + '.elf')).stat().st_size)
