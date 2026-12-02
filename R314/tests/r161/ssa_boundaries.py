#!/usr/bin/env python3
"""Exercise actual wire boundaries, receipt corruption and output atomicity."""
from pathlib import Path
import argparse
import hashlib
import json
import random
import struct

from ssa_capacity import ROOT, composed, hir161, invoke, rec, require_bad, require_ok


def jump_body(count, value=37):
    return [rec(7, imm=i + 1) for i in range(count - 2)] + [rec(1, 0, imm=value), rec(6, 0)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--stage', type=Path, default=ROOT / 'build/r161-ssa/ssa37.elf')
    ap.add_argument('--onepass', type=Path)
    ap.add_argument('--evidence', type=Path, default=ROOT / 'evidence/r161/ssa_boundaries.json')
    args = ap.parse_args()
    stage = args.stage
    maps = [bytes([1, 1] + [0] * 254)] * 256
    bodies = [[rec(1, 0, imm=i), rec(6, 0)] for i in range(256)]
    bodies[0] = [rec(5, 0, 255), rec(6, 0)]
    raw = hir161(bodies, maps=maps)
    packet = require_ok(stage, raw, '256 declarations')
    machine = require_ok(stage, packet, 'callee255 replay')
    assert machine[16 + 8 * 256 + 2] == 255
    assert struct.unpack_from('<II', machine, 8) == (256, 512)
    # Both inclusive per-function and global record boundaries, with real CFGs.
    bodies = [jump_body(511)] * 128 + [jump_body(127)]
    raw_max = hir161(bodies, maps=[maps[0]] * 129)
    packet_max = require_ok(stage, raw_max, '65535 HIR records')
    machine_max = require_ok(stage, packet_max, '65535 Machine records')
    assert struct.unpack_from('<II', machine_max, 8) == (129, 65535)
    assert struct.unpack_from('<HHI', machine_max, 16 + 128 * 8) == (65408, 127, 0)
    if args.onepass:
        assert require_ok(args.onepass, raw_max, 'onepass inclusive max') == machine_max
    require_bad(stage, hir161([jump_body(512)], maps=[maps[0]]), '512 HIR records in a body')
    bad = bytearray(raw_max)
    struct.pack_into('<I', bad, 12, 65536)
    require_bad(stage, bad, '65536 global HIR records')
    # A valid HIR receipt may exceed the separate local Machine expansion bound.
    local = ([rec(7, imm=i + 1) for i in range(508)]
             + [rec(1, 1), rec(5, 2, 0, 0, 1), rec(6, 2)])
    raw_local_over = hir161([local], [1], [bytes([1, 1, 1] + [0] * 253)])
    packet_local_over = require_ok(stage, raw_local_over, '511 HIR with call expansion')
    require_bad(stage, packet_local_over, '512 Machine records in a body')
    if args.onepass:
        require_bad(args.onepass, raw_local_over, 'onepass local Machine expansion')
    # Each body fits; aggregate staging crosses the u16 Machine wire bound late.
    call_body = ([rec(7, imm=i + 1) for i in range(309)]
                 + [rec(1, i, imm=i) for i in range(16)]
                 + [rec(5, 16, 1, 0, 16), rec(6, 16)])
    raw_global_over = hir161([call_body] * 200, [0, 16] + [0] * 198,
                             [bytes([1] * 17 + [0] * 239)] * 200)
    packet_global_over = require_ok(stage, raw_global_over, '65400 HIR records before staging')
    require_bad(stage, packet_global_over, 'global Machine staging exceeds65535')
    if args.onepass:
        require_bad(args.onepass, raw_global_over, 'onepass global Machine expansion')
    raw = composed()
    packet = require_ok(stage, raw, 'mutation control')
    rng = random.Random(161)
    for i in range(192):
        bad = bytearray(packet)
        offset = rng.randrange(len(bad))
        bad[offset] ^= 1 << rng.randrange(8)
        require_bad(stage, bad, f'receipt mutation {i} at {offset}')
    accepted_hir = 0
    for i in range(192):
        bad = bytearray(raw)
        offset = rng.randrange(len(bad))
        bad[offset] ^= 1 << rng.randrange(8)
        p = invoke(stage, bad)
        assert p.returncode in (0, 1), ('HIR mutation crashed', i, offset, p.returncode)
        assert not p.returncode or not p.stdout, ('partial HIR mutation output', i, offset)
        accepted_hir += p.returncode == 0
    # Fixed-length receipts with hostile sizes must reject without dereference.
    for offset in (8, 12, 16, 20, 24, 28):
        for value in (0, 0xffffffff):
            if struct.unpack_from('<I', packet, offset)[0] == value:
                continue
            bad = bytearray(packet)
            struct.pack_into('<I', bad, offset, value)
            require_bad(stage, bad, f'envelope field {offset}={value}')
    result = {
        'stage_sha256': hashlib.sha256(stage.read_bytes()).hexdigest(),
        'inclusive_functions': 256,
        'late_callee': 255,
        'inclusive_global_hir_and_machine_records': 65535,
        'inclusive_per_function_hir_and_machine_records': 511,
        'max_machine_bytes': len(machine_max),
        'max_receipt_bytes': len(packet_max),
        'receipt_single_bit_mutations_rejected': 192,
        'hir_mutations_no_crash_or_partial_rejection': 192,
        'hir_mutations_accepted_as_valid': accepted_hir,
        'local_and_global_machine_expansion_rejected_atomically': True,
        'onepass_parity_and_rejections_checked': bool(args.onepass),
        'scope': 'native boundary tests; Python only generates packets and checks results; no production dependency',
    }
    args.evidence.parent.mkdir(parents=True, exist_ok=True)
    args.evidence.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, sort_keys=True))


if __name__ == '__main__':
    main()
