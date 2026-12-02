#!/usr/bin/env python3
"""R6 Appendix R inventory + honest L0..L6 implementation witness ladder.

A passing fixture is ONE witness, never full feature verification. Explicit
"gap" fixtures track absent runtime features and are not conformance passes.
Python drives independent tests, NOT Kru's production compiler pipeline.
"""
from collections import Counter, defaultdict
from datetime import datetime, timezone
import argparse
import csv
import hashlib
import io
import json
import os
from pathlib import Path
import platform
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SPEC = ROOT/'docs/spec/KRU_CODEX_REVISED_6.txt'
MANIFEST = ROOT/'tests/conformance/cases.json'
INVENTORY = ROOT/'requirements/KRU_1_0_REQUIREMENTS.tsv'
PATTERN = re.compile(r'^- \*\*([A-Z]+\d+) \[(BLOCKER|SHOULD|NICE|DEFER)\]\*\* — (.*?) Status: `([^`]+)`; evidence: (.*)\.$', re.M)
COUNTS = {'BLOCKER':131, 'SHOULD':116, 'NICE':25, 'DEFER':31}


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def spec_inventory():
    spec = SPEC.read_text()
    marker = '## Appendix R —'
    if marker not in spec:
        raise RuntimeError('Codex Appendix R was not found; cannot establish conformance inventory')
    body = spec.split(marker, 1)[1]
    records = [dict(id=m[0], priority=m[1], description=m[2].strip(),
                    status=m[3], evidence=m[4]) for m in PATTERN.findall(body)]
    if len(records) != 303 or dict(Counter(x['priority'] for x in records)) != COUNTS:
        raise RuntimeError('Appendix R count/priority drift; require manual audit before proceeding')
    ids = [x['id'] for x in records]
    if len(set(ids)) != len(ids):
        raise RuntimeError('duplicate Codex requirement IDs')
    return records


def inventory_text(records):
    with io.StringIO(newline='') as stream:
        writer = csv.DictWriter(stream, fieldnames=['id','priority','description','status','evidence'], dialect='excel-tab', lineterminator='\n')
        writer.writeheader()
        writer.writerows(records)
        return stream.getvalue()


def run_one(case, work):
    source = ROOT/case['source']
    if source.is_symlink() or not source.is_file():
        raise RuntimeError(f"unavailable/symlink conformance source: {source}")
    if case['level'] not in {f'L{i}' for i in range(7)}:
        raise ValueError('unknown conformance level')
    if case['expect'] not in ('implemented','gap'):
        raise ValueError('unknown fixture class')
    exe = work / ('kru-' + case['id'])
    build = subprocess.run([str(ROOT/'kru'), 'build', str(source), str(exe)],
                           cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                           timeout=25)
    record = {'id':case['id'], 'level':case['level'], 'scope':case['expect'],
              'source':case['source'], 'source_digest':digest(source),
              'requirements':case.get('requirements', []), 'build_exit':build.returncode,
              'build_stderr':build.stderr.decode('utf-8','replace')[:400],
              'expected_exit':case['exit'], 'args':case['args']}
    if case['expect'] == 'gap':
        if build.returncode != 0:
            record['result'] = 'GAP_CONFIRMED_NOT_CONFORMANT'
        else:
            # Valid source acceptance alone does not imply correct feature behavior.
            record['result'] = 'GAP_CHANGED_REQUIRES_REVIEW'
            record['binary_digest'] = digest(exe)
        return record
    if build.returncode != 0:
        record['result'] = 'FAIL_COMPILATION'
        return record
    record['binary_digest'] = digest(exe)
    # Executable never prints in the supported subset unless it panics.
    execute = subprocess.run([str(exe), *case['args']], cwd=ROOT,
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)
    record['observed_exit'] = execute.returncode
    record['stdout'] = execute.stdout.decode('utf-8','replace')[:200]
    record['stderr'] = execute.stderr.decode('utf-8','replace')[:200]
    valid = execute.returncode == case['exit'] and execute.stdout == b''
    if case['exit'] == 101:
        valid = valid and execute.stderr.startswith(b'kru:')
    else:
        valid = valid and execute.stderr == b''
    record['result'] = 'PASS_WITNESS' if valid else 'FAIL_RUNTIME'
    return record



