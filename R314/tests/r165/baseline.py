#!/usr/bin/env python3
"""Locate the immutable R164 baseline or authenticate the portable Daily fixture.

Call ``baseline_root(required=(...))`` before reading baseline source. A provided
KRU_R164_BASELINE is accepted only with a pinned R164 manifest and matching bytes.
The bundled Daily archive supplies all production baseline sources without a
separate Working Kit. It is never treated as the base for a full source delta.
"""
from pathlib import Path, PurePosixPath
from zipfile import ZipFile
import hashlib, json, os, shutil, stat, tempfile

R = Path(__file__).resolve().parents[2]
FIXTURE = Path(__file__).with_name('baseline164.zip')
ARCHIVE_SHA256 = '8eea81e553f32d0281ddb58ffd6a29f525858b7ed3f037ecc173a05a3ba354dc'
DAILY_MANIFEST_SHA256 = '2b83763332fae561c0e4a32e102ec73b8fca71956a02068b118d2452c290ea80'
WORKING_MANIFEST_SHA256 = '0a41fc468a273d4df5239aaf5fee75709e90a601cca5711a1e87c39283050860'
sha = lambda b: hashlib.sha256(b).hexdigest()


def _path(name):
    p = PurePosixPath(name)
    if (not p.parts or p.is_absolute() or '..' in p.parts or '\\' in name
            or p.as_posix() != name):
        raise ValueError('unsafe baseline path: '+name)
    return p


def verify(root, required=(), *, working=False):
    """Verify the pinned manifest and every listed byte; validate Daily modes."""
    root = Path(root).resolve()
    manifest = root/'SHA256SUMS'
    digest = sha(manifest.read_bytes())
    allowed = {WORKING_MANIFEST_SHA256} if working else {WORKING_MANIFEST_SHA256, DAILY_MANIFEST_SHA256}
    if manifest.is_symlink() or digest not in allowed:
        raise ValueError('unrecognized R164 baseline manifest')
    rows = {}
    for line in manifest.read_text().splitlines():
        h, name = line.split(None, 1)
        p = _path(name)
        if (name in rows or len(h) != 64 or any(c not in '0123456789abcdef' for c in h)):
            raise ValueError('invalid R164 manifest entry: '+name)
        target = root.joinpath(*p.parts)
        if any(root.joinpath(*p.parts[:n]).is_symlink() for n in range(1, len(p.parts)+1)):
            raise ValueError('symlink in R164 baseline: '+name)
        if not target.is_file() or sha(target.read_bytes()) != h:
            raise ValueError('R164 baseline hash mismatch: '+name)
        rows[name] = h
    if (root/'VERSION').read_text().strip() != 'R164':
        raise ValueError('wrong baseline release')
    for name in required:
        _path(name)
        if name not in rows:
            raise ValueError('R164 baseline does not contain '+name)
    if digest == DAILY_MANIFEST_SHA256:
        for name in ['DEPLOYMENT.json', 'README.txt', 'SHA256SUMS']:
            if stat.S_IMODE((root/name).stat().st_mode) != 0o644:
                raise ValueError('R164 metadata mode mismatch: '+name)
        m = json.loads((root/'DEPLOYMENT.json').read_text())
        names = set()
        for row in m['files']:
            name = row['path']; _path(name)
            p = root/name
            if (name in names or name not in rows or p.stat().st_size != row['bytes']
                    or sha(p.read_bytes()) != row['sha256']
                    or stat.S_IMODE(p.stat().st_mode) != row['mode']):
                raise ValueError('R164 deployment inventory mismatch: '+name)
            names.add(name)
        if (m['release'] != 'R164' or m['profile'] != 'daily-use-production'
                or names != set(rows)-{'DEPLOYMENT.json', 'README.txt'}
                or sum(row['bytes'] for row in m['files']) != m['content_bytes']):
            raise ValueError('incomplete R164 deployment inventory')
        actual = {p.relative_to(root).as_posix() for p in root.rglob('*')
                  if p.is_file() and 'build' not in p.relative_to(root).parts
                  and '__pycache__' not in p.relative_to(root).parts}
        if actual != set(rows)|{'SHA256SUMS'}:
            raise ValueError('R164 fixture manifest coverage mismatch')
    return root


def _extract_fixture(destination):
    if sha(FIXTURE.read_bytes()) != ARCHIVE_SHA256:
        raise ValueError('R164 fixture archive SHA256 mismatch')
    with ZipFile(FIXTURE) as z:
        if z.testzip() is not None:
            raise ValueError('R164 fixture archive CRC failure')
        seen = set()
        for info in z.infolist():
            name = info.filename.rstrip('/')
            p = _path(name); mode = info.external_attr >> 16
            if p.parts[0] != 'Kru-R164' or name in seen:
                raise ValueError('unexpected R164 archive member: '+name)
            seen.add(name)
            if not (stat.S_ISDIR(mode) if info.is_dir() else stat.S_ISREG(mode)):
                raise ValueError('unsafe R164 archive mode: '+name)
            target = destination.joinpath(*p.parts)
            if info.is_dir():
                target.mkdir(parents=True, exist_ok=True)
                target.chmod(stat.S_IMODE(mode))
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(z.read(info)); target.chmod(stat.S_IMODE(mode))
            if stat.S_IMODE(target.stat().st_mode) != stat.S_IMODE(mode):
                raise ValueError('R164 archive mode mismatch: '+name)
    return verify(destination/'Kru-R164')


def baseline_root(required=()):
    """Return a verified R164 root, extracting the exact fixture when needed."""
    provided = os.environ.get('KRU_R164_BASELINE')
    external = Path(provided) if provided else R.parent/'Kru-R164-Baseline'
    if provided or external.exists():
        return verify(external, required)
    destination = R/'build/r165-baseline'
    root = destination/'Kru-R164'
    if root.exists():
        # Recheck the exact fixture identity even when a prior extraction exists.
        if sha(FIXTURE.read_bytes()) != ARCHIVE_SHA256:
            raise ValueError('R164 fixture archive SHA256 mismatch')
        return verify(root, required)
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.r165-baseline-', dir=destination.parent) as td:
        staged = Path(td)/'fixture'; staged.mkdir()
        _extract_fixture(staged)
        # The destination contains only this authenticated fixture.
        if destination.exists():
            shutil.rmtree(destination)
        os.rename(staged, destination)
    return verify(root, required)


if __name__ == '__main__':
    print(baseline_root())
