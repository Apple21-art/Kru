"""Compile inside each emulated CPU, then execute that CPU's emitted ELF."""
from pathlib import Path
import json
import os
import shutil
import sys
import tempfile

from test_boundaries import arity_case, mixed_case
from test_inlining import CLI, ROOT, binary_case, run
sys.path.insert(0, str(ROOT/'tests/r299'))
from test_qemu_compat import MODELS


def main(d):
    emulator = os.environ.get('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')
    if not emulator:
        raise RuntimeError('QEMU x86-64 required for the full gate')
    cases = [arity_case(16, 3), mixed_case(), binary_case(2, 30, 1<<63, 63, 11),
             binary_case(4, 22, 0xffffffff, 32), binary_case(3, 27, (1<<64)-27, 15)]
    results = {}
    for cpu in MODELS:
        builds = runs = 0
        for raw, vectors in cases:
            src = d/'input'
            src.write_bytes(raw)
            for flags in ([], ['--stack-only']):
                host, guest = d/'host', d/'guest'
                host.unlink(missing_ok=True)
                guest.unlink(missing_ok=True)
                h = run([CLI, 'cfg-native', src, host, *flags])
                g = run([emulator, '-cpu', cpu, ROOT/'kru-wide180', src, guest, '--cfg-native', *flags])
                assert h.returncode == g.returncode == 0 and host.read_bytes() == guest.read_bytes(), (cpu, h, g)
                builds += 1
                for data, status, want in vectors:
                    got = run([emulator, '-cpu', cpu, guest], data)
                    assert (got.returncode, got.stdout, got.stderr) == (status, want, b''), (cpu, got)
                    runs += 1
        results[cpu] = {'byte_identical_guest_builds':builds, 'exact_executions':runs}
    print(json.dumps(results, indent=2))


if __name__ == '__main__':
    d = Path(tempfile.mkdtemp(prefix='kru304-qemu-'))
    try:
        main(d)
    except BaseException:
        print('Failure artifacts retained in', d, file=sys.stderr)
        raise
    else:
        shutil.rmtree(d)
