#!/usr/bin/env python3
"""Deterministic, shell-free native production installation for the current release."""
from pathlib import Path, PurePosixPath
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import argparse, hashlib, json, os, re, stat, tempfile

ROOT = Path(__file__).resolve().parents[2]
RELEASE = (ROOT/'VERSION').read_text().strip()
SUPPORT = 'compiler/native_driver/support165.json'
CLI_PINS = 'compiler/native_driver/native165.pins'
REQUIRED_IMAGES = {
    'compiler/bootstrap/seed/kru-seed.elf', 'compiler/bootstrap/image/kru-image.elf',
    'compiler/prebuilt/kru-source37.elf', 'compiler/prebuilt/kru-ssa37.elf',
    'compiler/prebuilt/kru-machine37.elf', 'compiler/prebuilt/kru-elf-object34.elf',
    'compiler/prebuilt/kru-elf-link37.elf', 'compiler/prebuilt/kru-fused74.elf',
    'compiler/prebuilt/kru-resolver165.elf',
    'runtime/prebuilt/kru-numeric41.elf', 'runtime/prebuilt/kru-numeric42.elf',
}
sha = lambda b: hashlib.sha256(b).hexdigest()
README = f'''Kru {RELEASE} native daily-use installation, Linux x86-64

Contains the native CLI, compiler and source resolver, source math libraries,
compiler/IR modes, object/link, numeric41/numeric streaming, runtime object
libraries, the authenticated math pack, and original R0/R2 repair witnesses.

 ./kru fast-build program.kru program
 ./kru build program.kru program
 ./kru bootstrap
 ./kru runtime list
 ./kru runtime object science164 science.o
 ./kru runtime object kfp169 kfp.o
 ./kru runtime object crypto169 hash.o
 runtime/pack164/loader.elf runtime/pack164/math164.kpack math::real160::bits::abs 13838435755002691584

Every production command, including source imports, bootstrap, image repair and
runtime object construction, runs through native Linux x86-64 executables.
Production needs no shell, coreutils, host compiler, Python, assembler, JIT,
daemon, GC or VM. Existing language/ABI limits still apply. The resolver and
loader are first-party native implementations; mathematical source is Kru.

This installation contains zero shell scripts. Historical shell implementations,
developer tools, tests, examples, benchmarks and implementation source are in the
Working Kit. Optional developer commands report that the Working Kit is required.

Installed bytes match the current {RELEASE} Working Kit and compiled pin tables. The
loader and pack retain the R164 protocol and path names, with current {RELEASE} code.
The JSON/TSV/plaintext pin files are non-executable inventories; production never
sources them as shell code. No compressed archive is parsed during compilation
or mathematical execution.

Authenticate the archive/CLI against a trusted external checksum/signature. The
local manifest records inventory and cannot establish publisher trust by itself.
Content bytes, filesystem block allocation and resident RAM are distinct measures.
'''


def safe_path(name):
    p = PurePosixPath(name)
    if (not p.parts or p.is_absolute() or '..' in p.parts or '\\' in name
            or p.as_posix() != name or any(x.startswith('.') for x in p.parts)
            or p.suffix in {'.sh', '.py', '.pyc', '.so'} or p.parts[0] == 'tools'
            or 'modules163' in name or 'modules165' in name):
        raise ValueError('non-production/unsafe path: '+name)
    return p


def regular(root, name):
    p = safe_path(name)
    if any(root.joinpath(*p.parts[:n]).is_symlink() for n in range(1, len(p.parts)+1)):
        raise ValueError('symlink in production path: '+name)
    target = root.joinpath(*p.parts)
    if not target.is_file():
        raise ValueError('missing production file: '+name)
    return target


def support_rows(root):
    data = json.loads(regular(root, SUPPORT).read_text())
    if data.get('format') != 'Kru-native-support165-v1':
        raise ValueError('unrecognized native support inventory')
    rows = {}
    for row in data['files']:
        name = row['path']; p = regular(root, name)
        if (name in rows or p.stat().st_size != row['bytes']
                or sha(p.read_bytes()) != row['sha256']
                or stat.S_IMODE(p.stat().st_mode) != row['mode']):
            raise ValueError('native support byte/mode pin mismatch: '+name)
        rows[name] = row
    if {n for n in rows if n.endswith('.elf')} != REQUIRED_IMAGES:
        raise ValueError('incomplete native support executable inventory')
    return rows


def cli_parts(root):
    pins = {}
    for line in regular(root, CLI_PINS).read_text().splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        m = re.fullmatch(r'(native75_(?:digest|part[0-9]+_digest))=([0-9a-f]{64})', line)
        if not m or m[1] in pins:
            raise ValueError('invalid native CLI pin metadata')
        pins[m[1]] = m[2]
    if sha(regular(root, 'kru').read_bytes()) != pins.pop('native75_digest', None):
        raise ValueError('native CLI pin mismatch')
    parts = sorted((root/'compiler/native_driver').glob('driver75.part*.hex'))
    expected = {'native75_part'+str(i)+'_digest' for i in range(len(parts))}
    if not parts or set(pins) != expected:
        raise ValueError('incomplete native CLI witness inventory')
    names = set()
    for i in range(len(parts)):
        name = f'compiler/native_driver/driver75.part{i}.hex'
        if sha(regular(root, name).read_bytes()) != pins[f'native75_part{i}_digest']:
            raise ValueError('native CLI witness pin mismatch: '+name)
        names.add(name)
    return names


