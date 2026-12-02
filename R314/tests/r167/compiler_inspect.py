#!/usr/bin/env python3
"""Exercise the developer Machine IR inspector through its public CLI."""
import json
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
INSPECTOR = ROOT / 'tools/development/inspect_machine.py'
sys.path.insert(0, str(ROOT / 'tests/r161'))
from backend_capacity import packet, record


def legacy_fixture():
    bodies = [
        [record(1, immediate=1), record(1, dst=1, immediate=7),
         record(8, left=0, immediate=7), record(5, dst=2, left=1, right=1, immediate=1),
         record(15, dst=1, left=2, right=0), record(7, immediate=7),
         record(1, dst=3), record(6, dst=1)],
        [record(1, dst=1), record(8, left=0, immediate=12), record(16),
         record(7, immediate=9), record(6)],
    ]
    return packet(bodies, magic=b'KRMACH31', arguments=[0, 1])[:16 + 8 * 2 + 8 * 13]


class InspectMachine(unittest.TestCase):
    def inspect(self, raw, *options):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'input.machine'
            path.write_bytes(raw)
            return subprocess.run([sys.executable, INSPECTOR, path, *options],
                                  capture_output=True, text=True, timeout=10)

    def report(self, raw, *options):
        result = self.inspect(raw, *options)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_filtered_control_flow_and_live_registers(self):
        raw = legacy_fixture()
        native = subprocess.run([ROOT / 'compiler/prebuilt/kru-machine37.elf'],
                                input=raw, capture_output=True, timeout=10)
        self.assertEqual(native.returncode, 0, native.stderr)
        report = self.report(raw, '--function', '0', '--records')
        self.assertEqual((report['format'], report['function_count'], report['record_count']),
                         ('KRMACH31', 2, 13))
        first, = report['functions']
        self.assertEqual((first['index'], first['reachable_records'], first['peak_live_in'],
                          first['peak_live_out']), (0, 7, 2, 2))
        self.assertEqual(first['opcode_counts']['CONST'], 3)
        self.assertEqual(first['calls'], [{'record': 3, 'callee': 1, 'arguments': 1,
                                          'live_across': 1}])
        self.assertEqual(first['branches'], [
            {'record': 2, 'target': 7, 'opcode': 'BRZ'},
            {'record': 5, 'target': 7, 'opcode': 'JMP'},
        ])
        self.assertEqual(first['records'][3]['uses'], [1])
        self.assertEqual(first['records'][3]['defines'], [2])
        self.assertIsNone(first['records'][6]['live_in'])
        loop, = self.report(raw, '--function', '1', '--records')['functions']
        self.assertEqual(loop['first_record'], 8)
        self.assertEqual(loop['argument_count'], 1)
        self.assertEqual(loop['branches'], [
            {'record': 1, 'target': 4, 'opcode': 'BRZ'},
            {'record': 3, 'target': 1, 'opcode': 'JMP'},
        ])
        self.assertEqual(loop['records'][3]['live_out'], 1)
        self.assertNotIn('records', self.report(raw, '--function', '1')['functions'][0])

    def test_native_typed_machine_export(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'source.machine'
            source = ROOT / 'examples/showcase/04_control_flow.kru'
            subprocess.run([ROOT / 'kru', 'typed-machine', source, path], check=True, timeout=15)
            report = self.report(path.read_bytes(), '--function', '1')
        function, = report['functions']
        self.assertEqual(function['parameter_types'], ['i32', 'i32'])
        self.assertEqual(function['return_types'], ['i32'])
        self.assertIn('REM32', function['opcode_counts'])

    def test_wire_boundaries_and_pair_returns(self):
        constant = [record(1), record(6)]
        bodies = [[record(5, left=255), record(6)]] + [constant] * 255
        report = self.report(packet(bodies), '--function', '0')
        self.assertEqual(report['function_count'], 256)
        self.assertEqual(report['functions'][0]['calls'][0]['callee'], 255)
        pair = [record(1), record(1, dst=1), record(42, left=1)]
        typed = packet([pair], magic=b'KRMACH62', types=[{0: 3, 1: 3}], high=[3], results=[3])
        function, = self.report(typed, '--records')['functions']
        self.assertEqual(function['return_types'], ['u64', 'u64'])
        self.assertEqual(function['records'][-1]['uses'], [0, 1])
        self.assertEqual(function['records'][-1]['opcode'], 'RET2XMM')

    def test_maximum_record_count(self):
        full = [record(1)] * 510 + [record(6)]
        tail = [record(1)] * 126 + [record(6)]
        report = self.report(packet([full] * 128 + [tail]), '--function', '128')
        self.assertEqual(report['record_count'], 65_535)
        function, = report['functions']
        self.assertEqual((function['first_record'], function['record_count']), (65_408, 127))

    def test_malformed_packets_produce_no_partial_output(self):
        raw = legacy_fixture()
        typed = packet([[record(1), record(6)]])
        witness = 16 + 8 + 16 + 16
        invalid = [
            ('truncated', raw[:-1], 'length'),
            ('oversized', b'X' * (1_048_576 + 1), '1 MiB'),
            ('bad function index', raw, 'function index', '--function', '2'),
            ('legacy count overflow', raw[:12] + struct.pack('<I', 512) + raw[16:], 'record count'),
            ('bad directory', raw[:24] + b'\x09' + raw[25:], 'directory'),
            ('cross-function branch', raw[:52] + struct.pack('<I', 8) + raw[56:], 'branch target'),
            ('unknown later opcode', raw[:96] + b'\x0d' + raw[97:], 'opcode', '--function', '0'),
            ('invalid callee', raw[:58] + b'\x02' + raw[59:], 'call target'),
            ('wrong call arity', raw[:60] + struct.pack('<I', 0) + raw[64:], 'argument range'),
            ('incorrect trailer counts', typed[:48] + b'\x02' + typed[49:], 'trailer header'),
            ('invalid type witness', typed[:witness] + b'\x05' + typed[witness+1:], 'type witness'),
            ('local record overflow', packet([[record(1)] * 511 + [record(6)]]), 'directory'),
        ]
        for label, blob, diagnostic, *options in invalid:
            with self.subTest(label=label):
                result = self.inspect(blob, *options)
                self.assertEqual(result.returncode, 2)
                self.assertEqual(result.stdout, '')
                self.assertIn(diagnostic, result.stderr)


if __name__ == '__main__':
    unittest.main()
