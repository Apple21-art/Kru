#!/usr/bin/env python3
"""Reconstruct and link the frozen real-convolution ABI with Kru's native driver."""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--kru', type=Path, default=ROOT/'kru')
    args = parser.parse_args()
    kru = args.kru.resolve()
    manifest = json.loads((ROOT/'runtime/science160/manifest.json').read_text())
    with tempfile.TemporaryDirectory(prefix='signal-native-') as directory:
        directory = Path(directory)
        entry, library, executable = (directory/name for name in ('entry.o', 'science160.o', 'signal'))
        subprocess.run(['as', '--64', ROOT/'tests/r167/signal_native.S', '-o', entry], check=True)
        subprocess.run([kru, 'runtime', 'object', 'science160', library], check=True)
        assert hashlib.sha256(library.read_bytes()).hexdigest() == manifest['object_sha256']
        subprocess.run([kru, 'link', executable, entry, library], check=True)
        image = executable.read_bytes()
        assert image[:6] == b'\x7fELF\x02\x01'
        assert struct.unpack_from('<HH', image, 16) == (3, 62)  # static x86-64 PIE
        phoff, _, _, _, phentsize, phnum = struct.unpack_from('<QQIHHH', image, 32)
        ph_types = [struct.unpack_from('<I', image, phoff + i*phentsize)[0] for i in range(phnum)]
        assert 2 not in ph_types and 3 not in ph_types  # no PT_DYNAMIC or PT_INTERP
        subprocess.run([executable], check=True)
        print(json.dumps(dict(status='PASS', object_sha256=manifest['object_sha256'],
                              object_bytes=manifest['object_bytes'], executable_bytes=len(image),
                              symbols_tested=3, link='native kru', dynamic_loader=False)))


if __name__ == '__main__':
    main()
