#!/usr/bin/env python3
"""Offline ledger reproduction check. Host binutils are development tools only."""
from pathlib import Path
import hashlib
import re
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
STAGES=(('frontend','source37',['-s']),('ssa','ssa37',['-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','--rosegment']),
        ('machine','machine37',['-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu']),
        ('object','elf-object34',['-shared','-e','_start','--build-id=none','--hash-style=gnu']),
        ('link','elf-link37',[]))
subprocess.run([str(ROOT/'kru'),'native-bootstrap'],check=True)
with tempfile.TemporaryDirectory(prefix='kru-ledger-') as directory:
    directory=Path(directory)
    for folder,name,flags in STAGES:
        expected=ROOT/'build/bootstrap'/('kru-'+name+'.elf')
        symbols=subprocess.check_output(['readelf','-sW',str(expected)],text=True)
        match=re.search(r'\bFILE\s+LOCAL\s+DEFAULT\s+ABS\s+(\S+)',symbols)
        if not match and name not in ('machine37','ssa37','source37'):raise RuntimeError(f'{name}: object basename unavailable')
        obj=directory/('machine37_r40.o' if name=='machine37' else 'ssa37.o' if name=='ssa37' else 'source37.o' if name=='source37' else match.group(1))
        output=directory/(name+'.elf')
        subprocess.run(['as','--64','-I',str(ROOT),'-o',str(obj),str(ROOT/'compiler'/folder/(name+'.S'))],check=True)
        subprocess.run(['ld',*flags,'-o',str(output),str(obj)],check=True)
        if output.read_bytes()!=expected.read_bytes():
            raise RuntimeError(f'{name}: ledger differs from pinned executable; do not update pins without review')
        print(f'PASS {name}: independently assembled ledger equals pinned ELF ({hashlib.sha256(output.read_bytes()).hexdigest()})',flush=True)
print('All five development ledgers reproduce pinned native stages byte-for-byte')
