#!/usr/bin/env python3
"""Development-only R161 stage originator; never called by Kru builds.

Assemble maintained ledgers, package literal R0 images, then update the explicit
release identities. Review and test the source before originating images.
"""
from pathlib import Path
import hashlib, re, struct, subprocess

R = Path(__file__).resolve().parents[2]
D = R / 'build/freeze161'
D.mkdir(parents=True, exist_ok=True)
stages = [
    ('frontend', 'source37', 'source37', 'source37.o', ['-s']),
    ('ssa', 'ssa37', 'ssa37', 'ssa37.o', ['-s', '-pie', '--no-dynamic-linker', '--build-id=none', '--hash-style=gnu', '--rosegment']),
    ('machine', 'machine37', 'machine37', 'machine37_r40.o', ['-s', '-pie', '--no-dynamic-linker', '--build-id=none', '--hash-style=gnu']),
    ('object', 'elf-object34', 'mach34_obj', 'object34.o', ['-shared', '-e', '_start', '--build-id=none', '--hash-style=gnu']),
    ('link', 'elf-link37', 'link37', 'link37.o', []),
]
pins = (R / 'compiler/pins.sh').read_text()
for folder, name, prefix, objname, flags in stages:
    obj = D / objname
    exe = D / (name + '.elf')
    subprocess.run(['as', '--64', '-I', str(R), '-o', str(obj), str(R / 'compiler' / folder / (name + '.S'))], check=True)
    subprocess.run(['ld', *flags, '-o', str(exe), str(obj)], check=True)
    b = exe.read_bytes()
    assert b[:4] == b'\x7fELF' and len(b) <= 49152, (name, len(b))
    bundle = b'KRUIMG1\0' + struct.pack('<6I', len(b) + 64, len(b), 1, 0, 0, 0)
    bundle += struct.pack('<IIIIQQ', 0, 0, len(b), 4096, 0, 64) + b
    for suffix, payload in [('elf.hex', b), ('bundle.hex', bundle)]:
        path = R / 'compiler' / folder / (name + '.' + suffix)
        path.write_text('\n'.join(payload[i:i+32].hex(' ') for i in range(0, len(payload), 32)) + '\n')
        pin = prefix + ('_bundle_digest' if suffix.startswith('bundle') else '_elf_digest')
        digest = hashlib.sha256(path.read_bytes() if suffix.startswith('bundle') else payload).hexdigest()
        pins, count = re.subn(r'^' + pin + r'=\w+$', pin + '=' + digest, pins, flags=re.M)
        assert count == 1, pin
    target = R / 'compiler/prebuilt' / ('kru-' + name + '.elf')
    target.write_bytes(b)
    target.chmod(0o755)
    print(name, len(b), hashlib.sha256(b).hexdigest())
(R / 'compiler/pins.sh').write_text(pins)
subprocess.run(['python3', str(R / 'tools/development/build_fused.py')], check=True)
subprocess.run(['python3', str(R / 'compiler/native_driver/development_build.py')], check=True)
