#!/usr/bin/env python3
"""R149 offline, lossless bridge from canonical typed Kru SSA.

This development tool is not invoked by the production Kru compiler.
"""
from __future__ import annotations

from dataclasses import dataclass
import argparse
import hashlib
import os
from pathlib import Path
import stat
import struct
import subprocess
import sys
import tempfile


MAX_LEGACY_BYTES = 1_048_576
MAX_FUNCTIONS = 64
MAX_RECORDS = 511
RECORD_BYTES = 96
CONTAINER_MAGIC = b"KRFN0149"
CONTAINER_VERSION = 1
CONTAINER_HEADER_BYTES = 72
MAX_CONTAINER_BYTES = 2 * MAX_LEGACY_BYTES
NATIVE_SSA_STAGE = Path(__file__).resolve().parents[2] / "compiler/prebuilt/kru-ssa37.elf"


class FormatError(ValueError):
    """The input is not a supported structurally valid wire stream."""


@dataclass(frozen=True)
class LegacySSA:
    header: bytes
    hir: bytes
    descriptors: tuple[tuple[int, int, int], ...]
    records: tuple[bytes, ...]
    phis: tuple[bytes, ...]
    suffix_header: bytes
    node_tags: bytes
    param_tags: bytes
    phi_tags: bytes

    @property
    def magic(self) -> bytes:
        return self.header[:8]


def _u32(blob: bytes, pos: int) -> int:
    if pos < 0 or pos + 4 > len(blob):
        raise FormatError("truncated u32 field")
    return struct.unpack_from("<I", blob, pos)[0]


def parse_ssa(blob: bytes) -> LegacySSA:
    """Validate an R148 typed SSA *envelope*, preserving every original byte.

    Native SSA revalidation is still required for semantic CFG/type correctness.
    """
    if not isinstance(blob, bytes):
        raise FormatError("SSA input must be bytes")
    if len(blob) < 32 or len(blob) > MAX_LEGACY_BYTES:
        raise FormatError("SSA input size is outside native stage bounds")
    magic = blob[:8]
    if magic not in (b"KRSSA059", b"KRSSA062"):
        raise FormatError("unknown typed SSA generation")
    hir_size, record_count, phi_count, phi_high, declared_size, reserved = struct.unpack_from(
        "<6I", blob, 8)
    if (not 1 <= record_count <= MAX_RECORDS or not 2048 <= phi_high <= 2560
            or phi_count > phi_high - 2048 or declared_size != len(blob)
            or reserved != 0):
        raise FormatError("invalid SSA header counts or extent")
    if hir_size > len(blob) - 32 or hir_size < 24:
        raise FormatError("invalid embedded HIR size")
    hir = blob[32:32 + hir_size]
    if hir[:8] != (b"KRHIR059" if magic == b"KRSSA059" else b"KRHIR062"):
        raise FormatError("SSA and embedded HIR generations differ")
    function_count, hir_record_count = struct.unpack_from("<II", hir, 8)
    if not 1 <= function_count <= MAX_FUNCTIONS or hir_record_count != record_count:
        raise FormatError("invalid HIR function or record count")
    required_hir = 16 + 8 * function_count + 8 * record_count + 16 + 257 * function_count
    if magic == b"KRSSA062":
        required_hir += function_count
    if hir_size != required_hir:
        raise FormatError("invalid HIR witness length")

    descriptors: list[tuple[int, int, int]] = []
    expected_first = 0
    for fid in range(function_count):
        first, count, parameters = struct.unpack_from("<HHI", hir, 16 + 8 * fid)
        if first != expected_first or count < 1 or parameters > 16:
            raise FormatError("invalid HIR function partition")
        expected_first += count
        if expected_first > record_count:
            raise FormatError("HIR function exceeds instruction count")
        descriptors.append((first, count, parameters))
    if expected_first != record_count:
        raise FormatError("HIR function descriptors leave a gap")

    offset = 32 + hir_size
    record_end = offset + RECORD_BYTES * record_count
    if record_end > len(blob):
        raise FormatError("truncated SSA node array")
    records = tuple(blob[offset + i * RECORD_BYTES:offset + (i + 1) * RECORD_BYTES]
                    for i in range(record_count))
    offset = record_end
    phis = []
    used_ids: set[int] = set()
    for _ in range(phi_count):
        if offset + 16 > len(blob):
            raise FormatError("truncated PHI header")
        phi_id, owner_node, variable, edge_count = struct.unpack_from("<IIII", blob, offset)
        if (not 2048 <= phi_id < phi_high or phi_id in used_ids
                or owner_node >= record_count or variable > 254 or edge_count > 512):
            raise FormatError("invalid PHI identity, owner or extent")
        used_ids.add(phi_id)
        end = offset + 16 + edge_count * 8
        if end > len(blob):
            raise FormatError("truncated PHI edges")
        for edge in range(edge_count):
            predecessor, value = struct.unpack_from("<II", blob, offset + 16 + edge * 8)
            if predecessor >= record_count and predecessor != 511:
                raise FormatError("PHI predecessor is outside the CFG")
            if value == 0 or value >= 4096:
                raise FormatError("PHI references an invalid SSA identity")
        phis.append(blob[offset:end])
        offset = end
    allocated_phis = phi_high - 2048
    suffix_end = offset + 24 + record_count + 16 * function_count + allocated_phis
    if suffix_end != len(blob):
        raise FormatError("SSA type suffix does not match the declared extent")
    suffix_header = blob[offset:offset + 24]
    suffix_magic, typed_nodes, typed_functions, typed_phis, suffix_reserved = struct.unpack(
        "<8s4I", suffix_header)
    if (suffix_magic != b"KRTYP059" or typed_nodes != record_count
            or typed_functions != function_count or typed_phis != allocated_phis
            or suffix_reserved != 0):
        raise FormatError("invalid typed SSA suffix")
    offset += 24
    node_tags = blob[offset:offset + record_count]
    offset += record_count
    param_tags = blob[offset:offset + 16 * function_count]
    offset += 16 * function_count
    phi_tags = blob[offset:]
    if any(tag > 4 for tag in node_tags + param_tags + phi_tags):
        raise FormatError("invalid scalar type tag")
    return LegacySSA(blob[:32], hir, tuple(descriptors), records, tuple(phis),
                     suffix_header, node_tags, param_tags, phi_tags)


