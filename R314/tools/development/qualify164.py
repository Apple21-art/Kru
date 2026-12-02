#!/usr/bin/env python3
"""Qualify fresh Working/Daily ZIPs using extracted production files only."""
from pathlib import Path, PurePosixPath
from zipfile import ZipFile
import argparse, hashlib, json, os, shutil, stat, struct, subprocess as S, time

R = Path(__file__).resolve().parents[2]
sha = lambda b: hashlib.sha256(b).hexdigest()
SMOKE = {
    'complex164': '''use std::math::cx164 as c;
pub fn main()->i32 {
 let a:=c::new(4613937818241073152u64,4616189618054758400u64)
 let b:=c::div(a,a)
 assert_equal(b.re,4607182418800017408u64)
 assert_equal(b.im,0u64)
 assert_equal(c::norm(a),4617315517961601024u64)
 ret 0
}
''',
    'number164': '''use std::math::disc160::mod as m;
use std::math::disc160::prime as p;
use std::math::disc160::factor as f;
use std::math::nt164::reduce as r;
use std::math::nt164::mont as z;
pub fn main()->i32 {
 assert_equal(m::mul(18446744073709551614u64,18446744073709551614u64,18446744073709551615u64),1u64)
 assert_equal(m::pow(2u64,18446744073709551615u64,18446744073709551557u64),576460752303423488u64)
 assert_equal(m::inverse(6u64,15u64),0u64)
 assert_equal(p::is_prime(18446744073709551557u64),1u64)
 assert_equal(f::bounded(1000036000099u64,17u64,0u64),0u64)
 let d:=f::bounded(1000036000099u64,17u64,250000u64)
 assert_equal(1000036000099u64%d,0u64)
 assert_equal(p::is_prime(d),1u64)
 assert_equal(r::wide(1u64,0u64,17u64),1u64)
 assert_equal(z::nprime(18446744073709551615u64),1u64)
 assert_equal(f::count(360u64),24u64)
 assert_equal(f::totient(360u64),96u64)
 assert_equal(f::mobius(30u64),0u64)
 ret 0
}
''',
}


def extract(archive, destination):
    """Reject unsafe/duplicate entries; restore and check all Unix file modes."""
    destination = Path(destination)
    with ZipFile(archive) as z:
        assert z.testzip() is None, 'archive CRC failure'
        seen = set()
        for i in z.infolist():
            p = PurePosixPath(i.filename)
            mode = i.external_attr >> 16
            assert (p.parts and p.parts[0] == 'Kru-R164' and '..' not in p.parts
                    and not p.is_absolute() and '\\' not in i.filename
                    and p.as_posix() == i.filename.rstrip('/')
                    and p.as_posix() not in seen), ('unsafe archive path', i.filename)
            seen.add(p.as_posix())
            assert (stat.S_ISDIR(mode) if i.is_dir() else stat.S_ISREG(mode)), ('unsafe archive mode', i.filename)
            out = destination.joinpath(*p.parts)
            if i.is_dir():
                out.mkdir(exist_ok=True, parents=True)
            else:
                out.parent.mkdir(exist_ok=True, parents=True)
                out.write_bytes(z.read(i))
                out.chmod(mode & 0o777)
                assert stat.S_IMODE(out.stat().st_mode) == mode & 0o777, i.filename
    root = destination/'Kru-R164'
    covered = set()
    for line in (root/'SHA256SUMS').read_text().splitlines():
        h, n = line.split(None, 1)
        p = PurePosixPath(n)
        assert len(h) == 64 and all(c in '0123456789abcdef' for c in h)
        assert p.parts and not p.is_absolute() and '..' not in p.parts and '\\' not in n and n not in covered
        assert sha((root/n).read_bytes()) == h, n
        covered.add(n)
    actual = {p.relative_to(root).as_posix() for p in root.rglob('*') if p.is_file()}
    assert covered == actual - {'SHA256SUMS'}, ('manifest coverage', sorted(actual-covered), sorted(covered-actual))
    deployment = root/'DEPLOYMENT.json'
    if deployment.exists():
        m = json.loads(deployment.read_text())
        assert m['release'] == 'R164'
        for row in m['files']:
            p = root/row['path']
            assert p.stat().st_size == row['bytes'] and stat.S_IMODE(p.stat().st_mode) == row['mode'], row['path']
            assert sha(p.read_bytes()) == row['sha256'], row['path']
        assert sum(row['bytes'] for row in m['files']) == m['content_bytes']
    return root, len(covered)


