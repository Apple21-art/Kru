#!/usr/bin/env python3
"""Development-only executable parity and structural tests for native CFG lowering."""
import os
import random
from pathlib import Path
import struct
import subprocess
import tempfile
import sys

sys.dont_write_bytecode = True
from entry_packet import critical_edges, encode_packet, entry_backedge

ROOT = Path(__file__).resolve().parents[2]
os.chdir(ROOT)
CLI = Path(os.environ.get("KRU_R228_CLI", ROOT / "kru")).resolve()
WIDE = Path(os.environ.get("KRU_R228_WIDE", ROOT / "kru-wide180")).resolve()
REF = ROOT / "tests/r227/reference-r226-wide"


def run(*args, data=b"", check=True):
    result = subprocess.run(args, input=data, capture_output=True, timeout=15)
    if check and result.returncode:
        raise RuntimeError((args, result.returncode, result.stderr.decode(errors="replace")))
    return result


def packet(path):
    raw = path.read_bytes()
    assert raw[:8] == b"KRMAC178"
    functions, count = struct.unpack_from("<II", raw, 8)
    dirs = [struct.unpack_from("<HHI", raw, 16+8*i) for i in range(functions)]
    records = [struct.unpack_from("<BHHHIB", raw, 16+8*functions+12*i)
               for i in range(count)]
    return dirs, records



def randomized_control_flow(t):
    rng = random.Random(228)
    total = 0
    for seed in range(64):
        src = t/f"generated-{seed}.kru"
        exprs = [tuple(rng.randrange(1, 70) for _ in range(3)) for _ in range(4)]
        body = "".join(f"if (a&{mask})==0 {{a+=b+{c};}} else {{a=a^{d};}}"
                       f"b=b^a;" for mask, c, d in exprs)
        src.write_text("fn main()->i32 {var a:i32=getc(); var b:i32=3; "
                       "var i:i32=0; while i<4 {"+body+"i+=1;} ret a^b;}\n")
        for mode, flags in (("host", ()), ("baseline", ("--baseline",))):
            elf = t/f"generated-{seed}-{mode}"
            run(CLI, "ssa-cfg-build", src, elf, *flags)
            for value in (0, 1, 15, 63, 128, 255):
                a, b = value, 3
                for _ in range(4):
                    for mask, c, d in exprs:
                        a = (a+b+c) & 0xffffffff if a & mask == 0 else a ^ d
                        b ^= a
                result = run(elf, data=bytes([value]), check=False)
                assert (result.returncode, result.stdout, result.stderr) == ((a ^ b) & 255, b"", b""), (seed, mode, value)
                total += 1
    return total