def _owner(node: int, descriptors: tuple[tuple[int, int, int], ...]) -> int:
    for fid, (first, count, _) in enumerate(descriptors):
        if first <= node < first + count:
            return fid
    raise FormatError("SSA node has no owning function")


def _check_phi_owner(phi: bytes, fid: int,
                     descriptors: tuple[tuple[int, int, int], ...]) -> None:
    if _owner(_u32(phi, 4), descriptors) != fid:
        raise FormatError("PHI owner moved between functions")
    for edge in range((_u32(phi, 12))):
        predecessor = _u32(phi, 16 + edge * 8)
        if predecessor != 511 and _owner(predecessor, descriptors) != fid:
            raise FormatError("PHI predecessor crosses a function boundary")


def pack_ssa(blob: bytes) -> bytes:
    """Partition one supported SSA stream into deterministic function sections."""
    parsed = parse_ssa(blob)
    phi_groups: list[list[tuple[int, bytes]]] = [[] for _ in parsed.descriptors]
    for ordinal, phi in enumerate(parsed.phis):
        fid = _owner(_u32(phi, 4), parsed.descriptors)
        _check_phi_owner(phi, fid, parsed.descriptors)
        phi_groups[fid].append((ordinal, phi))
    sections = []
    for fid, (first, count, _) in enumerate(parsed.descriptors):
        body = bytearray(b"".join(parsed.records[first:first + count]))
        body.extend(parsed.node_tags[first:first + count])
        body.extend(parsed.param_tags[16 * fid:16 * (fid + 1)])
        for ordinal, phi in phi_groups[fid]:
            body.extend(struct.pack("<II", ordinal, len(phi)))
            body.extend(phi)
        section_size = 20 + len(body)
        sections.append(struct.pack("<5I", fid, first, count, len(phi_groups[fid]),
                                    section_size) + body)
    payload = (parsed.header + parsed.hir + parsed.suffix_header + parsed.phi_tags
               + b"".join(sections))
    total_size = CONTAINER_HEADER_BYTES + len(payload)
    if total_size > MAX_CONTAINER_BYTES:
        raise FormatError("container exceeds R149 development size bound")
    header = struct.pack("<8s8I", CONTAINER_MAGIC, CONTAINER_VERSION,
                         len(parsed.descriptors), len(parsed.records), len(parsed.phis),
                         len(parsed.hir), total_size, len(blob), 0)
    return header + hashlib.sha256(blob).digest() + payload


