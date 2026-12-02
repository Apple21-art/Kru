#!/usr/bin/env python3
"""Development-only measurements of the native R161 backend candidates."""
from argparse import ArgumentParser, Namespace
import hashlib
import json
import os
from pathlib import Path
import statistics
import subprocess
import time

import backend_capacity as fixtures

ROOT = Path(__file__).resolve().parents[2]
parser = ArgumentParser()
parser.add_argument('--previous', type=Path,
                    default=ROOT.parent/'Kru-R159/compiler/prebuilt/kru-machine37.elf',
                    help='immutable verified R160 Machine stage')
OPTIONS = parser.parse_args()
if not OPTIONS.previous.is_file():
    parser.error('provide --previous pointing to the verified R160 Machine stage')
OUT = ROOT/'build/r161-backend/measure'
OUT.mkdir(parents=True, exist_ok=True)
fixtures.OPTIONS = Namespace(baseline=False)


def constants(nodes, magic=b'KRMAC161'):
    bodies = []
    remaining = nodes
    while remaining:
        count = min(511, remaining)
        if remaining-count == 1:
            count -= 1
        bodies += [[fixtures.record(1, immediate=42)]*(count-1)+[fixtures.record(6)]]
        remaining -= count
    return fixtures.packet(bodies, magic=magic), len(bodies)


def measure(label, blob, functions, nodes, baseline=False):
    source = OUT/(label+'.machine')
    source.write_bytes(blob)
    executable = (OPTIONS.previous if baseline else
                  ROOT/'build/r161-backend/machine37.elf')
    image = OUT/(label+'.elf')
    diagnostic = OUT/(label+'.stderr')
    samples = []
    rss = []
    for _ in range(5):
        with source.open('rb') as stdin, image.open('wb') as stdout, diagnostic.open('wb') as stderr:
            start = time.perf_counter_ns()
            # The native launcher forks only after replacing Python's address
            # space. Its child's wait4 maximum therefore excludes fixture RAM.
            launcher = str(ROOT/'build/r161-backend/backend_rusage')
            pid = os.posix_spawn(launcher, [launcher,str(executable)], os.environ,
                                 file_actions=[(os.POSIX_SPAWN_DUP2, stdin.fileno(), 0),
                                               (os.POSIX_SPAWN_DUP2, stdout.fileno(), 1),
                                               (os.POSIX_SPAWN_DUP2, stderr.fileno(), 2)])
            _, status = os.waitpid(pid, 0)
            samples.append((time.perf_counter_ns()-start)/1_000_000)
        assert os.waitstatus_to_exitcode(status) == 0, (label, status, diagnostic.read_bytes())
        rss.append(int(diagnostic.read_text()))
    image.chmod(0o700)
    run = subprocess.run([str(image)], capture_output=True, timeout=10)
    assert run.returncode == 42, (label, run.returncode, run.stderr)
    p = 2*nodes+functions+16
    return dict(label=label, functions=functions, records=nodes,
                input_bytes=len(blob), generated_elf_bytes=image.stat().st_size,
                generated_sha256=hashlib.sha256(image.read_bytes()).hexdigest(),
                elapsed_ms_samples=samples, elapsed_ms_median=statistics.median(samples),
                maxrss_kib_samples=rss, maxrss_kib_max=max(rss),
                table_mapping_bytes=0 if baseline or blob[:8]!=b'KRMAC161' else
                    (102*nodes+9*p+5*functions+15)&~15,
                output_mapping_bytes=0 if baseline or blob[:8]!=b'KRMAC161' else
                    256*nodes+512*functions+1024)


rows = []
for nodes in (2, 511):
    blob, functions = constants(nodes, b'KRMACH62')
    before = measure(f'legacy-{nodes}-baseline', blob, functions, nodes, True)
    after = measure(f'legacy-{nodes}-candidate', blob, functions, nodes)
    assert before['generated_sha256'] == after['generated_sha256']
    rows += [before, after]
for nodes in (2, 512, 4096, 16384, 65535):
    blob, functions = constants(nodes)
    rows.append(measure(f'large-{nodes}', blob, functions, nodes))
for functions in (3, 16, 64, 128):
    helper = [fixtures.record(17, 2, 0, 1)]*510+[fixtures.record(6, 2)]
    blob = fixtures.packet([fixtures.constant()]+[helper]*(functions-1),
                           arguments=[0]+[2]*(functions-1),
                           types=[{0:1}]+[{0:1,1:1,2:1}]*(functions-1))
    nodes = 2+511*(functions-1)
    rows.append(measure(f'dense-guards-{functions}', blob, functions, nodes))

result = dict(status='PASS', samples_per_case=5, rows=rows,
              methodology='Five sequential warm filesystem samples; tiny native fork/exec/wait4 '
                          'launcher excludes Python fixture RSS. Elapsed includes launcher and '
                          'process creation. Each image executes42.',
              caveats='Zero KiB for short static processes is kernel rusage sampling granularity, '
                      'not zero allocation. Constant fixtures remove dead code; dense fixtures emit '
                      'two checked-division panic relocations per helper instruction. No speed/RAM '
                      'improvement is inferred from these samples.',
              compiler_elf_bytes={name:(ROOT/'build/r161-backend'/name).stat().st_size
                                  for name in ('machine37.elf','elf-object34.elf','elf-link37.elf')},
              baseline_machine_sha256=hashlib.sha256(OPTIONS.previous.read_bytes()).hexdigest(),
              candidate_machine_sha256=hashlib.sha256((ROOT/'build/r161-backend/machine37.elf').read_bytes()).hexdigest())
(ROOT/'evidence/r161/backend_measurements.json').write_text(json.dumps(result, indent=2)+'\n')
for row in rows:
    print(f"{row['label']}: F={row['functions']} N={row['records']} "
          f"ELF={row['generated_elf_bytes']} median={row['elapsed_ms_median']:.3f}ms "
          f"maxRSS={row['maxrss_kib_max']}KiB")
