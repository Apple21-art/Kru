#!/usr/bin/env python3
"""Qualify fresh Working/Daily ZIPs using extracted production files only."""
from pathlib import Path, PurePosixPath
from zipfile import ZipFile
import argparse, hashlib, importlib.util, json, os, shutil, stat, struct, subprocess as S, time

R = Path(__file__).resolve().parents[2]
RELEASE = (R/'VERSION').read_text().strip()
ARCHIVE_ROOT = f'Kru-{RELEASE}'
EVIDENCE = R/'docs/evidence'/RELEASE.lower()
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


def _member(name):
    p = PurePosixPath(name)
    if (not p.parts or p.is_absolute() or '..' in p.parts or '\\' in name
            or p.as_posix() != name):
        raise ValueError('unsafe manifest path: '+name)
    return p


def extract(archive, destination):
    """Reject unsafe/duplicate entries; check complete hashes and Unix modes."""
    destination = Path(destination)
    if destination.is_symlink() or (destination.exists() and any(destination.iterdir())):
        raise ValueError('extraction destination must be empty and nonsymlink')
    destination.mkdir(parents=True, exist_ok=True)
    with ZipFile(archive) as z:
        if z.testzip() is not None:
            raise ValueError('archive CRC failure')
        seen = set()
        for i in z.infolist():
            name = i.filename.rstrip('/')
            p = _member(name); mode = i.external_attr >> 16
            if p.parts[0] != ARCHIVE_ROOT or name in seen:
                raise ValueError('unsafe or duplicate archive path: '+i.filename)
            seen.add(name)
            if not (stat.S_ISDIR(mode) if i.is_dir() else stat.S_ISREG(mode)):
                raise ValueError('unsafe archive mode: '+i.filename)
            out = destination.joinpath(*p.parts)
            if i.is_dir():
                out.mkdir(exist_ok=True, parents=True)
            else:
                out.parent.mkdir(exist_ok=True, parents=True)
                out.write_bytes(z.read(i))
            out.chmod(stat.S_IMODE(mode))
            if stat.S_IMODE(out.stat().st_mode) != stat.S_IMODE(mode):
                raise ValueError('archive mode mismatch: '+i.filename)
    root = destination/ARCHIVE_ROOT
    covered = set()
    for line in (root/'SHA256SUMS').read_text().splitlines():
        h, name = line.split(None, 1); _member(name)
        if (len(h) != 64 or any(c not in '0123456789abcdef' for c in h)
                or name in covered or name == 'SHA256SUMS'):
            raise ValueError('invalid manifest member: '+name)
        if sha((root/name).read_bytes()) != h:
            raise ValueError('manifest hash mismatch: '+name)
        covered.add(name)
    actual = {p.relative_to(root).as_posix() for p in root.rglob('*') if p.is_file()}
    if covered != actual-{'SHA256SUMS'}:
        raise ValueError('incomplete archive manifest')
    metadata = 'DEPLOYMENT.json' if (root/'DEPLOYMENT.json').exists() else 'KIT.json'
    for name in [metadata, 'SHA256SUMS']+(['README.txt'] if metadata == 'DEPLOYMENT.json' else []):
        if stat.S_IMODE((root/name).stat().st_mode) != 0o644:
            raise ValueError('archive metadata mode mismatch: '+name)
    m = json.loads((root/metadata).read_text())
    names = set()
    if m['release'] != RELEASE:
        raise ValueError('wrong archive release')
    for row in m['files']:
        name = row['path']; _member(name); p = root/name
        if (name in names or p.stat().st_size != row['bytes']
                or stat.S_IMODE(p.stat().st_mode) != row['mode']
                or sha(p.read_bytes()) != row['sha256']):
            raise ValueError('inventory byte/mode mismatch: '+name)
        names.add(name)
    extra = {'README.txt', metadata} if metadata == 'DEPLOYMENT.json' else {metadata}
    if names != covered-extra or sum(row['bytes'] for row in m['files']) != m['content_bytes']:
        raise ValueError('incomplete archive byte/mode inventory')
    return root, len(covered)


def load_deploy():
    sp = importlib.util.spec_from_file_location('deploy165_native', Path(__file__).with_name('deploy165.py'))
    m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m)
    return m