def unpack_ssa(blob: bytes) -> bytes:
    """Verify a KRFN0149 container and reconstruct byte-identical legacy SSA."""
    if not isinstance(blob, bytes) or not CONTAINER_HEADER_BYTES <= len(blob) <= MAX_CONTAINER_BYTES:
        raise FormatError("invalid container size")
    magic, version, nf, nn, nphi, hir_len, total, ssa_len, reserved = struct.unpack_from(
        "<8s8I", blob)
    if (magic != CONTAINER_MAGIC or version != CONTAINER_VERSION or reserved != 0
            or total != len(blob) or not 1 <= nf <= MAX_FUNCTIONS
            or not 1 <= nn <= MAX_RECORDS or nphi > 512
            or not 32 + hir_len <= ssa_len <= MAX_LEGACY_BYTES):
        raise FormatError("invalid R149 header or version")
    digest = blob[40:72]
    offset = CONTAINER_HEADER_BYTES
    if offset + 32 + hir_len + 24 > len(blob):
        raise FormatError("truncated container global section")
    header = blob[offset:offset + 32]
    offset += 32
    hir = blob[offset:offset + hir_len]
    offset += hir_len
    suffix_header = blob[offset:offset + 24]
    offset += 24
    if (_u32(header, 8) != hir_len or _u32(header, 12) != nn
            or _u32(header, 16) != nphi or _u32(header, 24) != ssa_len
            or _u32(hir, 8) != nf or _u32(hir, 12) != nn):
        raise FormatError("container/global SSA count disagreement")
    allocated = _u32(header, 20) - 2048
    if not 0 <= allocated <= 512 or offset + allocated > len(blob):
        raise FormatError("invalid PHI type allocation")
    phi_tags = blob[offset:offset + allocated]
    offset += allocated
    if (suffix_header[:8] != b"KRTYP059"
            or struct.unpack_from("<4I", suffix_header, 8) != (nn, nf, allocated, 0)):
        raise FormatError("invalid stored suffix metadata")
    if hir[:8] != (b"KRHIR059" if header[:8] == b"KRSSA059" else b"KRHIR062"):
        raise FormatError("invalid embedded HIR generation")
    if header[:8] not in (b"KRSSA059", b"KRSSA062"):
        raise FormatError("invalid stored SSA generation")
    required_hir = 16 + 8 * nf + 8 * nn + 16 + 257 * nf
    if header[:8] == b"KRSSA062":
        required_hir += nf
    if hir_len != required_hir:
        raise FormatError("bad embedded HIR extent")
    descriptors = []
    previous = 0
    for fid in range(nf):
        first, count, parameters = struct.unpack_from("<HHI", hir, 16 + 8 * fid)
        if first != previous or count == 0 or parameters > 16:
            raise FormatError("invalid embedded HIR function partition")
        previous += count
        descriptors.append((first, count, parameters))
    if previous != nn:
        raise FormatError("incomplete HIR partition")
    descs = tuple(descriptors)
    records = []
    node_tags = []
    param_tags = []
    phis: list[bytes | None] = [None] * nphi
    seen_phi_count = 0
    for fid, (first, count, _) in enumerate(descs):
        if offset + 20 > len(blob):
            raise FormatError("truncated function section header")
        section_fid, section_first, section_nodes, section_phis, section_len = struct.unpack_from(
            "<5I", blob, offset)
        if (section_fid != fid or section_first != first or section_nodes != count
                or section_phis > nphi or section_len < 20 + 97 * count + 16
                or section_len > len(blob) - offset):
            raise FormatError("malformed function section length or identity")
        end = offset + section_len
        cursor = offset + 20
        node_end = cursor + count * RECORD_BYTES
        records.append(blob[cursor:node_end])
        cursor = node_end
        node_tags.append(blob[cursor:cursor + count])
        cursor += count
        param_tags.append(blob[cursor:cursor + 16])
        cursor += 16
        for _ in range(section_phis):
            if cursor + 8 > end:
                raise FormatError("truncated PHI section entry")
            ordinal, phi_len = struct.unpack_from("<II", blob, cursor)
            cursor += 8
            if (ordinal >= nphi or phis[ordinal] is not None
                    or phi_len < 16 or phi_len > 16 + 512 * 8
                    or (phi_len - 16) % 8 or cursor + phi_len > end):
                raise FormatError("malformed or duplicate PHI ordinal")
            phi = blob[cursor:cursor + phi_len]
            cursor += phi_len
            if 16 + _u32(phi, 12) * 8 != phi_len:
                raise FormatError("PHI declared edge extent differs from envelope")
            _check_phi_owner(phi, fid, descs)
            phis[ordinal] = phi
            seen_phi_count += 1
        if cursor != end:
            raise FormatError("unused bytes after function PHIs")
        offset = end
    if offset != len(blob) or seen_phi_count != nphi or any(phi is None for phi in phis):
        raise FormatError("container has trailing data or missing PHIs")
    restored = (header + hir + b"".join(records) + b"".join(phi for phi in phis if phi)
                + suffix_header + b"".join(node_tags) + b"".join(param_tags) + phi_tags)
    if len(restored) != ssa_len or hashlib.sha256(restored).digest() != digest:
        raise FormatError("SSA identity digest mismatch")
    parse_ssa(restored)
    return restored


