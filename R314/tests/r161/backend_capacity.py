#!/usr/bin/env python3
"""Native backend capacity/validation tests; Python is a development oracle.

These fixtures catch global/local index confusion, dropped relocation bounds,
late validation after output publication, and the former 16 KiB downstream cap.
Execution results are literal arithmetic expectations, independent of the emitter.
"""
import argparse
import json
import os
from pathlib import Path
import resource
import struct
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[2]
OPTIONS = None
ROWS = []


def record(op, dst=0, left=0, right=0, immediate=0):
    return struct.pack('<BBBBI', op, dst, left, right, immediate & 0xffffffff)


def packet(bodies, *, magic=b'KRMAC161', arguments=None, types=None, high=None, results=None):
    functions = len(bodies)
    arguments = arguments or [0] * functions
    types = types or [{0: 1} for _ in bodies]
    high = high or [0] * functions
    results = results or [1] * functions
    nodes = sum(map(len, bodies))
    directory = bytearray()
    first = 0
    for body, argc in zip(bodies, arguments):
        directory += struct.pack('<HHI', first, len(body), argc)
        first += len(body)
    witnesses = bytearray()
    for argc, tags, result in zip(arguments, types, results):
        registers = bytearray(256)
        for index, tag in tags.items():
            registers[index] = tag
        witnesses += bytes([result]) + bytes(registers[:argc]) + bytes(16 - argc) + registers
    return (magic + struct.pack('<II', functions, nodes) + directory
            + b''.join(b''.join(body) for body in bodies)
            + b'KRMTYP62' + struct.pack('<II', functions, nodes)
            + witnesses + bytes(high))


def constant(value=42):
    return [record(1, immediate=value), record(6)]


def link_packet(objects):
    return (b'KRULNK35' + struct.pack('<II', len(objects), 0)
            + struct.pack('<' + 'I' * len(objects), *map(len, objects))
            + b''.join(objects))


def padded_image(image, size):
    changed = bytearray(image)
    changed += b'\x90' * (size-len(changed))
    struct.pack_into('<QQ', changed, 96, len(changed), len(changed))
    return changed


def no_export(obj):
    changed = bytearray(obj)
    section_table = struct.unpack_from('<Q', changed, 40)[0]
    symbols = struct.unpack_from('<Q', changed, section_table+2*64+24)[0]
    changed[symbols+24:symbols+48] = bytes(24)
    return changed


def fixture_object(name):
    lines = (ROOT/f'tests/link37/fixtures/{name}.o.hex').read_text().splitlines()
    return bytes.fromhex(' '.join(line.split('#')[0] for line in lines))


def native(name, data, *, address_space=None):
    directory = getattr(OPTIONS, 'directory', None)
    if directory is None:
        directory = ROOT / ('compiler/prebuilt' if OPTIONS.baseline or
                            getattr(OPTIONS, 'released', False) else 'build/r161-backend')
    executable = directory / (name+'.elf')
    if not executable.is_file():
        executable = directory / ('kru-'+name+'.elf')
    def limits():
        resource.setrlimit(resource.RLIMIT_AS, (address_space, address_space))
    started = time.monotonic()
    result = subprocess.run([str(executable)], input=data, capture_output=True,
                            timeout=60, preexec_fn=limits if address_space else None)
    ROWS.append(dict(stage=name, input_bytes=len(data), output_bytes=len(result.stdout),
                     status=result.returncode, seconds=round(time.monotonic()-started, 6),
                     address_space=address_space))
    return result


