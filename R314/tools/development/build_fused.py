#!/usr/bin/env python3
"""Development-only: assemble stage ledgers into one native compiler.

Uses GNU as/ld ONLY to originate a pinned image in a development environment;
normal Kru compilation executes the prebuilt verified ELF, while the R0 seed
reproduces that ELF from independently pinned machine-code bytes.
"""
from pathlib import Path
import subprocess, sys
root = Path(__file__).resolve().parents[2]
speed_mode = sys.argv[1:2] == ['--speed-release']
sparse_mode = speed_mode or sys.argv[1:2] == ['--sparse-release']
layout_mode = sparse_mode or sys.argv[1:2] == ['--layout-release']
accumulator_mode = layout_mode or sys.argv[1:2] == ['--accumulator-release']
release_mode = accumulator_mode or sys.argv[1:2] == ['--capacity-release']
if sys.argv[1:] and not (release_mode and len(sys.argv) == 3):
    raise SystemExit('usage: build_fused.py [--capacity-release|--accumulator-release|--layout-release|--sparse-release|--speed-release OUTPUT_DIR]')
out = Path(sys.argv[2]).resolve() if release_mode else root/'build/fused-dev'
out.mkdir(parents=True, exist_ok=True)
parts={'front':'compiler/frontend/source37.S','ssa':'compiler/ssa/ssa37.S','machine':'compiler/machine/machine37.S'}
for name, rel in parts.items():
    source=(root/rel).read_text()
    source=source.replace('.global _start', f'.global kru_{name}_start', 1)
    source=source.replace('_start:', f'kru_{name}_start:', 1)
    source=source.replace(' syscall\n', ' call kru_stage_syscall\n')
    if name == 'ssa':
        source='.set KRU_FUSED_ONEPASS, 1\n'+source
        source=source.replace('.section .bss\n', '.section .bss.kru_ssa,"aw",@nobits\n.balign 4096\n.global kru_ssa_reset_begin\nkru_ssa_reset_begin:\n', 1)
        source += '\n.section .bss.kru_ssa,\"aw\",@nobits\n.balign 4096\n.global kru_ssa_reset_end\nkru_ssa_reset_end:\n'
    if release_mode and name in ('front', 'ssa'):
        source = '.set KRU_R309_CAPACITY, 1\n' + source
    if accumulator_mode and name in ('front', 'machine'):
        source = '.set KRU_R310_ACCUMULATOR, 1\n' + source
    if layout_mode and name == 'machine':
        source = '.set KRU_R311_LAYOUT, 1\n' + source
    if speed_mode and name == 'machine':
        source = '.set KRU_R313_SPEED, 1\n' + source
    if sparse_mode and name in ('machine', 'ssa'):
        source = '.set KRU_R312_SPARSE, 1\n' + source
    assembly=out/f'{name}.S'
    assembly.write_text(source)
    subprocess.run(['as','--64','-I',str(root),'-o',str(out/f'{name}.o'),str(assembly)],check=True)
subprocess.run(['as','--64','-o',str(out/'driver.o'),str(root/'compiler/fused/driver.S')],check=True)
subprocess.run(['ld','-z','noexecstack','-o',str(out/'kru-fused74.elf'),str(out/'driver.o'),str(out/'front.o'),str(out/'ssa.o'),str(out/'machine.o')],check=True)
# The developer assembler is NOT used by Kru production builds. Strip only
# non-runtime symbols; R0 embeds the exact resulting ELF as two fixed chunks.
subprocess.run(['strip','-s',str(out/'kru-fused74.elf')],check=True)
if release_mode:
    (out/'kru-fused74.elf').rename(out/'kru-fused')
    sys.exit(0)
binary=(out/'kru-fused74.elf').read_bytes()
import hashlib
pins=[]
# The R0 seed accepts larger chunks than R74's original 32 KiB split.
# The native backend can grow while keeping exactly TWO hash-pinned seed
# chunks, preserving the existing first-party reconstruction protocol.
chunk_bytes=(len(binary)+1)//2
if chunk_bytes>49152:raise SystemExit('fused compiler exceeds 2 x 48 KiB R0 reconstruction budget')
for i,pos in enumerate(range(0,len(binary),chunk_bytes)):
    part=binary[pos:pos+chunk_bytes]
    path=root/f'compiler/fused/fused74.part{i}.hex'
    path.write_text('# Kru R74 handoff image chunk: literal bytes reproducible by R0\n'+
                    '\n'.join(' '.join(f'{b:02x}' for b in part[j:j+32]) for j in range(0,len(part),32))+'\n')
    pins.append((path.name,hashlib.sha256(path.read_bytes()).hexdigest()))
if len(pins)!=2:raise SystemExit('Unexpected release image chunk count')
(root/'compiler/prebuilt/kru-fused74.elf').write_bytes(binary)
(root/'compiler/prebuilt/kru-fused74.elf').chmod(0o755)
(root/'compiler/fused/pins.sh').write_text('fused74_digest='+hashlib.sha256(binary).hexdigest()+'\n'+
    ''.join(f'fused74_part{i}_digest={d}\n' for i,(_,d) in enumerate(pins)))
print(root/'compiler/prebuilt/kru-fused74.elf')