def _read_regular(path: Path, limit: int) -> bytes:
    # Nonblocking open lets fstat reject a FIFO without waiting for a writer.
    # Regular-file reads retain their normal behavior on this Linux tool.
    fd = os.open(path, os.O_RDONLY | os.O_CLOEXEC | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(fd, "rb") as source:
        info = os.fstat(source.fileno())
        if not stat.S_ISREG(info.st_mode) or info.st_size > limit:
            raise FormatError("input must be a bounded, regular, non-symlink file")
        data = source.read(limit + 1)
    if len(data) > limit:
        raise FormatError("input exceeded the R149 size bound")
    return data


def _publish(output: Path, data: bytes) -> None:
    if output.is_symlink():
        raise FormatError("output may not be a symlink")
    parent = output.parent
    if not parent.is_dir():
        raise FormatError("output directory does not exist")
    fd, temp_name = tempfile.mkstemp(prefix=".kru-r149-", dir=parent)
    try:
        with os.fdopen(fd, "wb") as file:
            file.write(data)
            file.flush()
            os.fsync(file.fileno())
        if output.is_symlink():
            raise FormatError("output became a symlink")
        os.replace(temp_name, output)
        directory_fd = os.open(parent, os.O_RDONLY | os.O_DIRECTORY)
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    finally:
        if os.path.exists(temp_name):
            os.unlink(temp_name)


def _validate_native(ssa: bytes) -> None:
    """Require the shipped independent native SSA verifier for CLI operations."""
    try:
        process = subprocess.run([str(NATIVE_SSA_STAGE)], input=ssa,
                                 capture_output=True, timeout=15)
    except (OSError, subprocess.TimeoutExpired) as error:
        raise FormatError("native SSA verifier unavailable or timed out") from error
    output_magic = b"KRMACH62" if ssa[:8] == b"KRSSA062" else b"KRMACH60"
    if process.returncode or not process.stdout.startswith(output_magic):
        raise FormatError("native SSA verifier rejected this stream")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="R149 offline typed-SSA function-section bridge")
    command = parser.add_subparsers(dest="action", required=True)
    for action in ("pack", "unpack", "verify"):
        sub = command.add_parser(action)
        sub.add_argument("input", type=Path)
        if action != "verify":
            sub.add_argument("output", type=Path)
    args = parser.parse_args(argv)
    try:
        if args.action != "verify" and args.input.resolve() == args.output.resolve():
            raise FormatError("input and output must be distinct files")
        contents = _read_regular(args.input,
                                 MAX_LEGACY_BYTES if args.action == "pack" else MAX_CONTAINER_BYTES)
        if args.action == "pack":
            result = pack_ssa(contents)
        else:
            result = unpack_ssa(contents)
        _validate_native(contents if args.action == "pack" else result)
        if args.action == "verify":
            print("KRFN0149 native-verified; reconstructed %d SSA bytes" % len(result))
        else:
            _publish(args.output, result)
        return 0
    except (FormatError, OSError) as error:
        print("Kru R149: %s" % error, file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
