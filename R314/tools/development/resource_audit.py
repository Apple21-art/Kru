#!/usr/bin/env python3
"""R87 reproducible compiler footprint and fresh-process (warm-cache) audit.

This is independent development tooling. It never participates in Kru builds.
Uses GNU /usr/bin/time child rusage, avoiding fork-inherited RSS artifacts.
Not aggregate RAM for multiple simultaneous processes or a cold-page-cache trial.
"""
from __future__ import annotations
import argparse, hashlib, json, os, platform, shutil, statistics, struct, subprocess, tempfile, time
from pathlib import Path

def elf_load_segments(path: Path):
    data = path.read_bytes()
    if len(data) < 64 or data[:6] != b'\x7fELF\x02\x01':
        return []
    offset, = struct.unpack_from('<Q', data, 32)
    entry_size, count = struct.unpack_from('<HH', data, 54)
    if count > 128 or entry_size < 56 or offset + count * entry_size > len(data):
        return []
    segments = []
    for i in range(count):
        tag, flags, file_off, addr, _, file_bytes, mem_bytes, align = struct.unpack_from(
            '<IIQQQQQQ', data, offset + i * entry_size)
        if tag == 1:
            segments.append({'file_bytes': file_bytes, 'mapped_virtual_bytes': mem_bytes,
                             'flags': flags})
    return segments

def run_wait4(argv):
    # Linux wait4() from a Python process can report *inherited* parent RSS as
    # the child's high-water mark, even after execve. GNU time execs the target
    # and records its own kernel rusage without importing Python's heap.
    gnu_time = '/usr/bin/time' if Path('/usr/bin/time').is_file() else shutil.which('time')
    if not gnu_time:
        raise RuntimeError('GNU /usr/bin/time required for accurate RSS audit')
    with tempfile.TemporaryFile() as errors, tempfile.NamedTemporaryFile() as report:
        started = time.perf_counter_ns()
        proc = subprocess.run([gnu_time,'-f','%M %R %F','-o',report.name,*argv],
                              stdout=subprocess.DEVNULL, stderr=errors)
        elapsed = (time.perf_counter_ns() - started) / 1_000_000
        if proc.returncode:
            errors.seek(0)
            raise RuntimeError(f'{argv[0]} failed: exit={proc.returncode}: {errors.read(3000)!r}')
        report.seek(0)
        rss, minor, major = map(int, report.read().decode().strip().split())
    return {'elapsed_ms': round(elapsed, 5), 'max_rss_kib': rss,
            'minor_faults': minor, 'major_faults': major}

def run(root: Path, fixture: Path, modes, trials, max_core_bytes=None,
        max_rss_kib=None, max_output_bytes=None, max_compile_ms=None):
    root = root.resolve()
    fixture = fixture.resolve()
    if not (root/'kru').is_file() or not fixture.is_file():
        raise FileNotFoundError('missing kru compiler or input fixture')
    core = sorted(f for f in root.rglob('*') if f.is_file() and f.name not in ('README.txt', 'MANIFEST.json'))
    installed_bytes = sum(p.stat().st_size for p in core)
    if max_core_bytes is not None and installed_bytes > max_core_bytes:
        raise ValueError(f'installed core size {installed_bytes} > {max_core_bytes}')
    result = {
        'schema': 'kru-resource-audit-v1',
        'host': {'architecture': platform.machine(), 'os': platform.system(),
                 'kernel': platform.release(), 'python_verification_only': True},
        'compiler_install_bytes': installed_bytes,
        'core_file_count': len(core),
        'compiler_cli_bytes': (root/'kru').stat().st_size,
        'fused_elf_load_segments': elf_load_segments(root/'compiler/prebuilt/kru-fused74.elf'),
        'fixture': fixture.name, 'trials': trials,
        'measurements': {},
        'notes': [
            'Process-per-trial launch with OS page cache potentially warm, NOT cold disk cache',
            'GNU time measures compiler process peak RSS (not Python fork-inherited RSS)',
            'Virtual ELF BSS address reservation is not equivalent to physical RSS',
            'No measurement of whole-system energy or GPU throughput',
        ],
    }
    with tempfile.TemporaryDirectory(prefix='kru-r87-audit-') as tmp:
        for mode in modes:
            records = []
            outputs = []
            for i in range(trials):
                output = Path(tmp) / f'{mode}-{i}.elf'
                cmd = [str(root/'kru'), mode, str(fixture), str(output)]
                record = run_wait4(cmd)
                record['output_bytes'] = output.stat().st_size
                record['output_sha256'] = hashlib.sha256(output.read_bytes()).hexdigest()
                # Native smoke fixture must succeed, validating the generated program.
                program = run_wait4([str(output)])
                record['program_rss_kib'] = program['max_rss_kib']
                if max_rss_kib is not None and record['max_rss_kib'] > max_rss_kib:
                    raise ValueError(f'{mode} compiler RSS {record["max_rss_kib"]} > {max_rss_kib} KiB')
                if max_output_bytes is not None and record['output_bytes'] > max_output_bytes:
                    raise ValueError(f'{mode} output {record["output_bytes"]} > {max_output_bytes} bytes')
                outputs.append(record['output_sha256'])
                records.append(record)
            if len(set(outputs)) != 1:
                raise ValueError(f'{mode} produced nondeterministic executable bytes')
            median_ms = statistics.median(x['elapsed_ms'] for x in records)
            if max_compile_ms is not None and median_ms > max_compile_ms:
                raise ValueError(f'{mode} median elapsed {median_ms:.4f} > {max_compile_ms} ms')
            result['measurements'][mode] = {
                'median_fresh_process_ms': median_ms,
                'min_fresh_process_ms': min(x['elapsed_ms'] for x in records),
                'max_fresh_process_ms': max(x['elapsed_ms'] for x in records),
                'max_compiler_rss_kib': max(x['max_rss_kib'] for x in records),
                'max_program_rss_kib': max(x['program_rss_kib'] for x in records),
                'output_bytes': records[0]['output_bytes'],
                'output_sha256': records[0]['output_sha256'],
                'trials': records,
            }
    return result

if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--root', type=Path, required=True)
    p.add_argument('--fixture', type=Path, required=True)
    p.add_argument('--mode', choices=('fast-build','build','both'), default='both')
    p.add_argument('--trials', type=int, default=7)
    p.add_argument('--max-core-bytes', type=int)
    p.add_argument('--max-rss-kib', type=int)
    p.add_argument('--max-output-bytes', type=int)
    p.add_argument('--max-compile-ms', type=float,
                   help='optional machine-specific median latency budget; noisy in CI')
    p.add_argument('--json', type=Path)
    a = p.parse_args()
    if not 1 <= a.trials <= 10000:
        p.error('--trials must be between 1 and 10000')
    output = run(a.root, a.fixture, ['fast-build','build'] if a.mode == 'both' else [a.mode],
                 a.trials, a.max_core_bytes, a.max_rss_kib, a.max_output_bytes, a.max_compile_ms)
    summary = {k: {q:v for q,v in m.items() if q != 'trials'} for k,m in output['measurements'].items()}
    print(json.dumps({'compiler_install_bytes': output['compiler_install_bytes'], 'measurements': summary}, indent=2))
    if a.json:
        a.json.parent.mkdir(parents=True, exist_ok=True)
        a.json.write_text(json.dumps(output, indent=2, sort_keys=True) + '\n')
