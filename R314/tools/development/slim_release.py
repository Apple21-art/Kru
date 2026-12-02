#!/usr/bin/env python3
"""R87: reproducible minimal Kru native compiler distributions.

A development/packaging tool ONLY. The shipped binaries compile using Kru's
pinned, freestanding x86-64 machine-code images, never Python/C/LLVM.
"""
from __future__ import annotations
import argparse, gzip, hashlib, io, json, os, re, shutil, tarfile, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COMMON = (
    'kru',
    'compiler/prebuilt/kru-fused74.elf',
    'compiler/frontend/source37.bundle.hex',
    'compiler/ssa/ssa37.bundle.hex',
    'compiler/machine/machine37.bundle.hex',
)
LINKED_EXTRA = (
    'compiler/prebuilt/kru-elf-object34.elf',
    'compiler/prebuilt/kru-elf-link37.elf',
    'compiler/object/elf-object34.bundle.hex',
    'compiler/link/elf-link37.bundle.hex',
)
LINKED_WITNESSES = (
    'compiler/native_driver/support_images/object.part0.hex',
    'compiler/native_driver/support_images/link.part0.hex',
)
PIN_MAP = {
    'kru': ('compiler/native_driver/pins.sh', 'native75_digest'),
    'compiler/prebuilt/kru-image-only141.elf': ('compiler/native_driver/image_only141-pins.sh', 'image_only141_digest'),
    'compiler/prebuilt/kru-fused74.elf': ('compiler/fused/pins.sh', 'fused74_digest'),
    'compiler/frontend/source37.bundle.hex': ('compiler/pins.sh', 'source37_bundle_digest'),
    'compiler/ssa/ssa37.bundle.hex': ('compiler/pins.sh', 'ssa37_bundle_digest'),
    'compiler/machine/machine37.bundle.hex': ('compiler/pins.sh', 'machine37_bundle_digest'),
    'compiler/prebuilt/kru-elf-object34.elf': ('compiler/pins.sh', 'mach34_obj_elf_digest'),
    'compiler/prebuilt/kru-elf-link37.elf': ('compiler/pins.sh', 'link37_elf_digest'),
    'compiler/object/elf-object34.bundle.hex': ('compiler/pins.sh', 'mach34_obj_bundle_digest'),
    'compiler/link/elf-link37.bundle.hex': ('compiler/pins.sh', 'link37_bundle_digest'),
}
DOC = '''Kru R165 compact native compiler deployment

Linux x86-64. Supports plain-source fast-build in both profiles. The linked
profile also supports build and object.

  ./kru fast-build program.kru program
  ./kru build program.kru program
  ./kru object program.kru program.o

The driver verifies its selected compiler images and source witnesses. This
profile requires no host compiler, assembler, Python or Bash. Use the Daily
package for imports, runtime objects, numeric streaming and bootstrap recovery.

Content bytes exclude this guide, the manifest and filesystem block overhead.
'''

IMAGE_DOC = '''Kru R165 verified image-only native compiler deployment

Linux x86-64. Supports plain-source fast-build in both profiles. The linked
profile also supports build and object. Missing or changed stages fail closed.
This profile omits source and recovery witnesses. Use the Daily package for
imports, runtime objects, numeric streaming and bootstrap recovery.

  ./kru fast-build program.kru program
  ./kru build program.kru program
  ./kru object program.kru program.o

Authenticate the driver against a trusted external checksum or signature.
The packager verifies its driver and stage pins before publication.
Content bytes exclude this guide, the manifest and filesystem block overhead.
'''


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()

def read_pin(pinfile: str, key: str) -> str:
    text = (ROOT / pinfile).read_text()
    m = re.search(r'^' + re.escape(key) + r'=([0-9a-f]{64})$', text, re.M)
    if not m:
        raise ValueError(f'missing pin {key} in {pinfile}')
    return m.group(1)

