#!/usr/bin/env python3
"""Adversarial tests of developer-only R6 conformance and ELF decoder tooling.

Mutations operate only on temporary copies. The native compiler and its pinned
bootstrapping assets are never changed or read by Python as generated source.
"""
import importlib.util
import json
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]


def load(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


CONFORM = load(ROOT / 'tests/conformance/run.py', 'kru_conformance')
AUDIT = load(ROOT / 'tools/development/audit_x86.py', 'kru_decoder_audit')


class CodexLadderTests(unittest.TestCase):
    def test_appendix_requirements_match_inventory_exactly(self):
        records = CONFORM.spec_inventory()
        self.assertEqual(len(records), 303)
        self.assertEqual(CONFORM.inventory_text(records), CONFORM.INVENTORY.read_text())
        self.assertEqual(len({item['id'] for item in records}), len(records))

    def test_truncated_codex_cannot_pass_inventory_gate(self):
        with tempfile.TemporaryDirectory() as folder:
            altered = Path(folder) / 'truncated.txt'
            altered.write_text(CONFORM.SPEC.read_text().replace('## Appendix R —', '## Appendix REMOVED —', 1))
            with patch.object(CONFORM, 'SPEC', altered):
                with self.assertRaisesRegex(RuntimeError, 'Appendix R'):
                    CONFORM.spec_inventory()

    def test_changed_requirement_priority_cannot_pass(self):
        with tempfile.TemporaryDirectory() as folder:
            altered = Path(folder) / 'priority-changed.txt'
            raw = CONFORM.SPEC.read_text()
            self.assertIn('[BLOCKER]', raw)
            altered.write_text(raw.replace('[BLOCKER]', '[SHOULD]', 1))
            with patch.object(CONFORM, 'SPEC', altered):
                with self.assertRaises(RuntimeError):
                    CONFORM.spec_inventory()

    def test_human_evidence_keeps_verified_separate_from_witnesses(self):
        records = CONFORM.spec_inventory()
        fixture = {'codex_sha256':'test', 'target':'linux-x86_64',
                   'counts':{'BLOCKER':131, 'SHOULD':116, 'NICE':25, 'DEFER':31},
                   'cases':[{'id':'example', 'level':'L0', 'result':'PASS_WITNESS',
                             'requirements':['A13']}],
                   'level_summary':{'L0':{'PASS_WITNESS':1}}}
        report = CONFORM.markdown_report(records, fixture)
        self.assertIn('**303** requirements', report)
        self.assertIn('No BLOCKER is marked VERIFIED', report)
        self.assertIn('`A13` | BLOCKER | `example`: PASS_WITNESS', report)

    def test_manifest_has_real_source_paths_and_requirement_ids(self):
        records = {item['id'] for item in CONFORM.spec_inventory()}
        cases = json.loads(CONFORM.MANIFEST.read_text())['cases']
        ids = [case['id'] for case in cases]
        self.assertEqual(len(ids), len(set(ids)))
        self.assertGreaterEqual(len(cases), 18)
        for case in cases:
            path = ROOT / case['source']
            self.assertFalse(path.is_symlink(), case['id'])
            self.assertTrue(path.is_file(), case['id'])
            self.assertTrue(set(case['requirements']) <= records, case['id'])
            self.assertIn(case['expect'], ('gap', 'implemented'))


class DecoderAdversarialTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory(prefix='kru-audit-negative-')
        cls.root = Path(cls.temp.name)
        cls.good = cls.root / 'valid.elf'
        subprocess.run([str(ROOT / 'kru'), 'build',
                        str(ROOT / 'tests/conformance/fixtures/l0_modular.kru'), str(cls.good)],
                       cwd=ROOT, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=45)

    @classmethod
    def tearDownClass(cls):
        cls.temp.cleanup()

    def mutate(self, name, change):
        out = self.root / name
        data = bytearray(self.good.read_bytes())
        change(data)
        out.write_bytes(data)
        return out

    def test_accepts_valid_compiler_output(self):
        checked = AUDIT.audit(self.good)
        self.assertEqual(checked['result'], 'PASS')
        self.assertGreater(checked['instructions'], 0)

    def test_rejects_changed_startup_call_opcode(self):
        path = self.mutate('bad-call.elf', lambda b: b.__setitem__(0x204, 0x90))
        with self.assertRaisesRegex(ValueError, 'startup'):
            AUDIT.audit(path)

    def test_rejects_truncated_elf(self):
        path = self.mutate('truncated.elf', lambda b: b.__delitem__(slice(0x100, None)))
        with self.assertRaises(ValueError):
            AUDIT.audit(path)

    def test_rejects_writable_executable_load_segment(self):
        def mutate(b):
            e_phoff = struct.unpack_from('<Q', b, 32)[0]
            e_phentsize = struct.unpack_from('<H', b, 54)[0]
            e_phnum = struct.unpack_from('<H', b, 56)[0]
            for i in range(e_phnum):
                header = e_phoff + i * e_phentsize
                if struct.unpack_from('<I', b, header)[0] == 1:
                    flags = struct.unpack_from('<I', b, header + 4)[0]
                    if flags & 1:
                        struct.pack_into('<I', b, header + 4, flags | 2)
                        return
            raise AssertionError('no executable LOAD segment')
        path = self.mutate('rwx.elf', mutate)
        with self.assertRaisesRegex(ValueError, r'W\+X'):
            AUDIT.audit(path)

    def test_rejects_decoder_disagreement(self):
        data, start = AUDIT.file_layout(self.good)
        # Fake just one decoder result to demonstrate the comparison fails
        # closed; production decoding remains independent in normal audits.
        original_decode = AUDIT.decode
        def mismatch(program, args, label, address):
            decoded = original_decode(program, args, label, address)
            if label == 'LLVM':
                first = min(decoded)
                decoded[first] = bytes([decoded[first][0] ^ 0x01]) + decoded[first][1:]
            return decoded
        with patch.object(AUDIT, 'decode', side_effect=mismatch):
            with self.assertRaisesRegex(RuntimeError, '(bytes do not match|disagreement)'):
                AUDIT.audit(self.good)


if __name__ == '__main__':
    unittest.main(verbosity=2)