def main():
    with tempfile.TemporaryDirectory() as tmp:
        t = Path(tmp)
        src = ROOT / "tests/r228/loop_rotate.kru"
        run(CLI, "emit-hir", src, t/"source.hir")
        hir = (t/"source.hir").read_bytes()
        assert hir[:8] == b"KRHIR228" and b"KRHARG28" in hir and b"KRHOWN28" in hir
        hir_functions, hir_count = struct.unpack_from("<II", hir, 8)
        assert max(hir[16+hir_functions*8+11:16+hir_functions*8+12*hir_count:12]) >= 2
        run(CLI, "emit-hir", "tests/r217/two_owners_mixed16.kru", t/"owners.hir")
        ownership = (t/"owners.hir").read_bytes().split(b"KRHOWN28", 1)[1]
        assert struct.unpack_from("<IH B H B", ownership) == (2, 0, 0, (1 << 12) | (1 << 15), 0)
        run(CLI, "emit-ir", src, t/"original")
        run(CLI, "emit-ssa-machine", src, t/"lowered")
        run(CLI, "emit-ssa-machine", t/"original", t/"lowered-raw")
        run(CLI, "emit-ssa-machine", t/"source.hir", t/"lowered-hir")
        assert (t/"lowered").read_bytes() == (t/"lowered-hir").read_bytes()
        _, before = packet(t/"original")
        assert hir_count < len(before), "source HIR must not insert ABI staging copies"
        run(CLI, "ssa-cfg-build", t/"source.hir", t/"hir-replay")
        assert run(t/"hir-replay", data=b"\x02", check=False).returncode == 56
        dirs, after = packet(t/"lowered")
        assert len(after) < len(before), "loop PHI homes should reduce the lowered records"
        assert all(first <= target < first+count
                   for first, count, _ in dirs
                   for op, _, _, _, target, _ in after[first:first+count]
                   if op in (7, 8))
        run(CLI, "ssa-cfg-build", src, t/"new")
        run(CLI, "wide-build", src, t/"wide-default")
        assert (t/"new").read_bytes() == (t/"wide-default").read_bytes()
        run(CLI, "build", "tests/r218/linux_syscall6.kru", t/"auto")
        run(CLI, "ssa-cfg-build", "tests/r218/linux_syscall6.kru", t/"auto-cfg")
        assert (t/"auto").read_bytes() == (t/"auto-cfg").read_bytes()
        run(CLI, "wide-build", t/"lowered", t/"replay")
        run(CLI, "wide-build", t/"lowered-raw", t/"raw-replay")
        assert (t/"new").read_bytes() == (t/"replay").read_bytes()
        run(REF, src, t/"reference")
        for iterations in range(17):
            expected = (123, 231, 312)[iterations % 3] % 256
            results = [run(t/name, data=bytes([iterations]), check=False)
                       for name in ("new", "reference", "replay", "raw-replay")]
            assert all((r.returncode, r.stdout, r.stderr) == (expected, b"", b"") for r in results)
        run(CLI, "emit-hir-ssa", t/"source.hir", t/"typed.ssa")
        graph = (t/"typed.ssa").read_bytes()
        assert graph[:8] == b"KRSSA228"
        _, _, node_count, edge_count, _, node_start = struct.unpack_from("<6I", graph, 8)
        assert len(graph) == node_start+20*node_count+8*edge_count
        assert any(graph[node_start+20*i] == 3 for i in range(node_count))
        memory = "tests/r228/memory_order.kru"
        run(CLI, "emit-hir-ssa", memory, t/"memory.ssa")
        m = (t/"memory.ssa").read_bytes()
        _, _, n, e, _, start = struct.unpack_from("<6I", m, 8)
        nodes = [None] + [struct.unpack_from("<BBBBHHIII", m, start+20*i) for i in range(n)]
        edges = [struct.unpack_from("<II", m, start+20*n+8*i) for i in range(e)]
        assert sum(node[0] == 5 for node in nodes[1:]) == 1
        assert any(node[0] == 6 and node[4] == 65535 for node in nodes[1:])
        loads = [node for node in nodes[1:] if node[:2] == (2, 53)]
        versions = [next(value for key, value in edges[node[7]:node[7]+node[8]]
                         if key == 0xfffffffd) for node in loads]
        assert len(versions) == 3 and versions[0] == versions[1] != versions[2]
        assert nodes[versions[2]][:2] == (6, 0)
        run(CLI, "ssa-cfg-build", memory, t/"memory")
        for data, code in ((b"\0", 45), (b"\x01", 33)):
            assert run(t/"memory", data=data, check=False).returncode == code
        folded = t/"folded"
        run(CLI, "emit-ssa-machine", "tests/r226/same_join_dynamic_sub.kru", folded)
        _, optimized = packet(folded)
        assert 3 not in {r[0] for r in optimized}, "expected an SSA identity fold before Machine optimization"
        dead = t/"dead.kru"
        dead.write_text("fn main()->i32 {let z:i32=37; let y:i32=getc(); ret 23;}\n")
        run(CLI, "emit-ssa-machine", dead, t/"dead.ir")
        _, live = packet(t/"dead.ir")
        assert [(op, imm) for op, _, _, _, imm, _ in live] == [(43, 0), (1, 23), (6, 0)]
        cases = [
            "tests/r223/phi_join.kru", "tests/r223/phi_loop.kru",
            "tests/r217/two_owners_mixed16.kru", "tests/r217/tail_recurse.kru",
            "tests/r218/linux_syscall6.kru", "tests/r218/linux_syscall_loop.kru",
            "tests/r218/valid_xmm_branch_target.raw", "tests/r219/fd_loop.kru",
            "tests/r216/with_defer.kru", "tests/r218/sqrt_exact.kru",
            "tests/r227/f64_scalar.kru", "tests/r227/i64_scalar.kru",
            "tests/r208/fpenv.kru", "tests/r219/stale_view.kru",
            "tests/r224/effects_between_joins.kru", "tests/r216/nested_branches.kru",
            "tests/r217/deferred_move.kru", "tests/r223/duplicate_successor.kru",
            "tests/r220/console_mixed.kru",
        ]
        for i, case in enumerate(cases):
            for suffix, flags in (("host", ()), ("baseline", ("--baseline",))):
                ref, new = t/f"ref{i}-{suffix}", t/f"new{i}-{suffix}"
                run(REF, case, ref, *flags)
                run(WIDE, case, new, "--ssa-cfg", *flags)
                a, b = (run(p, data=b"Kru\n", check=False) for p in (ref, new))
                assert (a.returncode, a.stdout, a.stderr) == (b.returncode, b.stdout, b.stderr), case
        for name, raw, inputs in (
            ("entry", entry_backedge(), (b"",)),
            ("critical", critical_edges(), (b"\0", b"\x01", b"")),
            ("sparse-vreg", encode_packet([(1, 65534, 0, 0, 73), (6, 65534, 0, 0, 0)],
                                         [0]*65534+[1]), (b"",)),
        ):
            source = t/f"{name}.krmach"
            source.write_bytes(raw)
            old, new = t/f"{name}-old", t/f"{name}-new"
            run(REF, source, old)
            run(CLI, "ssa-cfg-build", source, new, "--baseline")
            for data in inputs:
                a, b = (run(p, "x", "y", data=data, check=False) for p in (old, new))
                assert (a.returncode, a.stdout, a.stderr) == (b.returncode, b.stdout, b.stderr), name
        # Corrupt HIR argument count, operand identity, or trailer length.
        arg_at = hir.index(b"KRHARG28")
        malformed_hir = (
            hir[:arg_at+8] + struct.pack("<I", 65536) + hir[arg_at+12:],
            hir[:arg_at+12] + b"\xff\xff" + hir[arg_at+14:],
            hir[:arg_at+13],
        )
        for i, data in enumerate(malformed_hir):
            invalid = t/f"malformed-{i}.krhir"
            invalid.write_bytes(data)
            result = run(CLI, "ssa-cfg-build", invalid, t/"bad", check=False)
            assert result.returncode == 2 and not (t/"bad").exists()
        oversized = t/"oversized.kru"
        oversized.write_text("fn main()->i32 {var x:i32=0;\n"
                             + "x+=1;\n"*5300 + "ret x;}\n")
        run(CLI, "ssa-cfg-build", oversized, t/"large")
        assert run(t/"large", check=False).returncode == 180
        pressure = t/"pressure.kru"
        names = [f"v{i}" for i in range(750)]
        pressure.write_text("fn main()->i32 {var i:i32=0; var sum:i32=0;\n"
                            + "".join(f"var {name}:i32=getc();\n" for name in names)
                            + "while i<2 {\n" + "".join(f"{name}+=1;\n" for name in names)
                            + "i+=1;}\n" + "".join(f"sum+={name};\n" for name in names)
                            + "ret sum;}\n")
        run(CLI, "wide-build", pressure, t/"pressure")
        assert run(t/"pressure", data=bytes(750), check=False).returncode == 1500 % 256
        existing = t/"protected"
        existing.write_bytes(b"keep")
        assert run(CLI, "ssa-cfg-build", src, existing, check=False).returncode == 2
        assert existing.read_bytes() == b"keep"
        for bad in ("tests/r216/reject_moved_from.kru", "tests/r218/invalid_syscall_unstaged.raw"):
            assert run(CLI, "ssa-cfg-build", bad, t/"bad", check=False).returncode == 2
            assert not (t/"bad").exists()
        generated = randomized_control_flow(t)
        print(f"R228 CFG lowering: 17 loop inputs, {2*len(cases)} inherited executable pairs, "
              f"{generated} independent generated-program results, typed IR and rejection gates passed")


if __name__ == "__main__":
    main()