def create(profile: str, destination: Path, archive: Path | None, max_bytes: int | None):
    if profile not in ('direct','linked','image-direct','image-linked'):
        raise ValueError(f'unknown deployment profile: {profile}')
    image_only = profile.startswith('image-')
    linked = profile in ('linked','image-linked')
    paths = COMMON + (LINKED_EXTRA if linked else ())
    if image_only:
        paths = ('compiler/prebuilt/kru-image-only141.elf',) + tuple(
            p for p in paths if p != 'kru' and not p.endswith('.bundle.hex'))
        witness_pins = {}
    else:
        paths += LINKED_WITNESSES if linked else ()
        inventory = json.loads((ROOT/'compiler/native_driver/support165.json').read_text())
        witness_pins = {row['path']: row['sha256'] for row in inventory['files']}
    # Evaluate all SHA-256 pins before making the destination visible.
    payload = {}
    for rel in paths:
        data = (ROOT / rel).read_bytes()
        pin = read_pin(*PIN_MAP[rel]) if rel in PIN_MAP else witness_pins[rel]
        if digest(data) != pin:
            raise ValueError(f'pin mismatch: {rel}; refusing to ship corrupted toolchain')
        payload['kru' if rel == 'compiler/prebuilt/kru-image-only141.elf' else rel] = data
    content_bytes = sum(map(len, payload.values()))
    if max_bytes is not None and content_bytes > max_bytes:
        raise ValueError(f'compiler footprint {content_bytes} > budget {max_bytes} bytes')
    manifest = {
        'release': 'R165', 'profile': profile, 'target': 'linux-x86_64',
        'production_requires_host_compiler': False,
        'has_bootstrap_recovery': False, 'has_import_resolver': False,
        'verification': 'executed-images' if image_only else 'images-and-recovery-witnesses',
        'content_bytes': content_bytes,
        'files': [{'path': path, 'bytes': len(data), 'sha256': digest(data)}
                  for path, data in sorted(payload.items())],
    }
    payload['README.txt'] = (IMAGE_DOC if image_only else DOC).encode()
    payload['MANIFEST.json'] = (json.dumps(manifest, sort_keys=True, indent=2) + '\n').encode()
    destination = destination.resolve()
    if destination.exists():
        raise FileExistsError(f'output exists: {destination}')
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.kru-slim-', dir=destination.parent) as tmp:
        staging = Path(tmp) / 'root'
        staging.mkdir()
        for rel, data in sorted(payload.items()):
            target = staging / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
            if rel == 'kru' or rel.startswith('compiler/prebuilt/'):
                target.chmod(0o755)
            else:
                target.chmod(0o644)
        os.rename(staging, destination)
    if archive is not None:
        archive.parent.mkdir(parents=True, exist_ok=True)
        if archive.exists():
            raise FileExistsError(f'archive exists: {archive}')
        with archive.open('wb') as raw:
            with gzip.GzipFile(filename='', mode='wb', fileobj=raw, mtime=0, compresslevel=9) as gz:
                with tarfile.open(fileobj=gz, mode='w', format=tarfile.USTAR_FORMAT) as tar:
                    for rel, data in sorted(payload.items()):
                        record = tarfile.TarInfo('kru-slim/' + rel)
                        record.size = len(data)
                        record.mode = 0o755 if rel == 'kru' or rel.startswith('compiler/prebuilt/') else 0o644
                        record.mtime = 0
                        record.uid = record.gid = 0
                        record.uname = record.gname = ''
                        tar.addfile(record, io.BytesIO(data))
    print(json.dumps({'profile': profile, 'content_bytes': content_bytes,
                      'distribution_bytes': sum(map(len, payload.values())),
                      'archive_bytes': archive.stat().st_size if archive else None,
                      'destination': str(destination)}, indent=2))
    return manifest

if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--profile', choices=('direct', 'linked', 'image-direct', 'image-linked'), default='linked')
    p.add_argument('--output', type=Path, required=True)
    p.add_argument('--archive', type=Path)
    p.add_argument('--max-bytes', type=int, help='hard ceiling on native compiler + pinned source content')
    a = p.parse_args()
    create(a.profile, a.output, a.archive, a.max_bytes)