def production(root, work, run):
    """Small production gates shared by fresh extraction and deployment tests."""
    root, work = Path(root), Path(work)
    work.mkdir(parents=True, exist_ok=True)
    cli = root/'kru'
    run([cli, 'bootstrap'])
    registry = [line.split() for line in (root/'runtime/objects.tsv').read_text().splitlines()
                if line and not line.startswith('#')]
    names = run([cli, 'runtime', 'list']).decode().splitlines()
    assert names == [row[0] for row in registry] and len(names) == 15 and 'science164' in names
    for name, image, bundle, ih, bh, oh in registry:
        assert sha((root/image).read_bytes()) == ih and sha((root/bundle).read_bytes()) == bh
        out = work/(name+'.o')
        alias = work/(name+'.alias.o')
        run([cli, 'runtime', 'object', name, out])
        run([cli, name+'-object', alias])
        assert out.read_bytes() == alias.read_bytes() and sha(out.read_bytes()) == oh, name
    inputs = {}
    for name, source in SMOKE.items():
        path = work/(name+'.kru')
        path.write_text(source)
        inputs[name] = path
        for mode in ['fast-build', 'build', 'object', 'typed-hir', 'typed-ssa', 'typed-fnir', 'typed-machine']:
            out = work/(name+'-'+mode)
            run([cli, mode, path, out])
            if mode in ['fast-build', 'build']:
                run([out])
    provider = root/'runtime/pack164/provider.kru'
    out = work/'all67'
    run([cli, 'fast-build', provider, out])
    run([out])
    loader = root/'runtime/pack164/loader.elf'
    pack = root/'runtime/pack164/math164.kpack'
    assert loader.stat().st_size == 13704 and pack.stat().st_size == 88816
    assert run([loader, pack, '1']) == bytes(8)
    emitted = run([loader, '--emit', pack, '1'])
    out = work/'all67-emitted'
    out.write_bytes(emitted)
    out.chmod(0o755)
    run([out])
    va, vb = work/'a.bin', work/'b.bin'
    va.write_bytes(struct.pack('<4d', 1, 2, 3, 4))
    vb.write_bytes(struct.pack('<4d', 5, 6, 7, 8))
    for command in ['numeric41', 'numeric']:
        out = work/(command+'.bin')
        run([cli, command, 'f64-add', va, vb, out])
        assert out.read_bytes() == struct.pack('<4d', 6, 8, 10, 12)
    small = work/'direct.kru'
    small.write_text('pub fn main()->i32 {assert_equal(6*7,42);ret 0}\n')
    run([cli, 'fast-build', small, work/'nohost'], env=dict(os.environ, PATH='/nonexistent'))
    run([work/'nohost'])
    run([cli, 'fast-build', small, work/'unfused'], env=dict(os.environ, KRU_FUSED='0'))
    run([work/'unfused'])
    # Repair and tamper probes run on a disposable copy of the fresh installation.
    # Keep the extracted bytes available for subsequent review and Working gates.
    repaired = work/'repair-root'
    shutil.copytree(root, repaired, ignore=shutil.ignore_patterns('build', '__pycache__'))
    (repaired/'compiler/prebuilt/kru-fused74.elf').unlink()
    run([repaired/'kru', 'fast-build', small, work/'repaired'])
    run([work/'repaired'])
    victim = repaired/'compiler/frontend/source37.bundle.hex'
    victim.write_bytes(victim.read_bytes()+b'\n')
    out = work/'preserved'
    out.write_bytes(b'preserved')
    run([repaired/'kru', 'fast-build', small, out], expected_success=False)
    assert out.read_bytes() == b'preserved'
    return dict(runtime_objects=len(names), runtime_object_names=names,
                loader_bytes=loader.stat().st_size, pack_bytes=pack.stat().st_size,
                smoke_sources={name: sha(path.read_bytes()) for name, path in inputs.items()})


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('archive', type=Path)
    ap.add_argument('--profile', choices=['working', 'daily'], required=True)
    a = ap.parse_args()
    destination = R/'build/fresh164'/a.profile
    if destination.exists():
        shutil.rmtree(destination)
    destination.mkdir(parents=True)
    logs = R/'build/r164-fresh-logs'
    logs.mkdir(parents=True, exist_ok=True)
    root, count = extract(a.archive, destination)
    rows = []

    def run(cmd, env=None, expected_success=True):
        cmd = [str(x) for x in cmd]
        start = time.monotonic()
        p = S.run(cmd, cwd=root, env=env, capture_output=True, timeout=180)
        log = logs/f'{a.profile}-{len(rows):03d}.log'
        log.write_bytes(p.stdout+p.stderr)
        rows.append(dict(command=cmd, exit=p.returncode, expected_success=expected_success,
                         seconds=time.monotonic()-start, log=log.name, log_sha256=sha(log.read_bytes())))
        assert (p.returncode == 0) == expected_success, (cmd, p.returncode, p.stderr[-3000:])
        return p.stdout

    gates = production(root, root/'build/fresh-qualification', run)
    if a.profile == 'working':
        for cmd in [['python3', 'tools/development/rebuild_stages.py'],
                    ['bash', 'tests/unified37/no_host_tools.sh'],
                    ['bash', 'examples/showcase/run.sh'],
                    ['python3', 'tests/r163/modules.py'],
                    ['python3', 'tests/pack164/test_pack.py']]:
            run(cmd)
    result = dict(status='PASS', profile=a.profile, archive=a.archive.name,
                  sha256=sha(a.archive.read_bytes()), manifest_files=count, commands=rows,
                  production=gates,
                  scope='Fresh CRC/SHA256/full manifest/mode verification; extracted-only native bootstrap, all15 runtime objects and aliases, complex/number source build/object/typed modes, original all67 source and authenticated pack execute/emit, numeric41/numeric, direct no-host, unfused, repair and fail-atomic tamper controls. Working also reproduces five stage ledgers, runs no-host/showcase/module gates and current R164 pack regression. Full regression and numerical/ABI oracle suites run separately; no benchmark claims.')
    evidence = R/'docs/evidence/r164'/f'fresh-{a.profile}.json'
    evidence.parent.mkdir(parents=True, exist_ok=True)
    evidence.write_text(json.dumps(result, indent=2)+'\n')
    print(json.dumps(dict(status='PASS', profile=a.profile, manifest_files=count, commands=len(rows))))


if __name__ == '__main__':
    main()