class ObservedRunner:
    """Developer observer around actual native execution; no production wrapper."""
    def __init__(self, roots, work, logs, prefix='native'):
        self.roots = tuple(Path(root).resolve() for root in roots)
        self.work, self.logs, self.prefix = Path(work), Path(logs), prefix
        self.logs.mkdir(parents=True, exist_ok=True)
        self.tmp = self.work/'native-tmp'; self.tmp.mkdir(parents=True, exist_ok=True)
        sp = importlib.util.spec_from_file_location('exec_watch165', R/'tests/r165/exec_watch.py')
        self.watch = importlib.util.module_from_spec(sp); sp.loader.exec_module(self.watch)
        self.watch.observer()  # Compile the developer observer before clearing PATH.
        self.rows = []

    def __call__(self, cmd, env=None, expected_success=True, expected_denials=0):
        cmd = [str(x) for x in cmd]
        source_env = os.environ if env is None else env
        isolated = {k: v for k, v in source_env.items() if not k.startswith('KRU_')}
        if env is not None:
            isolated.update((key, env[key]) for key in ['KRU_FUSED', 'KRU_STAGE_FLOW', 'KRU_NATIVE_FILES'] if key in env)
        isolated.update(PATH='/nonexistent', TMPDIR=str(self.tmp))
        number = len(self.rows)
        report = self.logs/f'{self.prefix}-{number:03d}.exec.json'
        start = time.monotonic()
        p, observed = self.watch.run(cmd, report, roots=self.roots, env=isolated, timeout=180)
        log = self.logs/f'{self.prefix}-{number:03d}.log'; log.write_bytes(p.stdout+p.stderr)
        self.rows.append(dict(command=cmd, exit=p.returncode, expected_success=expected_success,
                              seconds=time.monotonic()-start, log=log.name, log_sha256=sha(log.read_bytes()),
                              exec_report=report.name, exec_report_sha256=sha(report.read_bytes()),
                              exec_events=observed.get('events'), denied=observed.get('denied')))
        assert observed.get('supported') and observed['denied'] == expected_denials, (cmd, observed)
        assert (p.returncode == 0) == expected_success, (cmd, p.returncode, p.stderr[-3000:])
        return p.stdout