class Capacity(unittest.TestCase):
    def emit(self, data):
        result = native('machine37', data)
        self.assertEqual(result.returncode, 0, result.stderr.decode(errors='replace'))
        self.assertTrue(result.stdout.startswith(b'\x7fELF'))
        return result.stdout

    def execute(self, image, expected):
        with tempfile.TemporaryDirectory(prefix='kru-r161-backend-') as directory:
            executable = Path(directory) / 'program.elf'
            executable.write_bytes(image)
            executable.chmod(0o700)
            result = subprocess.run([str(executable)], capture_output=True, timeout=10)
            self.assertEqual(result.returncode, expected, result.stderr)

    def reject(self, data):
        result = native('machine37', data)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertEqual(result.stdout, b'')

    def test_large_wire_calls_last_callee_255(self):
        # Main's scalar call reaches declaration 255, whose u8 ID must stay 255.
        bodies = [[record(5, left=255), record(6)]] + [constant(3)] * 254 + [constant()]
        self.execute(self.emit(packet(bodies)), 42)

    def test_late_function_branches_use_global_indices(self):
        # The loop's targets exceed both the old program cap and signed u16.
        bodies = [[record(5, left=129), record(6)]]
        bodies += [[record(1, immediate=3)] * 499 + [record(6)]] * 128
        first = sum(map(len, bodies))
        bodies.append([record(1, 0, immediate=0), record(1, 1, immediate=42),
                       record(1, 2, immediate=1), record(12, 3, 0, 1),
                       record(8, left=3, immediate=first+7), record(15, 0, 0, 2),
                       record(7, immediate=first+3), record(6)])
        self.execute(self.emit(packet(bodies, types=[{0:1}]*129 + [{0:1,1:1,2:1,3:1}])), 42)

    def test_late_callee_255_staged_argument_fast_path(self):
        bodies = [[record(11, 1, 0), record(5, 2, 255, 1, 1), record(6, 2)]]
        bodies += [constant(3)] * 254
        bodies += [[record(1, 2, immediate=41), record(15, 1, 0, 2), record(6, 1)]]
        types = [{0:1, 2:1}] + [{0:1}]*254 + [{0:1,1:1,2:1}]
        self.execute(self.emit(packet(bodies, arguments=[1]+[0]*254+[1], types=types)), 42)

    def test_256_function_tail_call_chain(self):
        bodies = [[record(5, left=index+1), record(6)] for index in range(255)]
        self.execute(self.emit(packet(bodies+[constant()])), 42)

    def test_recursion_in_function_255(self):
        main = [record(1, immediate=6), record(11, 1, 0),
                record(5, 2, 255, 1, 1), record(6, 2)]
        bodies = [main] + [constant(3)]*254
        first = sum(map(len, bodies))
        fact = [record(1, 1, immediate=2), record(24, 2, 0, 1),
                record(8, left=2, immediate=first+5), record(1, 3, immediate=1),
                record(6, 3), record(1, 4, immediate=1), record(3, 5, 0, 4),
                record(11, 7, 5), record(5, 6, 255, 7, 1),
                record(4, 8, 0, 6), record(6, 8)]
        tags = [{0:2,2:2}] + [{0:2}]*254
        tags += [{0:2,1:2,2:2,3:2,4:2,5:2,6:2,8:2}]
        self.execute(self.emit(packet(bodies+[fact], arguments=[0]*255+[1],
                                      types=tags, results=[2]*256)), 208)

    def test_f64_bits_and_pair_return_in_function_255(self):
        # 1.5 + 2.25 = 3.75 exactly; compare both returned IEEE bit patterns.
        main = [record(43, 0, 255), record(25, 2, immediate=0x400e0000),
                record(9, 3, 0, 2), record(25, 4, immediate=0x40020000),
                record(9, 5, 1, 4), record(26, 6, 3, 5), record(6, 6)]
        callee = [record(25, 0, immediate=0x3ff80000),
                  record(25, 1, immediate=0x40020000), record(44, 2, 0, 1),
                  record(42, 2, 1)]
        tags = [{index:3 for index in range(7)}] + [{0:3}]*254 + [{0:3,1:3,2:3}]
        self.execute(self.emit(packet([main]+[constant(3)]*254+[callee], types=tags,
                                      results=[3]*256, high=[0]*255+[3])), 1)

    def test_global_record_65535(self):
        # A legal u16 partition containing exactly 65,535 records.
        bodies = []
        remaining = 65535
        while remaining:
            count = min(511, remaining)
            if remaining-count == 1:
                count -= 1
            bodies.append([record(1, immediate=42)] * (count-1) + [record(6)])
            remaining -= count
        self.execute(self.emit(packet(bodies)), 42)

    def test_two_panic_relocations_per_instruction_and_large_object(self):
        # Each helper's unknown signed divisor needs zero and MIN/-1 guards.
        # Neither helper executes; their emitted relocations still must resolve.
        helper = [record(17, 2, 0, 1)] * 510 + [record(6, 2)]
        data = packet([constant(), helper, helper], arguments=[0,2,2],
                      types=[{0:1}, {0:1,1:1,2:1}, {0:1,1:1,2:1}])
        image = self.emit(data)
        self.assertGreater(len(image), 16384)
        self.execute(image, 42)
        obj = native('elf-object34', image)
        self.assertEqual(obj.returncode, 0, obj.stderr)
        self.assertGreater(len(obj.stdout), 16384)
        linked = native('elf-link37', link_packet([obj.stdout]))
        self.assertEqual(linked.returncode, 0, linked.stderr)
        self.execute(linked.stdout, 42)

    def test_independent_large_elf_object_and_link(self):
        image = padded_image(self.emit(packet([constant()], magic=b'KRMACH62')), 24000)
        obj = native('elf-object34', image)
        self.assertEqual(obj.returncode, 0, obj.stderr)
        self.assertGreater(len(obj.stdout), 16384)
        linked = native('elf-link37', link_packet([obj.stdout]))
        self.assertEqual(linked.returncode, 0, linked.stderr)
        self.execute(linked.stdout, 42)

    def test_object_writer_input_boundary_and_atomic_rejection(self):
        seed = self.emit(packet([constant()], magic=b'KRMACH62'))
        image = padded_image(seed, 33554368)
        obj = native('elf-object34', image)
        self.assertEqual(obj.returncode, 0, obj.stderr)
        self.assertLessEqual(len(obj.stdout), 33554432)
        oversized = padded_image(image, 33554369)
        rejected = native('elf-object34', oversized)
        self.assertEqual(rejected.returncode, 2, rejected.stderr)
        self.assertEqual(rejected.stdout, b'')

    def test_link_object_size_and_count_boundaries(self):
        image = self.emit(packet([constant()], magic=b'KRMACH62'))
        obj = native('elf-object34', image)
        self.assertEqual(obj.returncode, 0)
        # ELF permits unused trailing bytes; this is a semantically valid
        # object even though only a small portion contributes to the image.
        maximum = obj.stdout + bytes(33554432-len(obj.stdout))
        linked = native('elf-link37', link_packet([maximum]))
        self.assertEqual(linked.returncode, 0, linked.stderr)
        self.execute(linked.stdout, 42)
        rejected = native('elf-link37', link_packet([maximum+b'\0']))
        self.assertEqual(rejected.returncode, 1)
        self.assertEqual(rejected.stdout, b'')
        anonymous = no_export(obj.stdout)
        self.execute(native('elf-link37', link_packet([obj.stdout]+[anonymous]*7)).stdout, 42)
        rejected = native('elf-link37', link_packet([obj.stdout]+[anonymous]*8))
        self.assertEqual(rejected.returncode, 1)
        self.assertEqual(rejected.stdout, b'')

    def test_link_initialized_image_boundary(self):
        seed = self.emit(packet([constant()], magic=b'KRMACH62'))
        big = native('elf-object34', padded_image(seed, 33554368))
        self.assertEqual(big.returncode, 0)
        anonymous = no_export(big.stdout)
        # Each big object has32MiB-576 bytes of executable storage. 640 more
        # text bytes place the final initialized image exactly at64MiB.
        tail = native('elf-object34', padded_image(seed, 1152))
        self.assertEqual(tail.returncode, 0)
        linked = native('elf-link37', link_packet([big.stdout, anonymous, no_export(tail.stdout)]))
        self.assertEqual(linked.returncode, 0, linked.stderr)
        self.assertEqual(len(linked.stdout), 67108864)
        self.execute(linked.stdout, 42)
        too_big = native('elf-object34', padded_image(seed, 1153))
        self.assertEqual(too_big.returncode, 0)
        rejected = native('elf-link37', link_packet([big.stdout, anonymous, no_export(too_big.stdout)]))
        self.assertEqual(rejected.returncode, 1)
        self.assertEqual(rejected.stdout, b'')

    def test_link_bss_memory_boundary(self):
        seed = self.emit(packet([constant()], magic=b'KRMACH62'))
        obj = native('elf-object34', seed)
        self.assertEqual(obj.returncode, 0)
        changed = bytearray(obj.stdout)
        section_table = struct.unpack_from('<Q', changed, 40)[0]
        section = section_table+5*64
        # Replace the zero-sized stack-note section with a valid RW NOBITS
        # span. Its page starts at4096, so this reaches exactly128MiB.
        struct.pack_into('<I', changed, section+4, 8)
        struct.pack_into('<Q', changed, section+8, 3)
        struct.pack_into('<Q', changed, section+24, 0)
        struct.pack_into('<Q', changed, section+32, 134217728-4096)
        struct.pack_into('<Q', changed, section+48, 4096)
        linked = native('elf-link37', link_packet([changed]))
        self.assertEqual(linked.returncode, 0, linked.stderr)
        self.execute(linked.stdout, 42)
        struct.pack_into('<Q', changed, section+32, 134217728-4096+1)
        rejected = native('elf-link37', link_packet([changed]))
        self.assertEqual(rejected.returncode, 1)
        self.assertEqual(rejected.stdout, b'')

    def test_link_relocation_extent_and_last_object_fault_are_atomic(self):
        objects = [fixture_object(name) for name in ('pc64','storage')]
        linked = native('elf-link37', link_packet(objects))
        self.assertEqual(linked.returncode, 0)
        self.execute(linked.stdout, 37)
        changed = bytearray(objects[0])
        section_table = struct.unpack_from('<Q', changed, 40)[0]
        sections = struct.unpack_from('<H', changed, 60)[0]
        found = False
        for index in range(sections):
            header = section_table+index*64
            if struct.unpack_from('<I', changed, header+4)[0] != 4:
                continue
            relocation = struct.unpack_from('<Q', changed, header+24)[0]
            relocation_size = struct.unpack_from('<Q', changed, header+32)[0]
            target = struct.unpack_from('<I', changed, header+44)[0]
            target_size = struct.unpack_from('<Q', changed, section_table+target*64+32)[0]
            for entry in range(relocation, relocation+relocation_size, 24):
                if struct.unpack_from('<I', changed, entry+8)[0] == 24:
                    # An8-byte PC64 store with only4 bytes left must fail.
                    struct.pack_into('<Q', changed, entry, target_size-4)
                    found = True
                    break
            if found:
                break
        self.assertTrue(found, 'PC64 fixture has no PC64 relocation')
        rejected = native('elf-link37', link_packet([changed, objects[1]]))
        self.assertEqual(rejected.returncode, 1)
        self.assertEqual(rejected.stdout, b'')
        rejected = native('elf-link37', link_packet([objects[0], objects[1][:-1]]))
        self.assertEqual(rejected.returncode, 1)
        self.assertEqual(rejected.stdout, b'')

    def test_small_object_and_link_outputs_match_released_images(self):
        image = self.emit(packet([constant()], magic=b'KRMACH62'))
        reference = subprocess.run([str(ROOT/'compiler/prebuilt/kru-elf-object34.elf')],
                                   input=image, capture_output=True)
        candidate = native('elf-object34', image)
        self.assertEqual(reference.returncode, 0)
        self.assertEqual(candidate.returncode, 0)
        self.assertEqual(candidate.stdout, reference.stdout)
        for names, expected in ((('writer','storage'),29), (('storage','writer'),29),
                                (('pc64','storage'),37), (('weak',),11),
                                (('weak','strong'),23), (('strong','weak'),23),
                                (('abs32','absdefs'),31), (('abs32s','absdefs'),31),
                                (('abs64carry','abs64defs'),37), (('weakzero',),0)):
            data = link_packet([fixture_object(name) for name in names])
            reference = subprocess.run([str(ROOT/'compiler/prebuilt/kru-elf-link37.elf')],
                                       input=data, capture_output=True)
            candidate = native('elf-link37', data)
            with self.subTest(objects=names):
                self.assertEqual(reference.returncode, 0)
                self.assertEqual(candidate.returncode, 0)
                self.assertEqual(candidate.stdout, reference.stdout)
                self.execute(candidate.stdout, expected)

    def test_new_and_legacy_small_generated_bytes_match(self):
        bodies = [constant()]
        old = self.emit(packet(bodies, magic=b'KRMACH62'))
        new = self.emit(packet(bodies))
        self.assertEqual(old, new)
        baseline = subprocess.run([str(ROOT/'compiler/prebuilt/kru-machine37.elf')],
                                  input=packet(bodies, magic=b'KRMACH62'), capture_output=True)
        self.assertEqual(baseline.returncode, 0)
        self.assertEqual(old, baseline.stdout)

    def test_local_record_511(self):
        body = [record(1, immediate=42)] * 510 + [record(6)]
        self.execute(self.emit(packet([body])), 42)

    def test_local_record_512_rejected(self):
        self.reject(packet([[record(1, immediate=42)] * 511 + [record(6)]]))

    def test_legacy_large_counts_stay_rejected(self):
        self.reject(packet([constant()] * 65, magic=b'KRMACH62'))
        self.reject(packet([[record(1)] * 510 + [record(6)], constant()], magic=b'KRMACH62'))

    def test_cross_function_branch_rejected(self):
        self.reject(packet([[record(7, immediate=2), record(6)], constant()]))

    def test_late_bad_body_publishes_no_output(self):
        bodies = [constant()] * 255 + [[record(1), record(99), record(6)]]
        self.reject(packet(bodies))

    def test_late_undefined_use_rejected(self):
        self.reject(packet([constant()] * 255 + [[record(6, 1)]]))

    def test_late_bad_return_type_rejected(self):
        self.reject(packet([constant()] * 255 + [constant()],
                           types=[{0:1}]*255 + [{0:3}]))

    def test_truncated_and_trailing_wire_rejected(self):
        data = packet([constant()] * 256)
        for value in (data[:-1], data+b'\0', data[:15], data[:1000]):
            with self.subTest(size=len(value)):
                self.reject(value)

    def test_header_global_bounds_rejected(self):
        data = bytearray(packet([constant()]))
        for offset, value in ((8,0), (8,257), (12,0), (12,65536)):
            changed = bytearray(data)
            struct.pack_into('<I', changed, offset, value)
            with self.subTest(offset=offset, value=value):
                self.reject(changed)

    def test_bad_directory_partition_and_parameters_rejected(self):
        data = bytearray(packet([constant()]*256))
        last = 16+255*8
        for offset, fmt, value in ((last,'<H',509), (last+2,'<H',0),
                                   (last+4,'<I',17), (16+4,'<I',2)):
            changed = bytearray(data)
            struct.pack_into(fmt, changed, offset, value)
            with self.subTest(offset=offset, value=value):
                self.reject(changed)

    def test_late_callee_argument_type_mismatch_rejected(self):
        main = [record(1, immediate=42), record(11, 1, 0),
                record(5, 2, 255, 1, 1), record(6, 2)]
        self.reject(packet([main]+[constant()]*254+[[record(6)]],
                           arguments=[0]*255+[1],
                           types=[{0:1,2:1}]+[{0:1}]*254+[{0:3}]))

    @unittest.skipIf(os.name != 'posix', 'requires Linux resource limits')
    def test_allocation_failure_is_checked_and_atomic(self):
        bodies = [[record(1)] * 510 + [record(6)]] * 128
        result = native('machine37', packet(bodies), address_space=12*1024*1024)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertEqual(result.stdout, b'')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--baseline', action='store_true')
    parser.add_argument('--released', action='store_true', help='use frozen compiler/prebuilt stages')
    parser.add_argument('--directory', type=Path, help='stage directory, with either filename prefix')
    parser.add_argument('--report', type=Path)
    OPTIONS = parser.parse_args()
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(Capacity)
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    if OPTIONS.report:
        report = dict(profile='R160 baseline' if OPTIONS.baseline else
                      'R161 released backend' if OPTIONS.released else 'R161 backend candidate',
                      success=result.wasSuccessful(), tests=result.testsRun,
                      failures=[name.id() for name, _ in result.failures],
                      errors=[name.id() for name, _ in result.errors], stages=ROWS)
        OPTIONS.report.write_text(json.dumps(report, indent=2)+'\n')
    raise SystemExit(0 if result.wasSuccessful() else 1)
