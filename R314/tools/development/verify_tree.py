#!/usr/bin/env python3
"""Audit the complete R169.1 Working Kit against its local manifest and release pins.

This is an integrity/consistency audit, NOT cryptographic authentication: the
kit's SHA256SUMS and embedded pin manifest have no trusted external signature.
Pin an external digest of SHA256SUMS or the whole archive before distribution.
"""
from __future__ import annotations
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import sys

ROOT = Path(__file__).resolve().parents[2]
CHUNK = 1024 * 1024
PIN_PATTERN = re.compile(r'^([A-Za-z0-9_]+)=([a-f0-9]{64})$', re.M)
LINE_PATTERN = re.compile(r'^([a-f0-9]{64})  ([^\n]+)$')


def sha(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open('rb') as handle:
        while True:
            block = handle.read(CHUNK)
            if not block:
                break
            digest.update(block)
    return digest.hexdigest()


def pins(rel: str) -> dict[str, str]:
    return dict(PIN_PATTERN.findall((ROOT / rel).read_text()))


def verify_versioned_release(failures: list[str]) -> None:
    """R277: verify one complete CLI/backend generation and stable launchers.

    The old root native75_digest pin describes the original pre-migration
    image, not the current symlink target. Validate the selected generation
    using its own separate image hashes and raw backend digest instead.
    """
    import json
    current = ROOT / '.kru-current'
    release_dir = ROOT / '.kru-releases'
    try:
        selected = current.resolve(strict=True)
        if not selected.is_dir() or selected.parent != release_dir.resolve():
            failures.append('generation pointer escapes .kru-releases')
            return
        for name in ('kru', 'kru-wide180'):
            launcher = ROOT / name
            if not launcher.is_symlink() or os.readlink(launcher) != f'.kru-current/{name}':
                failures.append(f'noncanonical versioned root launcher: {name}')
            if launcher.resolve(strict=True) != selected / name:
                failures.append(f'launcher selects wrong generation: {name}')
        checks = (selected / 'RELEASE.SHA256SUMS').read_text().splitlines()
        required = {'kru', 'kru-wide180'}
        if selected.name.startswith(('r279-', 'r280-', 'r281-', 'r282-', 'r283-', 'r284-', 'r293-', 'r294-', 'r295-', 'r296-', 'r297-', 'r298-', 'r299-', 'r300-', 'r301-', 'r302-', 'r303-', 'r304-', 'r305-', 'r306-', 'r307-', 'r308-', 'r309-', 'r310-', 'r311-', 'r312-', 'r313-', 'r314-')):
            required.add('kru-phi-copies')
        if selected.name.startswith(('r280-', 'r281-', 'r282-', 'r283-', 'r284-', 'r293-', 'r294-', 'r295-', 'r296-', 'r297-', 'r298-', 'r299-', 'r300-', 'r301-', 'r302-', 'r303-', 'r304-', 'r305-', 'r306-', 'r307-', 'r308-', 'r309-', 'r310-', 'r311-', 'r312-', 'r313-', 'r314-')):
            required.add('kru-phi-edge-lower')
        if selected.name.startswith(('r282-', 'r283-', 'r284-', 'r293-', 'r294-', 'r295-', 'r296-', 'r297-', 'r298-', 'r299-', 'r300-', 'r301-', 'r302-', 'r303-', 'r304-', 'r305-', 'r306-', 'r307-', 'r308-', 'r309-', 'r310-', 'r311-', 'r312-', 'r313-', 'r314-')):
            required.add('kru-phi-machine')
        if selected.name.startswith(('r283-', 'r284-', 'r293-', 'r294-', 'r295-', 'r296-', 'r297-', 'r298-', 'r299-', 'r300-', 'r301-', 'r302-', 'r303-', 'r304-', 'r305-', 'r306-', 'r307-', 'r308-', 'r309-', 'r310-', 'r311-', 'r312-', 'r313-', 'r314-')):
            required.add('kru-phi-cfg-link')
        if selected.name.startswith(('r284-', 'r293-', 'r294-', 'r295-', 'r296-', 'r297-', 'r298-', 'r299-', 'r300-', 'r301-', 'r302-', 'r303-', 'r304-', 'r305-', 'r306-', 'r307-', 'r308-', 'r309-', 'r310-', 'r311-', 'r312-', 'r313-', 'r314-')):
            required.add('kru-ssa-machine')
        if selected.name.startswith(("r311-", "r312-", "r313-", "r314-")):
            required.add("kru-link")
        if selected.name.startswith(("r310-", "r311-", "r312-", "r313-", "r314-")):
            required.add("kru-machine")
        if selected.name.startswith(("r309-", "r310-", "r311-", "r312-", "r313-", "r314-")):
            required.update(("kru-source", "kru-fused", "kru-ssa"))
        if selected.name.startswith(("r308-", "r309-", "r310-", "r311-", "r312-", "r313-", "r314-")):
            required.add("kru-stdlib-resolver")
            inventory_name = "stdlib314.sha256" if selected.name.startswith("r314-") else "stdlib313.sha256" if selected.name.startswith("r313-") else "stdlib312.sha256" if selected.name.startswith("r312-") else "stdlib308.sha256"
            inventory = (ROOT / "compiler/resolver165" / inventory_name).read_text().splitlines()
            library = selected / "stdlib"
            if library.is_symlink() or not library.is_dir():
                failures.append("selected generation lacks a physical standard library")
            else:
                entries = list(library.rglob("*"))
                if any(p.is_symlink() for p in entries):
                    failures.append("unexpected symbolic link in selected standard library")
                actual = sorted(p.relative_to(library).as_posix() for p in entries if p.is_file())
                expected = []
                for row in inventory:
                    match = LINE_PATTERN.fullmatch(row)
                    if not match:
                        failures.append("malformed standard library inventory")
                        return
                    expected.append(match[2])
                if actual != expected:
                    failures.append("selected standard library inventory differs")
                else:
                    for name, row in zip(actual, inventory):
                        if sha(library / name) != row[:64]:
                            failures.append(f"selected standard library digest mismatch: {name}")
        hashes = {}
        for line in checks:
            m = LINE_PATTERN.fullmatch(line)
            if m is None or m[2] not in required or m[2] in hashes:
                failures.append('malformed selected generation RELEASE.SHA256SUMS')
                return
            hashes[m[2]] = m[1]
        if set(hashes) != required:
            failures.append('selected generation missing executable hashes')
            return
        for name, expected in hashes.items():
            candidate = selected / name
            if not candidate.is_file() or candidate.is_symlink() or sha(candidate) != expected:
                failures.append(f'selected generation executable mismatch: {name}')
        pin = (selected / 'backend.sha256').read_bytes()
        if len(pin) != 32 or bytes.fromhex(sha(selected / 'kru-wide180')) != pin:
            failures.append('selected generation backend pin mismatch')
        # Link integrity is independently inventoried (including retained
        # generations); links may not escape this extracted working kit.
        expected_links = json.loads((ROOT / ('R314_SYMLINKS.json' if selected.name.startswith('r314-') else 'R313_SYMLINKS.json' if selected.name.startswith('r313-') else 'R312_SYMLINKS.json' if selected.name.startswith('r312-') else 'R311_SYMLINKS.json' if selected.name.startswith('r311-') else 'R310_SYMLINKS.json' if selected.name.startswith('r310-') else 'R309_SYMLINKS.json' if selected.name.startswith('r309-') else 'R308_SYMLINKS.json' if selected.name.startswith('r308-') else 'R307_SYMLINKS.json' if selected.name.startswith('r307-') else 'R306_SYMLINKS.json' if selected.name.startswith('r306-') else 'R305_SYMLINKS.json' if selected.name.startswith('r305-') else 'R304_SYMLINKS.json' if selected.name.startswith('r304-') else 'R303_SYMLINKS.json' if selected.name.startswith('r303-') else 'R302_SYMLINKS.json' if selected.name.startswith('r302-') else 'R301_SYMLINKS.json' if selected.name.startswith('r301-') else 'R300_SYMLINKS.json' if selected.name.startswith('r300-') else 'R299_SYMLINKS.json' if selected.name.startswith('r299-') else 'R298_SYMLINKS.json' if selected.name.startswith('r298-') else 'R297_SYMLINKS.json' if selected.name.startswith('r297-') else 'R296_SYMLINKS.json' if selected.name.startswith('r296-') else 'R295_SYMLINKS.json' if selected.name.startswith('r295-') else 'R294_SYMLINKS.json' if selected.name.startswith('r294-') else 'R293_SYMLINKS.json' if selected.name.startswith('r293-') else 'R284_SYMLINKS.json' if selected.name.startswith('r284-') else 'R283_SYMLINKS.json' if selected.name.startswith('r283-') else 'R282_SYMLINKS.json' if selected.name.startswith('r282-') else 'R281_SYMLINKS.json' if selected.name.startswith('r281-') else 'R280_SYMLINKS.json' if selected.name.startswith('r280-') else 'R279_SYMLINKS.json')).read_text())
        actual_links = {}
        for here, dirs, files in os.walk(ROOT, followlinks=False):
            dirs[:] = [name for name in dirs if name != '__pycache__']
            for name in [*dirs, *files]:
                link = Path(here) / name
                if link.is_symlink():
                    rel = link.relative_to(ROOT).as_posix()
                    actual_links[rel] = os.readlink(link)
                    resolved = link.resolve(strict=True)
                    if not resolved.is_relative_to(ROOT.resolve()):
                        failures.append(f'escaping link: {rel}')
            dirs[:] = [d for d in dirs if not (Path(here) / d).is_symlink()]
        if actual_links != expected_links:
            failures.append('generation symlink inventory mismatch')
    except (OSError, RuntimeError, ValueError, KeyError, TypeError) as exc:
        failures.append(f'versioned generation verification failed: {exc}')


def verify() -> int:
    manifest = ROOT / 'SHA256SUMS'
    failures: list[str] = []
    versioned = (ROOT / '.kru-current').is_symlink()
    known: set[str] = set()
    count = 0
    for number, raw in enumerate(manifest.read_text().splitlines(), start=1):
        match = LINE_PATTERN.fullmatch(raw)
        if not match:
            failures.append(f'SHA256SUMS line {number}: invalid manifest entry')
            continue
        expected, rel = match.groups()
        # Ensure a digest never silently validates outside the kit.
        if rel in known or rel.startswith('/') or '..' in Path(rel).parts or not rel:
            failures.append(f'SHA256SUMS line {number}: duplicate/unsafe path {rel!r}')
            continue
        known.add(rel)
        path = ROOT / rel
        try:
            st = path.lstat()
            if not stat.S_ISREG(st.st_mode) or stat.S_ISLNK(st.st_mode):
                failures.append(f'not a regular file: {rel}')
            elif sha(path) != expected:
                failures.append(f'hash mismatch: {rel}')
            else:
                count += 1
        except FileNotFoundError:
            failures.append(f'missing: {rel}')
        except OSError as exc:
            failures.append(f'unreadable: {rel}: {exc}')
    stages = [('source37', 'source37', 'frontend'), ('ssa37', 'ssa37', 'ssa'),
              ('machine37', 'machine37', 'machine'), ('elf-object34', 'mach34_obj', 'object'),
              ('elf-link37', 'link37', 'link')]
    stagepins = pins('compiler/pins.sh')
    expected_files = []
    for name, prefix, folder in stages:
        expected_files.append((f'compiler/prebuilt/kru-{name}.elf', stagepins.get(f'{prefix}_elf_digest')))
        expected_files.append((f'compiler/{folder}/{name}.bundle.hex', stagepins.get(f'{prefix}_bundle_digest')))
    otherpins = [
        ('kru', 'compiler/native_driver/pins.sh', 'native75_digest'),
        ('compiler/prebuilt/kru-fused74.elf', 'compiler/fused/pins.sh', 'fused74_digest'),
        ('compiler/prebuilt/kru-resolver165.elf', 'compiler/resolver165/pins.sh', 'resolver165_digest'),
        ('compiler/prebuilt/kru-image-only141.elf', 'compiler/native_driver/image_only141-pins.sh', 'image_only141_digest'),
    ]
    for rel, pinfile, key in otherpins:
        if rel == 'kru' and versioned:
            continue  # verified against the selected release generation below
        expected_files.append((rel, pins(pinfile).get(key)))
    try:
        inventory = json.loads((ROOT/'compiler/native_driver/support165.json').read_text())
        expected_files.extend((record['path'], record['sha256']) for record in inventory['files'])
    except (OSError, ValueError, KeyError) as exc:
        failures.append(f'invalid native support inventory: {exc}')
    for rel, expected in expected_files:
        if expected is None:
            failures.append(f'missing pin: {rel}')
            continue
        path = ROOT / rel
        try:
            if not path.is_file() or path.is_symlink() or sha(path) != expected:
                failures.append(f'native pin mismatch: {rel}')
        except OSError:
            failures.append(f'native pin unreadable: {rel}')
    # Detect injections into pinned source and import lookup trees. Ignore
    # developer cache and pycache output; they are never executable by Kru.
    for directory in ('stdlib', 'compiler', 'runtime'):
        for current, dirs, files in os.walk(ROOT/directory, followlinks=False):
            dirs[:] = [d for d in dirs if d != '__pycache__']
            for name in files:
                path = Path(current)/name
                rel = path.relative_to(ROOT).as_posix()
                if rel not in known:
                    failures.append(f'unlisted protected file: {rel}')
    if versioned:
        verify_versioned_release(failures)
    if failures:
        for failure in failures[:80]:
            print('FAIL:', failure, file=sys.stderr)
        if len(failures) > 80:
            print(f'... {len(failures)-80} further failures', file=sys.stderr)
        print(f'Verification FAILED: {len(failures)} issue(s), {count} manifest files matched', file=sys.stderr)
        return 1
    print(f'Verified {count} manifest files and {len(expected_files)} native pin/inventory references.')
    print('Warning: SHA256SUMS and pinned binaries are locally consistent but UNSIGNED.')
    return 0


if __name__ == '__main__':
    if len(sys.argv) != 1:
        raise SystemExit('usage: ./kru verify')
    raise SystemExit(verify())
