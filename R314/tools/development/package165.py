#!/usr/bin/env python3
"""Deterministic current Working Kit, exact R164 source delta and checkpoint."""
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import argparse, hashlib, importlib.util, json, os, stat, tempfile

R = Path(__file__).resolve().parents[2]
W = R.parents[1]
RELEASE = (R/'VERSION').read_text().strip()
ARCHIVE_ROOT = f'Kru-{RELEASE}'
B = Path(os.environ.get('KRU_R164_BASELINE', R.parent/'Kru-R164-Baseline'))
sha = lambda b: hashlib.sha256(b).hexdigest()
STAMP = (2026, 11, 11, 12, 0, 0)


def files(root=R, include_fresh=False):
    root = Path(root)
    rows = {}
    for p in sorted(root.rglob('*')):
        rel = p.relative_to(root)
        if (not p.is_file() or 'build' in rel.parts
                or any(part.startswith('.') or part == '__pycache__' for part in rel.parts)
                or p.suffix in {'.pyc', '.so'}
                or rel.as_posix() in {'SHA256SUMS', 'KIT.json'}):
            continue
        if (not include_fresh and rel.parent.as_posix() == f'docs/evidence/{RELEASE.lower()}'
                and rel.name.startswith('fresh-') and rel.suffix == '.json'):
            continue
        if p.is_symlink():
            raise ValueError('symlink in source '+str(rel))
        rows[rel.as_posix()] = (p.read_bytes(), stat.S_IMODE(p.stat().st_mode))
    return rows


def baseline(root=B):
    sp = importlib.util.spec_from_file_location('baseline165', R/'tests/r165/baseline.py')
    m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m)
    # A Daily fixture deliberately cannot stand in for the complete source base.
    return m.verify(root, working=True)


def archive(path, payload, kind, *, base_manifest=None,
            base_name='verified R164 Working Kit', stamp=STAMP):
    path = Path(path); path.parent.mkdir(parents=True, exist_ok=True)
    payload = dict(payload)
    entries = [dict(path=n, bytes=len(b), sha256=sha(b), mode=mode)
               for n, (b, mode) in sorted(payload.items())]
    date = '{:04d}-{:02d}-{:02d}'.format(*stamp[:3])
    metadata = dict(release=RELEASE, profile=kind, date=date,
                    status='IN_PROGRESS_NOT_A_RELEASE' if kind == 'IN_PROGRESS_NOT_A_RELEASE' else 'PASS',
                    base=base_name, base_manifest_sha256=base_manifest,
                    content_bytes=sum(row['bytes'] for row in entries), files=entries)
    payload['KIT.json'] = ((json.dumps(metadata, indent=2)+'\n').encode(), 0o644)
    sums = ''.join(sha(b)+'  '+n+'\n' for n, (b, mode) in sorted(payload.items()))
    payload['SHA256SUMS'] = (sums.encode(), 0o644)
    with tempfile.NamedTemporaryFile(prefix='.package165-', suffix='.zip', dir=path.parent, delete=False) as f:
        staged = Path(f.name)
    try:
        with ZipFile(staged, 'w', compression=ZIP_DEFLATED, compresslevel=9) as z:
            for n, (b, mode) in sorted(payload.items()):
                i = ZipInfo(ARCHIVE_ROOT+'/'+n, stamp)
                i.create_system = 3; i.external_attr = (stat.S_IFREG|mode) << 16
                z.writestr(i, b, compress_type=ZIP_DEFLATED, compresslevel=9)
        with ZipFile(staged) as z:
            if z.testzip() is not None:
                raise ValueError('archive CRC failure')
            for n, (b, mode) in payload.items():
                info = z.getinfo(ARCHIVE_ROOT+'/'+n)
                if z.read(info) != b or stat.S_IMODE(info.external_attr >> 16) != mode:
                    raise ValueError('archive byte/mode mismatch '+n)
        os.replace(staged, path)
    finally:
        staged.unlink(missing_ok=True)
    return dict(filename=path.name, bytes=path.stat().st_size, sha256=sha(path.read_bytes()),
                files=len(payload), content_bytes=sum(len(b) for b, mode in payload.values()))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--checkpoint', action='store_true')
    ap.add_argument('--include-fresh', action='store_true',
                    help='include direct fresh qualification JSON in both deliverables')
    ap.add_argument('--baseline', type=Path, default=B)
    ap.add_argument('--output', type=Path, default=W/'deliverables')
    a = ap.parse_args(); a.output.mkdir(exist_ok=True, parents=True)
    base = baseline(a.baseline)
    base_manifest = sha((base/'SHA256SUMS').read_bytes())
    current = files(include_fresh=a.include_fresh)
    base_names = {line.split(None, 1)[1] for line in (base/'SHA256SUMS').read_text().splitlines()}
    old = {n: v for n, v in files(base, include_fresh=True).items() if n in base_names}
    delta = {n: v for n, v in current.items() if old.get(n) != v}
    removed = sorted(set(old)-set(current))
    delta['DELTA.json'] = ((json.dumps(dict(release=RELEASE, base='R164',
        base_manifest_sha256=base_manifest, changed=sorted(delta), removed=removed), indent=2)+'\n').encode(), 0o644)
    if a.checkpoint:
        report = dict(status='IN_PROGRESS_NOT_A_RELEASE', release=RELEASE,
                      checkpoint=archive(a.output/f'Kru-{RELEASE}-Recovery-Checkpoint.zip', delta,
                                         'IN_PROGRESS_NOT_A_RELEASE', base_manifest=base_manifest))
        print(json.dumps(report)); return
    report = dict(status='PASS', release=RELEASE, base_manifest_sha256=base_manifest,
                  working=archive(a.output/f'Kru-{RELEASE}-Working-Kit.zip', current,
                                  'private-working-kit', base_manifest=base_manifest),
                  source_delta=archive(a.output/f'Kru-{RELEASE}-Source-and-Evidence.zip', delta,
                                       'delta-on-R164', base_manifest=base_manifest))
    (a.output/f'{RELEASE}-Package-Identity.json').write_text(json.dumps(report, indent=2)+'\n')
    print(json.dumps(report))


if __name__ == '__main__':
    main()