def production(root, work, run):
    """Run installed native commands, image recovery and atomicity gates."""
    root, work = Path(root), Path(work)
    work.mkdir(parents=True, exist_ok=True)
    deploy = load_deploy(); manifest = deploy.inventory(root)
    names = {row['path'] for row in manifest['files']}
    assert manifest['production_execution'] == 'native-only' and manifest['shell_scripts'] == 0
    assert not any(name.endswith('.sh') or name.startswith('tools/') or 'modules163' in name or 'modules165' in name for name in names)
    if (root/'DEPLOYMENT.json').exists():
        actual = {p.relative_to(root).as_posix() for p in root.rglob('*') if p.is_file()}
        assert actual == names|{'README.txt', 'DEPLOYMENT.json', 'SHA256SUMS'}, 'unexpected Daily file'
    cli = root/'kru'
    run([cli, 'bootstrap']); run([cli, 'native-bootstrap'])
    registry = [line.split() for line in (root/'runtime/objects.tsv').read_text().splitlines()
                if line and not line.startswith('#')]
    runtime_names = run([cli, 'runtime', 'list']).decode().splitlines()
    assert runtime_names == [row[0] for row in registry] and 'science164' in runtime_names
    if RELEASE.startswith('R169'):
        assert {'kfp169', 'crypto169', 'cryptoaead169'} <= set(runtime_names)
    for name, image, bundle, ih, bh, oh in registry:
        assert sha((root/image).read_bytes()) == ih and sha((root/bundle).read_bytes()) == bh
        out, alias = work/(name+'.o'), work/(name+'.alias.o')
        run([cli, 'runtime', 'object', name, out]); run([cli, name+'-object', alias])
        assert out.read_bytes() == alias.read_bytes() and sha(out.read_bytes()) == oh, name
    alias = work/'numeric.alias.o'; run([cli, 'numeric-object', alias])
    assert alias.read_bytes() == (work/'numeric42.o').read_bytes()
    inputs = {}
    modes = ['fast-build', 'build', 'object', 'typed-hir', 'typed-ssa', 'typed-fnir', 'typed-machine']
    for name, source in SMOKE.items():
        path = work/(name+'.kru'); path.write_text(source); inputs[name] = path
        for mode in modes:
            out = work/(name+'-'+mode); run([cli, mode, path, out])
            if mode in ['fast-build', 'build']:
                run([out])
    provider = root/'runtime/pack164/provider.kru'; out = work/'all67'
    run([cli, 'fast-build', provider, out]); run([out])
    loader, pack = root/'runtime/pack164/loader.elf', root/'runtime/pack164/math164.kpack'
    magic, version, stencils, leaves, entry = struct.unpack_from('<8s4I', pack.read_bytes())
    expected_stencils = json.loads((R/'runtime/pack164/catalog.json').read_text())['function_count']
    assert (magic, version, stencils, entry) == (b'KRUPK164', 3, expected_stencils, 1)
    pack_hashes = dict((name, digest) for digest, name in
                       (line.split() for line in (root/'runtime/pack164/SHA256SUMS').read_text().splitlines()))
    assert set(pack_hashes) == {'loader.elf', 'math164.kpack'}
    assert sha(loader.read_bytes()) == pack_hashes['loader.elf'] and sha(pack.read_bytes()) == pack_hashes['math164.kpack']
    selector = 'main' if (pack.parent/'CATALOG-ID').is_file() else '1'
    assert run([loader, pack, selector]) == bytes(8)
    emitted = run([loader, '--emit', pack, selector]); out = work/'all67-emitted'
    out.write_bytes(emitted); out.chmod(0o755); run([out])
    va, vb = work/'a.bin', work/'b.bin'
    va.write_bytes(struct.pack('<4d', 1, 2, 3, 4)); vb.write_bytes(struct.pack('<4d', 5, 6, 7, 8))
    for command in ['numeric41', 'numeric']:
        out = work/(command+'.bin'); run([cli, command, 'f64-add', va, vb, out])
        assert out.read_bytes() == struct.pack('<4d', 6, 8, 10, 12)
    small = work/'direct.kru'; small.write_text('pub fn main()->i32 {assert_equal(6*7,42);ret 0}\n')
    execution_modes = [{}, {'KRU_FUSED': '0'}, {'KRU_STAGE_FLOW': 'files'}, {'KRU_NATIVE_FILES': '1'}]
    for i, overrides in enumerate(execution_modes):
        out = work/('direct-native-'+str(i)); run([cli, 'fast-build', small, out], env=dict(os.environ, **overrides)); run([out])
    for command in ['check', 'fast-run', 'run']:
        run([cli, command, small])
    # Recovery runs on a disposable installation with the complete native profile.
    repaired = work/'repair-root'; shutil.copytree(root, repaired, ignore=shutil.ignore_patterns('build', '__pycache__'))
    image_rows = [row for row in manifest['files'] if row['path'] in deploy.REQUIRED_IMAGES]
    for row in image_rows:
        (repaired/row['path']).unlink()
    run([repaired/'kru', 'bootstrap'])
    for row in image_rows:
        image = repaired/row['path']
        assert sha(image.read_bytes()) == row['sha256'] and stat.S_IMODE(image.stat().st_mode) == row['mode'], row['path']
    run([repaired/'kru', 'fast-build', inputs['complex164'], work/'repaired-imports']); run([work/'repaired-imports'])
    for row in image_rows:
        (repaired/'build/bootstrap'/Path(row['path']).name).write_bytes(b'corrupt cache')
    run([repaired/'kru', 'bootstrap'])
    for row in image_rows:
        cached = repaired/'build/bootstrap'/Path(row['path']).name
        assert sha(cached.read_bytes()) == row['sha256'] and stat.S_IMODE(cached.stat().st_mode) == row['mode'], row['path']
    resolver = repaired/'compiler/prebuilt/kru-resolver165.elf'
    source_bundle = repaired/'compiler/frontend/source37.bundle.hex'
    raw_witness = repaired/'compiler/native_driver/support_images/resolver.part0.hex'
    controls = []
    for control, victim in [('corrupt-resolver', resolver), ('symlink-resolver', resolver),
                            ('corrupt-source-bundle', source_bundle), ('corrupt-resolver-witness', raw_witness)]:
        good, mode = victim.read_bytes(), stat.S_IMODE(victim.stat().st_mode)
        victim.unlink()
        if control == 'symlink-resolver':
            victim.symlink_to(root/'compiler/prebuilt/kru-resolver165.elf')
        else:
            victim.write_bytes(good+b'!'); victim.chmod(mode)
        for output_mode in ['fast-build', 'object', 'typed-machine']:
            out = work/('preserved-'+output_mode); out.write_bytes(b'preserved')
            run([repaired/'kru', output_mode, inputs['complex164'], out], expected_success=False)
            assert out.read_bytes() == b'preserved', (control, output_mode)
            controls.append(dict(control=control, mode=output_mode, output_preserved=True))
        victim.unlink(); victim.write_bytes(good); victim.chmod(mode)
    return dict(production_execution='native-only', shell_scripts=0, production_files=len(names),
                runtime_objects=len(runtime_names), runtime_object_names=runtime_names,
                loader_bytes=loader.stat().st_size, pack_bytes=pack.stat().st_size, pack_stencils=stencils,
                loader_sha256=sha(loader.read_bytes()), pack_sha256=sha(pack.read_bytes()),
                image_repairs=dict(release_images=len(image_rows), corrupt_cache_images=len(image_rows),
                                   repaired_paths=[row['path'] for row in image_rows]),
                tamper_controls=controls, source_execution_modes=execution_modes,
                smoke_sources={name: sha(path.read_bytes()) for name, path in inputs.items()})


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('archive', type=Path)
    ap.add_argument('--profile', choices=['working', 'daily'], required=True)
    ap.add_argument('--reproduce-ledgers', action='store_true',
                    help='also reproduce all five compiler stage ledgers (Working only)')
    a = ap.parse_args()
    if a.reproduce_ledgers and a.profile != 'working':
        ap.error('--reproduce-ledgers requires --profile working')
    destination = R/'build'/f'fresh-{RELEASE}'/a.profile
    if destination.exists():
        shutil.rmtree(destination)
    destination.mkdir(parents=True)
    logs = EVIDENCE/('fresh-'+a.profile+'-exec')
    logs.mkdir(parents=True, exist_ok=True)
    root, count = extract(a.archive, destination)
    run = ObservedRunner((root,), root/'build/fresh-qualification', logs, a.profile)
    gates = production(root, root/'build/fresh-qualification', run)
    showcase = []
    if a.profile == 'working':
        programs = sorted((root/'examples/showcase').glob('*.kru'))
        programs += [root/'examples/showcase/06_local_library/main.kru']
        for i, source in enumerate(programs):
            out = root/'build/fresh-qualification'/('showcase-'+str(i))
            run([root/'kru', 'fast-build', source, out]); run([out])
            showcase.append(source.relative_to(root).as_posix())
        if a.reproduce_ledgers:
            # The separate developer ledger reproducer intentionally needs as/ld.
            p = S.run(['python3', 'tools/development/rebuild_stages.py'], cwd=root,
                      capture_output=True, timeout=180)
            (logs/'working-developer-ledgers.log').write_bytes(p.stdout+p.stderr)
            assert p.returncode == 0, p.stderr[-3000:]
    result = dict(status='PASS', profile=a.profile, archive=a.archive.name,
                  sha256=sha(a.archive.read_bytes()), manifest_files=count, commands=run.rows,
                  production=gates, release=RELEASE, ledgers_reproduced=a.reproduce_ledgers, showcase_sources=showcase,
                  production_exec_events=sum(row['exec_events'] for row in run.rows),
                  production_exec_denials=sum(row['denied'] for row in run.rows),
                  scope='Fresh CRC/SHA256/full byte/mode manifests; zero shell files in Daily, native source imports/build/object/IR modes, R0/R2 fixed-point bootstrap, repair of every shipped image and corrupt cache, all registered runtime objects and aliases, numeric paths, current all67 source/pack execute/emit, fail-atomic resolver/source witness controls. Every production command runs with PATH=/nonexistent under an independent ELF-only exec observer; no host executable or shell is permitted. Working compiles showcase sources through the same native contract. Optional five-stage ledger reproduction is a separate developer-only action. Numerical/ABI regressions and benchmarks are separate.')
    evidence = EVIDENCE/f'fresh-{a.profile}.json'
    evidence.parent.mkdir(parents=True, exist_ok=True)
    evidence.write_text(json.dumps(result, indent=2)+'\n')
    print(json.dumps(dict(status='PASS', release=RELEASE, profile=a.profile, manifest_files=count, commands=len(run.rows))))


if __name__ == '__main__':
    main()
