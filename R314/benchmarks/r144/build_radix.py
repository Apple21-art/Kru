#!/usr/bin/env python3
"""Development-only compile maintained caller reference plus handwritten helpers.
Does not overwrite release assembly/images/pins; candidate only.
"""
from pathlib import Path
import subprocess
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'build/r144';D.mkdir(parents=True,exist_ok=True)
flags=['-O3','-march=x86-64','-mtune=generic','-fno-ident','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fPIC','-DKRU_NATIVE_BASE140','-DKRU_RADIX144']
s=D/'radix.S';subprocess.run(['gcc',*flags,'-S',ROOT/'runtime/bigint53/kru_bigint53.c','-o',s],check=True)
s.write_text(s.read_text()+'\n.include "runtime/math52/native_base140.S"\n.include "runtime/math52/radix144.S"\n')
subprocess.run(['as','--64','-I',ROOT,'-o',D/'radix.o',s],check=True);subprocess.run(['ld','-shared','-o',D/'radix.so',D/'radix.o'],check=True)
