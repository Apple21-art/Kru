"""R149 development-only wire bridge tests using actual native Kru SSA."""
from __future__ import annotations

import os
from pathlib import Path
import importlib.util
import itertools
import struct
import subprocess
import sys
import tempfile
import unittest

from tools.development import fnir149


ROOT = Path(__file__).resolve().parents[2]
SCALAR = ROOT / "examples/showcase/01_mixed_integers.kru"
PAIR = ROOT / "tests/conformance/fixtures/l3_two_gpr_aggregate_return_r128.kru"
LOOP = ROOT / "examples/showcase/04_control_flow.kru"
SCRIPT = ROOT / "tools/development/fnir149.py"
SSA_STAGE = ROOT / "compiler/prebuilt/kru-ssa37.elf"


def compiled_ssa(source: Path) -> bytes:
    with tempfile.TemporaryDirectory(prefix="kru-r149-ssa-") as directory:
        output = Path(directory) / "out.ssa"
        process = subprocess.run(
            [str(ROOT / "kru"), "typed-ssa", str(source), str(output)],
            cwd=ROOT, capture_output=True, timeout=20,
        )
        if process.returncode:
            raise AssertionError((source, process.returncode, process.stderr))
        return output.read_bytes()


class LegacyReaderTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.scalar = compiled_ssa(SCALAR)
        cls.pair = compiled_ssa(PAIR)

    def test_scalar059_roundtrip_source_parsing(self) -> None:
        parsed = fnir149.parse_ssa(self.scalar)
        self.assertEqual(parsed.header, self.scalar[:32])
        self.assertEqual(parsed.hir[:8], b"KRHIR059")
        self.assertEqual((len(parsed.descriptors), len(parsed.records)), (2, 92))
        self.assertEqual(parsed.descriptors[:2], ((0, 85, 0), (85, 7, 1)))
        self.assertEqual(parsed.suffix_header[:8], b"KRTYP059")
        self.assertEqual(len(parsed.node_tags), 92)
        self.assertEqual(len(parsed.param_tags), 32)
        self.assertEqual(parsed.header[24:28], struct.pack("<I", len(self.scalar)))

    def test_pair062_roundtrip(self) -> None:
        parsed = fnir149.parse_ssa(self.pair)
        self.assertEqual(self.pair[:8], b"KRSSA062")
        self.assertEqual(parsed.hir[:8], b"KRHIR062")
        self.assertEqual(len(parsed.descriptors), 4)
        self.assertEqual(len(parsed.param_tags), 64)
        self.assertEqual(parsed.header[24:28], struct.pack("<I", len(self.pair)))

    def test_unreachable_node_roundtrip(self) -> None:
        parsed = fnir149.parse_ssa(self.scalar)
        self.assertTrue(any(record[:4] == b"\0\0\0\0" for record in parsed.records[5:]))
        self.assertEqual(b"".join(parsed.records),
                         self.scalar[32 + len(parsed.hir): 32 + len(parsed.hir) + 96 * len(parsed.records)])

    def test_size_overflow_and_truncation(self) -> None:
        invalid = []
        data = bytearray(self.scalar)
        struct.pack_into("<I", data, 8, 0xffffffff)
        invalid.append(bytes(data))
        data = bytearray(self.scalar)
        struct.pack_into("<I", data, 12, 0xffffffff)
        invalid.append(bytes(data))
        data = bytearray(self.scalar)
        struct.pack_into("<I", data, 24, 0xffffffff)
        invalid.append(bytes(data))
        data = bytearray(self.scalar)
        data[32:40] = b"KRHIR062"
        invalid.append(bytes(data))
        data = bytearray(self.scalar)
        struct.pack_into("<H", data, 32 + 16 + 8 + 0, 1)
        invalid.append(bytes(data))
        data = bytearray(self.scalar)
        data[-1] = 255
        invalid.append(bytes(data))
        invalid.extend((self.scalar[:-1], self.scalar + b"!", b"", b"KRSSA059"))
        for broken in invalid:
            with self.subTest(size=len(broken), suffix=broken[-3:]):
                with self.assertRaises(fnir149.FormatError):
                    fnir149.parse_ssa(broken)


class FunctionContainerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.scalar = compiled_ssa(SCALAR)
        cls.pair = compiled_ssa(PAIR)
        cls.loop = compiled_ssa(LOOP)

    def test_multi_function_sections(self) -> None:
        for original in (self.scalar, self.pair, self.loop):
            packed = fnir149.pack_ssa(original)
            self.assertEqual(packed[:8], b"KRFN0149")
            version, nf, nn, phi_count = struct.unpack_from("<4I", packed, 8)
            self.assertEqual(version, 1)
            self.assertEqual(nf, struct.unpack_from("<I", original, 40)[0])
            self.assertEqual(nn, struct.unpack_from("<I", original, 12)[0])
            self.assertEqual(phi_count, struct.unpack_from("<I", original, 16)[0])
            self.assertEqual(fnir149.unpack_ssa(packed), original)
            self.assertEqual(fnir149.pack_ssa(original), packed)

    def test_pair062_roundtrip(self) -> None:
        self.assertEqual(fnir149.unpack_ssa(fnir149.pack_ssa(self.pair)), self.pair)

    def test_unreachable_node_roundtrip(self) -> None:
        self.assertEqual(fnir149.unpack_ssa(fnir149.pack_ssa(self.scalar)), self.scalar)

    def test_sparse_phi_type_table(self) -> None:
        parsed = fnir149.parse_ssa(self.loop)
        self.assertEqual(len(parsed.phis), 5)
        self.assertEqual(len(parsed.phi_tags), 9)
        self.assertEqual(fnir149.unpack_ssa(fnir149.pack_ssa(self.loop)), self.loop)

    def test_phi_interleaving(self) -> None:
        # This is structurally valid but deliberately noncanonical SSA: it
        # probes whether the bridge retains global order after grouping PHIs.
        parsed = fnir149.parse_ssa(self.loop)
        self.assertEqual(len(parsed.phis), 5)
        base = 32 + len(parsed.hir) + 96 * len(parsed.records)
        front = self.loop[:base]
        suffix = self.loop[base + sum(map(len, parsed.phis)):]
        reordered = front + parsed.phis[-1] + b"".join(parsed.phis[1:-1]) + parsed.phis[0] + suffix
        self.assertEqual(fnir149.unpack_ssa(fnir149.pack_ssa(reordered)), reordered)

    def test_corrupted_function_section(self) -> None:
        packed = bytearray(fnir149.pack_ssa(self.loop))
        hdr = 72 + 32 + struct.unpack_from("<I", self.loop, 8)[0] + 24
        hdr += struct.unpack_from("<I", self.loop, 20)[0] - 2048
        self.assertEqual(struct.unpack_from("<I", packed, hdr)[0], 0)
        packed[hdr + 20 + 6] ^= 0x20
        with self.assertRaises(fnir149.FormatError):
            fnir149.unpack_ssa(bytes(packed))

    def test_corrupted_phi_owner(self) -> None:
        source = bytearray(self.loop)
        parsed = fnir149.parse_ssa(self.loop)
        base = 32 + len(parsed.hir) + 96 * len(parsed.records)
        # First PHI owns node 16 in function 0. Forge it into function 1.
        struct.pack_into("<I", source, base + 4, 79)
        with self.assertRaises(fnir149.FormatError):
            fnir149.pack_ssa(bytes(source))

    def test_reject_duplicate_phi_ordinal(self) -> None:
        packed = bytearray(fnir149.pack_ssa(self.loop))
        first = 72 + 32 + struct.unpack_from("<I", self.loop, 8)[0] + 24
        first += struct.unpack_from("<I", self.loop, 20)[0] - 2048
        first_section_nodes = struct.unpack_from("<I", packed, first + 8)[0]
        phi_start = first + 20 + first_section_nodes * 97 + 16
        first_size = struct.unpack_from("<I", packed, phi_start + 4)[0]
        second_phi = phi_start + 8 + first_size
        packed[second_phi:second_phi + 4] = packed[phi_start:phi_start + 4]
        with self.assertRaises(fnir149.FormatError):
            fnir149.unpack_ssa(bytes(packed))

    def test_mutation_roundtrip_failure(self) -> None:
        packed = fnir149.pack_ssa(self.pair)
        for pos in (0, 8, 20, 24, 32, 39, 40, 71, 72, len(packed)-1):
            altered = bytearray(packed)
            altered[pos] ^= 0xFF
            with self.subTest(position=pos):
                with self.assertRaises(fnir149.FormatError):
                    fnir149.unpack_ssa(bytes(altered))
        for altered in (packed[:-1], packed + b"\0", packed[:71], b""):
            with self.assertRaises(fnir149.FormatError):
                fnir149.unpack_ssa(altered)


