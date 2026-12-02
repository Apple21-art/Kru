#!/usr/bin/env python3
"""Build only an unfrozen development Machine backend; never touch pins."""
from pathlib import Path
import hashlib,subprocess
ROOT=Path(__file__).resolve().parents[2]
out=ROOT/'build/r165-complex';out.mkdir(parents=True,exist_ok=True)
subprocess.run(['as','--64','-o',out/'machine37_r40.o',ROOT/'compiler/machine/machine37.S'],check=True)
subprocess.run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','-o',out/'machine37.elf',out/'machine37_r40.o'],check=True)
print(out/'machine37.elf',hashlib.sha256((out/'machine37.elf').read_bytes()).hexdigest())
