#!/usr/bin/env python3
"""Development-only generation of exact FP8 positive-finite decode tables.
No dependency on Python in normal Kru build or when executing the object.
"""
from pathlib import Path
import struct
here=Path(__file__).parent

def bits(f): return struct.unpack('<I', struct.pack('<f',f))[0]
def decode(k,expbits,mantbits,bias):
 mmax=(1<<mantbits)-1
 m=k&mmax
 e=(k>>mantbits)&((1<<expbits)-1)
 if e==0: return m*2.0**(1-bias-mantbits)
 return (1+m/2.0**mantbits)*2.0**(e-bias)
with (here/'fp8_tables.inc').open('w') as f:
 f.write('/* Auto-generated from format definition, checked into release. */\n.section .rodata\n.p2align 4\nfp8_e4_positive:\n')
 for k in range(127):
  if k==127: continue
  f.write('  .long 0x%08x /* 0x%02x */\n'%(bits(decode(k,4,3,7)),k))
 f.write('.p2align 4\nfp8_e5_positive:\n')
 for k in range(124):
  f.write('  .long 0x%08x /* 0x%02x */\n'%(bits(decode(k,5,2,15)),k))
print('generated fp8_tables.inc')