class CommandTests(unittest.TestCase):
    def command(self, *args: Path | str) -> subprocess.CompletedProcess[bytes]:
        return subprocess.run([sys.executable, str(SCRIPT), *map(str, args)],
                              cwd=ROOT, capture_output=True, timeout=20)

    def test_cli_pack_unpack_verify_native_replay(self) -> None:
        with tempfile.TemporaryDirectory(prefix="kru-r149-cli-") as directory:
            tmp = Path(directory)
            for label, source, machine_magic in (
                ("scalar", SCALAR, b"KRMACH60"), ("pair", PAIR, b"KRMACH62"),
                ("loop", LOOP, b"KRMACH60"),
            ):
                input_ssa = tmp / (label + ".ssa")
                packet = tmp / (label + ".fn149")
                output_ssa = tmp / (label + ".replay.ssa")
                original = compiled_ssa(source)
                input_ssa.write_bytes(original)
                packed = self.command("pack", input_ssa, packet)
                self.assertEqual(packed.returncode, 0, packed.stderr)
                self.assertTrue(packet.read_bytes().startswith(b"KRFN0149"))
                verified = self.command("verify", packet)
                self.assertEqual(verified.returncode, 0, verified.stderr)
                self.assertEqual(self.command("unpack", packet, output_ssa).returncode, 0)
                self.assertEqual(output_ssa.read_bytes(), original)
                replay = subprocess.run([str(SSA_STAGE)], input=original,
                                        capture_output=True, timeout=15)
                second = subprocess.run([str(SSA_STAGE)], input=output_ssa.read_bytes(),
                                        capture_output=True, timeout=15)
                self.assertEqual((second.returncode, second.stdout),
                                 (replay.returncode, replay.stdout))
                self.assertTrue(second.stdout.startswith(machine_magic))

    def test_cli_rejects_bad_without_overwriting(self) -> None:
        with tempfile.TemporaryDirectory(prefix="kru-r149-cli-") as directory:
            tmp = Path(directory)
            bad = tmp / "bad.ssa"
            saved = tmp / "saved.fn149"
            bad.write_bytes(b"KRSSA059\0bad")
            saved.write_bytes(b"SENTINEL")
            process = self.command("pack", bad, saved)
            self.assertNotEqual(process.returncode, 0)
            self.assertTrue(process.stderr)
            self.assertEqual(saved.read_bytes(), b"SENTINEL")
            original = compiled_ssa(SCALAR)
            good = tmp / "good.ssa"
            good.write_bytes(original)
            packet = tmp / "packet.fn149"
            self.assertEqual(self.command("pack", good, packet).returncode, 0)
            corrupted = bytearray(packet.read_bytes())
            corrupted[-1] ^= 1
            packet.write_bytes(corrupted)
            saved.write_bytes(b"STILL HERE")
            self.assertNotEqual(self.command("unpack", packet, saved).returncode, 0)
            self.assertEqual(saved.read_bytes(), b"STILL HERE")

    def test_cli_rejects_fifo_without_waiting_for_a_writer(self) -> None:
        with tempfile.TemporaryDirectory(prefix="kru-r149-fifo-") as directory:
            tmp = Path(directory)
            fifo = tmp / "input.pipe"
            os.mkfifo(fifo)
            output = tmp / "out.fn149"
            output.write_bytes(b"SENTINEL")
            for action in ("pack", "unpack", "verify"):
                with self.subTest(action=action):
                    args = [sys.executable, str(SCRIPT), action, str(fifo)]
                    if action != "verify":
                        args.append(str(output))
                    try:
                        result = subprocess.run(args, cwd=ROOT, capture_output=True,
                                                timeout=1)
                    except subprocess.TimeoutExpired:
                        self.fail("FIFO input blocks before regular-file validation")
                    self.assertEqual(result.returncode, 2, result.stderr)
                    self.assertIn(b"regular", result.stderr)
                    self.assertEqual(output.read_bytes(), b"SENTINEL")
                    self.assertFalse(list(tmp.glob(".kru-r149-*")))

    def test_cli_rejects_symlink_paths(self) -> None:
        with tempfile.TemporaryDirectory(prefix="kru-r149-cli-") as directory:
            tmp = Path(directory)
            input_ssa = tmp / "input.ssa"
            input_ssa.write_bytes(compiled_ssa(SCALAR))
            symlink = tmp / "input-link.ssa"
            symlink.symlink_to(input_ssa)
            output = tmp / "output.fn149"
            self.assertNotEqual(self.command("pack", symlink, output).returncode, 0)
            self.assertFalse(output.exists())
            target = tmp / "other.fn149"
            target.write_bytes(b"UNCHANGED")
            output.symlink_to(target)
            self.assertNotEqual(self.command("pack", input_ssa, output).returncode, 0)
            self.assertEqual(target.read_bytes(), b"UNCHANGED")

    def test_cli_rejects_native_semantically_invalid_ssa(self) -> None:
        # Envelope and scalar suffix remain structurally valid; only the
        # independent native SSA dominance/value verifier can reject this.
        original = compiled_ssa(SCALAR)
        malformed = bytearray(original)
        node_start = 32 + struct.unpack_from("<I", original, 8)[0]
        struct.pack_into("<I", malformed, node_start + 17 * 96 + 12, 0xffffffff)
        self.assertIsNotNone(fnir149.parse_ssa(bytes(malformed)))
        with tempfile.TemporaryDirectory(prefix="kru-r149-native-") as directory:
            tmp = Path(directory)
            input_ssa = tmp / "corrupt.ssa"
            packet = tmp / "result.fn149"
            input_ssa.write_bytes(malformed)
            packet.write_bytes(b"NO CHANGE")
            native = subprocess.run([str(SSA_STAGE)], input=malformed,
                                    capture_output=True, timeout=15)
            self.assertNotEqual(native.returncode, 0)
            self.assertFalse(native.stdout)
            rejected = self.command("pack", input_ssa, packet)
            self.assertNotEqual(rejected.returncode, 0)
            self.assertEqual(packet.read_bytes(), b"NO CHANGE")

    def test_cli_matrix_50(self) -> None:
        spec = importlib.util.spec_from_file_location("r128_matrix", ROOT / "tests/r128/matrix.py")
        self.assertIsNotNone(spec)
        module = importlib.util.module_from_spec(spec)
        assert spec.loader is not None
        spec.loader.exec_module(module)
        with tempfile.TemporaryDirectory(prefix="kru-r149-matrix-") as directory:
            tmp = Path(directory)
            samples = itertools.islice(itertools.product(("i64", "u64"), ("i64", "u64"),
                                                          range(6), range(4)), 50)
            for idx, (a, b, mode, iteration) in enumerate(samples):
                source = tmp / "input.kru"
                source.write_text(module.program(a, b, mode, iteration))
                original = compiled_ssa(source)
                input_ssa = tmp / "input.ssa"
                packet = tmp / "packet.fn149"
                output_ssa = tmp / "output.ssa"
                input_ssa.write_bytes(original)
                self.assertEqual(self.command("pack", input_ssa, packet).returncode, 0, idx)
                self.assertEqual(self.command("unpack", packet, output_ssa).returncode, 0, idx)
                self.assertEqual(output_ssa.read_bytes(), original, idx)


if __name__ == "__main__":
    unittest.main()
