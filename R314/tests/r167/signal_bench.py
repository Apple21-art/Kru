#!/usr/bin/env python3
"""Time native real full convolution on CPU 3 against a released Daily archive and FFTW."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import statistics
import subprocess
import tempfile
import time
import zipfile

ROOT = Path(__file__).resolve().parents[2]
RELEASE_SHA = '3b214e41717a490ba3e51077ad62641ff680643d959335902f1634eade0284a0'
BASE_OBJECT_SHA = '887522badd92954b02c49280b8365574b25fdb587122512ea6d191d7c8d0a649'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def extract_release(archive, target):
    if digest(archive) != RELEASE_SHA:
        raise ValueError('R166 Daily archive differs from the released comparison artifact')
    with zipfile.ZipFile(archive) as release:
        release.extractall(target)
    release = target/'Kru-R166'
    # zipfile does not preserve Unix modes. These are the native executable images.
    for image in [release/'kru', *release.rglob('*.elf')]:
        image.chmod(0o755)
    return release


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--r166-daily', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--object', type=Path, help='native R167 science160 ELF; defaults to pinned object hex')
    args = parser.parse_args()
    if os.sched_getaffinity(0) != {3}:
        parser.error('run with taskset -c 3')
    args.output.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix='signal-bench-') as tmp:
        tmp = Path(tmp)
        baseline = extract_release(args.r166_daily, tmp)
        old = tmp/'science166.o'
        subprocess.run([str(baseline/'kru'), 'runtime', 'object', 'science160', str(old)],
                       cwd=baseline, check=True, capture_output=True)
        if digest(old) != BASE_OBJECT_SHA:
            raise ValueError('R166 runtime object hash did not match the release')
        old_named = tmp/'science166-renamed.o'
        rename = ['--redefine-sym', 'kru_sci160_convolve=r166_convolve',
                  '--redefine-sym', 'kru_sci160_fft=r166_fft',
                  '--redefine-sym', 'kru_sci160_fft_twiddles=r166_fft_twiddles']
        subprocess.run(['objcopy', *rename, '--keep-global-symbol=r166_convolve',
                        '--keep-global-symbol=r166_fft', '--keep-global-symbol=r166_fft_twiddles',
                        str(old), str(old_named)], check=True)
        new = args.object or tmp/'science167.o'
        if args.object is None:
            new.write_bytes(bytes.fromhex((ROOT/'runtime/science160/libkru_science160.o.hex').read_text()))
        expected = json.loads((ROOT/'runtime/science160/manifest.json').read_text())['object_sha256']
        if digest(new) != expected:
            raise ValueError('R167 science160 object hash did not match the frozen manifest')
        run = tmp/'signal-bench'
        flags = ['-O2', '-std=c11', '-march=x86-64', '-mno-avx', '-mno-fma', '-ffp-contract=off',
                 '-Wall', '-Wextra', '-Werror']
        subprocess.run(['gcc', *flags, str(ROOT/'tests/r167/signal_bench.c'), str(new), str(old_named),
                        '-l:libfftw3.so.3', '-o', str(run)], check=True)
        raw = subprocess.check_output([str(run)], text=True)
        rows = [json.loads(line) for line in raw.splitlines()]
        fftw_lib = next(Path(line.split(' => ')[1].split(' (')[0])
                        for line in subprocess.check_output(['ldd', str(run)], text=True).splitlines()
                        if 'libfftw3.so.3 =>' in line)
        meta = dict(
            date_utc=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()),
            platform=platform.platform(), affinity=sorted(os.sched_getaffinity(0)), threads=1,
            cpu=next(line.split(':', 1)[1].strip() for line in Path('/proc/cpuinfo').read_text().splitlines()
                     if line.startswith('model name')),
            compiler=subprocess.check_output(['gcc', '--version'], text=True).splitlines()[0],
            objcopy=subprocess.check_output(['objcopy', '--version'], text=True).splitlines()[0],
            flags=flags, r166_daily_sha256=RELEASE_SHA, r166_science160_object_sha256=digest(old),
            r167_science160_object_sha256=digest(new), fftw_sha256=digest(fftw_lib), fftw_path=str(fftw_lib),
            fftw_version=rows[0]['fftw_version'],
            methodology='Single process, native C ABI calls and native repetition loops. Identical real full convolution data '
                        'and identical power-of-two padding for FFT methods. FFTW uses reusable FFTW_ESTIMATE r2c/c2r plans, '
                        'finite checks, out-of-place native transforms and no Kru plan checksum or runtime span validation. '
                        'FFTW plan measurements include warm plan creation, the kernel transform, and destroy. '
                        'All method buffers are allocated outside the timed batches. R166 complex uses its released '
                        'two complex FFT calls per application with a prepared kernel spectrum. Per batch calibration targets '
                        '7 ms. Method order rotates and reverses across trial groups. A/A repeats the identical R167 call.',
        )

    timing, summary = {}, []
    accuracy = [row for row in rows if row['kind'] == 'accuracy']
    for row in rows:
        if row['kind'] == 'timing':
            key = (row['an'], row['bn'], row['n'], row['seed'], row['trial'])
            timing.setdefault(key, {})[row['method']] = row['elapsed_ns']/row['repetitions']
    for shape in sorted({key[:3] for key in timing}):
        samples = [v for k, v in timing.items() if k[:3] == shape]
        methods = samples[0]
        paired = {}
        for peer in ('r166_direct', 'r166_complex_apply', 'fftw_apply', 'r167_apply_aa'):
            ratios = [sample[peer]/sample['r167_apply'] for sample in samples]
            paired[peer] = dict(median=statistics.median(ratios), minimum=min(ratios), maximum=max(ratios))
        summary.append(dict(an=shape[0], bn=shape[1], n=shape[2], observations=len(samples),
                            median_ns={m: statistics.median(s[m] for s in samples) for m in methods},
                            peer_over_r167_apply=paired,
                            maximum_scaled_error={m: max(r['max_scaled_error'] for r in accuracy
                                                         if (r['an'], r['bn'], r['n']) == shape and r['method'] == m)
                                                  for m in ('r167_apply', 'r166_complex_apply', 'fftw_apply')}))
    (args.output/'benchmark-raw.ndjson').write_text(raw)
    (args.output/'benchmark-metadata.json').write_text(json.dumps(meta, indent=2)+'\n')
    (args.output/'benchmark-summary.json').write_text(json.dumps(summary, indent=2)+'\n')
    for row in summary:
        print(json.dumps(row))


if __name__ == '__main__':
    main()