def markdown_report(inventory, evidence):
    """Describe witness scope without promoting smoke tests to compliance."""
    linked = defaultdict(list)
    for case in evidence['cases']:
        for requirement in case['requirements']:
            linked[requirement].append((case['id'], case['result']))
    successful = {key for key, tests in linked.items()
                  if any(status == 'PASS_WITNESS' for _, status in tests)}
    gaps = {key for key, tests in linked.items()
            if any(status.startswith('GAP_') for _, status in tests)}
    lines = [
        '# Kru R60.1 — Revised 6 conformance evidence',
        '',
        f"Codex SHA-256: `{evidence['codex_sha256']}`. Target: `{evidence['target']}`.",
        '',
        '**Scope:** A witness demonstrates an individual program worked, **not** that its',
        'associated requirement is complete. No BLOCKER is marked VERIFIED by this report.',
        f"The specification contains **{len(inventory)}** requirements: " +
        ', '.join(f"{evidence['counts'][key]} {key}" for key in ('BLOCKER', 'SHOULD', 'NICE', 'DEFER')) + '.',
        '',
        f"Passing fixture invocations: **{sum(c['result'] == 'PASS_WITNESS' for c in evidence['cases'])}**.",
        f"Explicit missing-feature probes: **{sum(c['result'] == 'GAP_CONFIRMED_NOT_CONFORMANT' for c in evidence['cases'])}**.",
        f"Requirement IDs with at least one successful fixture: **{len(successful)}**.",
        f"Requirement IDs linked to a known gap: **{len(gaps)}**. These sets can overlap.",
        '',
        '## L0–L6 witness ladder',
        '',
        '| Level | Passing witnesses | Known gaps | Failed / needs review |',
        '| --- | ---: | ---: | ---: |',
    ]
    for level in [f'L{i}' for i in range(7)]:
        counts = evidence['level_summary'].get(level, {})
        failed = sum(value for kind, value in counts.items()
                     if kind not in ('PASS_WITNESS', 'GAP_CONFIRMED_NOT_CONFORMANT'))
        lines.append(f"| {level} | {counts.get('PASS_WITNESS', 0)} | "
                     f"{counts.get('GAP_CONFIRMED_NOT_CONFORMANT', 0)} | {failed} |")
    lines.extend(['', '## Requirement-to-witness cross-reference', '',
                  'A blank row means no mapped source fixture, **not** a declared implementation failure.',
                  '', '| Requirement | Priority | Witnesses (not conformance proof) |',
                  '| --- | --- | --- |'])
    for requirement in inventory:
        refs = linked.get(requirement['id'], [])
        witness_text = '; '.join(f'`{name}`: {status}' for name, status in refs) if refs else '—'
        lines.append(f"| `{requirement['id']}` | {requirement['priority']} | {witness_text} |")
    lines.extend(['', '## Remaining release gates', '',
                  'This is a smoke-evidence ledger. For 1.0, each BLOCKER still needs a',
                  'positive and negative corpus, stress/boundary tests, and independent oracles',
                  'as required by the Codex release process. The current source compiler',
                  'still lacks general aggregate ABI, reference parameters, trait dispatch and runtime strings.',
                  ''])
    return '\n'.join(lines)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--json', type=Path, help='write machine-readable evidence JSON')
    p.add_argument('--markdown', type=Path, help='write human-readable requirement-to-witness matrix')
    p.add_argument('--export-inventory', action='store_true', help='write normalized inventory extracted from Codex Appendix R')
    p.add_argument('--inventory-only', action='store_true', help='read and validate Appendix R without native fixture execution')
    p.add_argument('--strict-gaps', action='store_true', help='fail if any formerly absent feature is now accepted for review')
    args = p.parse_args()
    try:
        inventory = spec_inventory()
        expected_inventory = inventory_text(inventory)
        if args.export_inventory:
            INVENTORY.parent.mkdir(exist_ok=True, parents=True)
            INVENTORY.write_text(expected_inventory)
        if not INVENTORY.exists() or INVENTORY.read_text() != expected_inventory:
            raise RuntimeError('machine-readable inventory missing/stale; regenerate with --export-inventory and review diff')
        requirements = {x['id'] for x in inventory}
        counts = Counter(x['priority'] for x in inventory)
        print('Codex R6 inventory: 303 requirements (' + ', '.join(f'{counts[t]} {t}' for t in COUNTS) + ')')
        if args.inventory_only:
            return 0
        manifest = json.loads(MANIFEST.read_text())
        assert manifest['schema'] == 1
        cases = manifest['cases']
        ids = [x['id'] for x in cases]
        if len(ids) != len(set(ids)):
            raise RuntimeError('duplicate fixture IDs')
        for case in cases:
            if not set(case['requirements']) <= requirements:
                raise RuntimeError(f"{case['id']}: unknown Appendix R requirement ID")
        evidence = {'schema':1,'scope':'Representative implementation witnesses and missing features; none of the 303 requirements auto-VERIFIED',
                    'timestamp_utc':datetime.now(timezone.utc).isoformat(),
                    'target':'linux-x86_64' if sys.platform=='linux' and platform.machine()=='x86_64' else platform.platform(),
                    'python':platform.python_version(),
                    'codex_sha256':digest(SPEC),
                    'inventory_sha256':digest(INVENTORY),
                    'compiler_sha256':{name:digest(ROOT/'build/bootstrap'/f'kru-{name}.elf') for name in ('source37','ssa37','machine37','elf-object34','elf-link37')},
                    'counts':dict(counts), 'cases':[]}
        with tempfile.TemporaryDirectory(prefix='kru-r6-conformance-') as td:
            for case in cases:
                record = run_one(case, Path(td))
                evidence['cases'].append(record)
                print(f"{record['level']} {record['id']:23} {record['result']}")
        levels=defaultdict(Counter)
        for record in evidence['cases']:
            levels[record['level']][record['result']]+=1
        evidence['level_summary']={k:dict(levels[k]) for k in sorted(levels)}
        failures=[x for x in evidence['cases'] if x['result'].startswith('FAIL') or
                  (args.strict_gaps and x['result']=='GAP_CHANGED_REQUIRES_REVIEW')]
        passed=sum(x['result']=='PASS_WITNESS' for x in evidence['cases'])
        gaps=sum(x['result']=='GAP_CONFIRMED_NOT_CONFORMANT' for x in evidence['cases'])
        print(f'{passed} implementation witnesses passed; {gaps} known missing-feature fixtures; {len(failures)} failures')
        print('No Appendix R BLOCKER has been declared VERIFIED by this smoke run.')
        if args.json:
            args.json.parent.mkdir(parents=True, exist_ok=True)
            args.json.write_text(json.dumps(evidence, indent=2, sort_keys=True)+'\n')
        if args.markdown:
            args.markdown.parent.mkdir(parents=True, exist_ok=True)
            args.markdown.write_text(markdown_report(inventory, evidence))
        return 1 if failures else 0
    except (AssertionError, OSError, RuntimeError, ValueError, subprocess.TimeoutExpired) as e:
        print(f'conformance ERROR: {e}', file=sys.stderr)
        return 1


if __name__=='__main__':
    sys.exit(main())
