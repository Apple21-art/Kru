"""Compare warm whole-program costs for table hits, misses and mixed input."""
import argparse
import json
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "benchmarks/r307"))
import recursion

CASES = {"weighted_iterative": 9, "weighted_mixed": 28, "weighted_misses": 57}
KERNELS = {}
for name, start in CASES.items():
    ks, km, cs, cm = recursion.KERNELS["weighted_iterative"]
    KERNELS[name] = (ks, km.replace("9+(", f"{start}+("), cs, cm.replace("9+(", f"{start}+("))
ks,km,cs,cm = KERNELS["weighted_misses"]
KERNELS["weighted_masked"] = (ks.replace("i<n","i<(n&31)"),km,
                              cs.replace("i<n","i<(n&31u)"),cm)
CASES["weighted_masked"] = 57
for name in ("weighted_logarithmic", "weighted_recursive", "tail_accumulator"):
    if name in recursion.KERNELS:
        KERNELS[name] = recursion.KERNELS[name]


def oracle(name, byte):
    if name not in CASES:
        return recursion.oracle(name, byte)
    start = CASES[name]
    values = [7, 20]
    for _ in range(2, start + 8):
        values.append((5 * values[-1] + 3 * values[-2]) & 0xffffffff)
    x = byte & 255
    for _ in range(8192):
        permutation = (x >> 19) & 7
        for j in range(8):
            x = ((x * 33) ^ values[(start + (permutation ^ j)) & (31 if name=="weighted_masked" else 0xffffffff)]) & 0xffffffff
    return x


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rounds", type=int, default=25)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if args.rounds < 1:
        parser.error("positive round count required")
    with tempfile.TemporaryDirectory(prefix="kru308-score-") as tmp:
        result = recursion.old.suite.base.compare(Path(tmp), args.rounds, "r307", KERNELS,
                                                 oracle, recursion.old.suite.memory_at_input)
    result["weighted_input_counts"] = {name: {str(i): 8192 for i in range(a, a + 8)} for name, a in CASES.items()}
    args.output.write_text(json.dumps(result, indent=2) + "\n")
