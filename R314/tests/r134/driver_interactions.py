#!/usr/bin/env python3
"""Import fallback/output identity and numeric isolation regressions."""
from pathlib import Path
import argparse
import json
import os
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def output_alias(source, folder, kind):
    if kind == 'same':
        return str(source)
    if kind == 'dot':
        return str(folder) + '/./' + source.name
    output = folder / 'out'
    os.link(source, output)
    return str(output)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--root', type=Path, default=ROOT)
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    checks = 0
    failures = []
    with tempfile.TemporaryDirectory(prefix='kru-r134-interactions-') as td:
        work = Path(td)
        # Real imports take the legacy resolver before native output checking.
        # Exercise each explicit fallback setting and all three build modes.
        for setting, extra_env in (
            ('default', {}),
            ('unfused', {'KRU_FUSED': '0'}),
            ('files', {'KRU_STAGE_FLOW': 'files'}),
        ):
            for mode in ('fast-build', 'build', 'object'):
                for kind in ('same', 'dot', 'hardlink'):
                    folder = work / f'{setting}-{mode}-{kind}'
                    folder.mkdir()
                    (folder / 'libs').mkdir()
                    (folder / 'libs/local.kru').write_text(
                        'pub fn answer()->i32{ret 42}\n')
                    source = folder / 'case.kru'
                    source.write_text(
                        'use local;\npub fn main()->i32{ret local::answer()}\n')
                    prior = source.read_bytes()
                    output = output_alias(source, folder, kind)
                    proc = subprocess.run(
                        [args.root / 'kru', mode, source, output],
                        capture_output=True, timeout=10,
                        env=os.environ | extra_env)
                    if not (proc.returncode == 3 and not proc.stdout
                            and b'kru' in proc.stderr.lower()
                            and source.read_bytes() == prior
                            and Path(output).read_bytes() == prior):
                        failures.append({
                            'setting': setting, 'mode': mode, 'alias': kind,
                            'exit': proc.returncode,
                            'stderr': proc.stderr.decode(errors='replace'),
                        })
                    checks += 1
        # Numeric entry precedes source identity initialization. In-place
        # numeric publication stays valid; renaming a hardlink output must
        # preserve the original input's bytes.
        original = struct.pack('<ii', 1, 2)
        expected = struct.pack('<i', 3)
        for mode in ('numeric', 'numeric41'):
            for kind in ('same', 'dot', 'hardlink'):
                folder = work / f'{mode}-{kind}'
                folder.mkdir()
                source = folder / 'nums'
                source.write_bytes(original)
                output = output_alias(source, folder, kind)
                proc = subprocess.run(
                    [args.root / 'kru', mode, 'i32-sum', source, output],
                    capture_output=True, timeout=5,
                    env=os.environ | {'PATH': '/nonexistent'})
                okay = (proc.returncode == 0
                        and Path(output).read_bytes() == expected)
                if kind == 'hardlink':
                    okay = okay and source.read_bytes() == original
                if not okay:
                    failures.append({
                        'mode': mode, 'alias': kind, 'exit': proc.returncode,
                        'stderr': proc.stderr.decode(errors='replace'),
                    })
                checks += 1
    result = {'checks': checks, 'failures': failures,
              'scope': '27 real-import fallback/output aliases; '
                       '6 numeric/numeric41 in-place or hardlink outputs'}
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, indent=2))
    if failures:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
