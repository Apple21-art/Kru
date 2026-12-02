#!/usr/bin/env python3
"""Apply the source delta to exact R312, then rebuild and compare all images.

Usage: check_r313_patch.py BASE.zip PATCH NEW_PARENT REPORT.json
Generated release evidence and manifests are deliberately outside patch scope.
"""
from pathlib import Path, PurePosixPath
import hashlib, json, os, stat, subprocess, sys, zipfile

ROOT = Path(__file__).resolve().parents[2]
BASE_SHA = 'b01c5ddffb16eb15523824769c1b9c01b7d5ef4fe5f364194e80c0261c517e38'
NAMES = ['kru', 'kru-wide180', 'kru-phi-copies', 'kru-phi-edge-lower',
         'kru-phi-machine', 'kru-phi-cfg-link', 'kru-ssa-machine','kru-stdlib-resolver','kru-source','kru-fused','kru-ssa','kru-machine','kru-link']

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def main():
    archive, patch, dest, report = [Path(s).resolve() for s in sys.argv[1:]]
    assert sha(archive) == BASE_SHA, 'wrong baseline archive'
    assert not dest.exists(), 'clean destination must not exist'
    dest.mkdir(parents=True)
    with zipfile.ZipFile(archive) as z:
        assert z.testzip() is None
        for i in z.infolist():
            rel = PurePosixPath(i.filename)
            assert not rel.is_absolute() and '..' not in rel.parts
            p = dest / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            mode = i.external_attr >> 16
            if stat.S_ISLNK(mode):
                p.symlink_to(os.fsdecode(z.read(i)))
            elif i.is_dir():
                p.mkdir(exist_ok=True)
                p.chmod(mode & 0o777)
            else:
                p.write_bytes(z.read(i))
                p.chmod(mode & 0o777)
    roots = list(dest.iterdir())
    assert len(roots) == 1 and roots[0].is_dir()
    root = roots[0]
    for p in root.rglob('*'):
        if p.is_symlink():
            assert p.resolve().is_relative_to(root), 'escaping baseline link'
    logs = []
    env = dict(os.environ, PYTHONDONTWRITEBYTECODE='1')
    def run(args):
        p = subprocess.run(args, cwd=root, env=env, capture_output=True, timeout=180)
        logs.append('$ ' + ' '.join(map(str, args)) + '\n' +
                    p.stdout.decode(errors='replace') + p.stderr.decode(errors='replace'))
        report.with_suffix('.log').write_text('\n\n'.join(logs))
        assert p.returncode == 0, (args, p.returncode, p.stderr[-1000:])
    run(['patch', '--dry-run', '-p1', '-i', str(patch)])
    run(['patch', '-p1', '-i', str(patch)])
    run(['sh', 'tools/development/rebuild_r313.sh'])
    expected = (ROOT / '.kru-current').resolve()
    actual = (root / '.kru-current').resolve()
    hashes = {n: sha(actual / n) for n in NAMES}
    assert hashes == {n: sha(expected / n) for n in NAMES}
    assert actual.name == expected.name
    result = {
        'release': 'R313', 'baseline_archive_sha256': BASE_SHA,
        'patch_sha256': sha(patch), 'dry_run': 'passed', 'apply': 'passed',
        'native_rebuild': 'all thirteen executables byte-identical to final R313 generation',
        'selected_generation': actual.name, 'executables': hashes,
        'scope': 'text-source patch; generated release evidence/manifests are distributed separately in the kit',
    }
    report.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, indent=2))

if __name__ == '__main__':
    main()