def selected(root=ROOT):
    root = Path(root).resolve()
    paths = {'kru', 'VERSION', SUPPORT, CLI_PINS} | set(support_rows(root)) | cli_parts(root)
    for folder in ['stdlib', 'include']:
        paths.update(p.relative_to(root).as_posix() for p in (root/folder).rglob('*')
                     if p.is_file() and not any(x.startswith('.') for x in p.relative_to(root).parts))
    paths.update('runtime/pack164/'+n for n in
                 ['loader.elf', 'math164.kpack', 'FUNCTIONS.tsv', 'SHA256SUMS', 'provider.kru'])
    if (root/'runtime/pack164/CATALOG-ID').is_file():
        paths.add('runtime/pack164/CATALOG-ID')
    for name in paths:
        regular(root, name)
    return sorted(paths)


def inventory(root=ROOT):
    root = Path(root).resolve()
    if regular(root, 'VERSION').read_text().strip() != RELEASE:
        raise ValueError('wrong production release')
    paths = selected(root)
    members = set()
    for line in regular(root, 'runtime/pack164/SHA256SUMS').read_text().splitlines():
        h, name = line.split(None, 1)
        if name not in {'loader.elf', 'math164.kpack'} or name in members:
            raise ValueError('unexpected pack manifest member: '+name)
        members.add(name)
        if sha(regular(root, 'runtime/pack164/'+name).read_bytes()) != h:
            raise ValueError('pack pin mismatch: '+name)
    if members != {'loader.elf', 'math164.kpack'}:
        raise ValueError('incomplete pack manifest')
    rows = []
    for name in paths:
        p = regular(root, name); b = p.read_bytes(); mode = stat.S_IMODE(p.stat().st_mode)
        if b.startswith(b'#!') or (p.suffix == '.elf' or name == 'kru') and (not b.startswith(b'\x7fELF') or mode != 0o755):
            raise ValueError('non-native executable in production: '+name)
        rows.append(dict(path=name, bytes=len(b), sha256=sha(b), mode=mode))
    return dict(profile='daily-use-production', release=RELEASE,
                production_execution='native-only', shell_scripts=0,
                native_repair_images=len(REQUIRED_IMAGES),
                content_bytes=sum(row['bytes'] for row in rows), files=rows,
                developer_material='Working Kit')


def create(destination, archive, root=ROOT):
    destination, archive, root = Path(destination).resolve(), Path(archive).resolve(), Path(root).resolve()
    if destination.exists() or archive.exists():
        raise FileExistsError('destination/archive exists')
    m = inventory(root)
    payload = {row['path']: ((root/row['path']).read_bytes(), row['mode']) for row in m['files']}
    payload['README.txt'] = (README.encode(), 0o644)
    payload['DEPLOYMENT.json'] = ((json.dumps(m, indent=2)+'\n').encode(), 0o644)
    payload['SHA256SUMS'] = (''.join(sha(b)+'  '+name+'\n' for name, (b, mode) in sorted(payload.items())).encode(), 0o644)
    destination.parent.mkdir(parents=True, exist_ok=True); archive.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.deploy165-', dir=destination.parent) as td:
        staged_root = Path(td)/'root'; staged_root.mkdir()
        for name, (b, mode) in payload.items():
            p = staged_root/name; p.parent.mkdir(parents=True, exist_ok=True); p.write_bytes(b); p.chmod(mode)
        with tempfile.NamedTemporaryFile(prefix='.deploy165-', suffix='.zip', dir=archive.parent, delete=False) as f:
            staged_zip = Path(f.name)
        try:
            with ZipFile(staged_zip, 'w', compression=ZIP_DEFLATED, compresslevel=9) as z:
                for name, (b, mode) in sorted(payload.items()):
                    i = ZipInfo(f'Kru-{RELEASE}/'+name, (2026, 11, 10, 12, 0, 0))
                    i.create_system = 3; i.external_attr = (stat.S_IFREG|mode) << 16
                    z.writestr(i, b, compress_type=ZIP_DEFLATED, compresslevel=9)
            with ZipFile(staged_zip) as z:
                if z.testzip() is not None:
                    raise ValueError('archive CRC failure')
            os.rename(staged_root, destination); os.replace(staged_zip, archive)
        finally:
            staged_zip.unlink(missing_ok=True)
    return m


if __name__ == '__main__':
    ap = argparse.ArgumentParser(); ap.add_argument('--output', type=Path, required=True)
    ap.add_argument('--archive', type=Path, required=True); a = ap.parse_args()
    m = create(a.output, a.archive)
    print(json.dumps(dict(status='PASS', release=RELEASE, bytes=m['content_bytes'],
                         files=len(m['files']), shell_scripts=0, archive_bytes=a.archive.stat().st_size,
                         archive_sha256=sha(a.archive.read_bytes()))))
