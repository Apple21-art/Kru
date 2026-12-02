#!/usr/bin/env python3
"""Development-only bit-vector obligations for the modeled R79/R82 rules.

This proves mathematical/abstract-transfer lemmas, not the native assembly,
deserializer, CFG fixed-point implementation, or whole compiler correctness.
"""
from pathlib import Path
import argparse
import hashlib
import json
import z3

ROOT = Path(__file__).resolve().parents[2]
OPS = ("add", "sub", "mul", "and", "xor", "or")


def concrete(state, value, initialized):
    if state == 0:
        return z3.BoolVal(True)  # possibly uninitialized or arbitrary initialized value
    if state == 1:
        return z3.And(initialized, value == 0)
    if state == 2:
        return z3.And(initialized, value == 1)
    return initialized


def join(a, b):
    return a if a == b else (0 if 0 in (a, b) else 3)


def transfer(op, a, b, same=False):
    if 0 in (a, b):
        return 0
    if op == "add":
        return b if a == 1 else (a if b == 1 else 3)
    if op == "sub":
        return 1 if same or (a == b == 2) else (a if b == 1 else 3)
    if op == "mul":
        return 1 if 1 in (a, b) else (b if a == 2 else (a if b == 2 else 3))
    if op == "and":
        return a if same else (1 if 1 in (a, b) else (2 if a == b == 2 else 3))
    if op == "xor":
        return 1 if same or (a == b == 2) else (b if a == 1 else (a if b == 1 else 3))
    if op == "or":
        return a if same else (2 if a == b == 2 else (b if a == 1 else (a if b == 1 else 3)))
    raise ValueError(op)


def operation(op, a, b):
    return {"add": lambda: a+b, "sub": lambda: a-b, "mul": lambda: a*b,
            "and": lambda: a & b, "xor": lambda: a ^ b, "or": lambda: a | b}[op]()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--mutate", action="store_true", help="negative control: replace x*1=x with x*1=x+1")
    parser.add_argument("--output", type=Path, default=ROOT/"docs/verification/r82/proofs")
    args = parser.parse_args()
    obligations, queries, results = [], [], []
    for width in (8, 16, 32, 64):
        x, y = z3.BitVecs(f"x{width} y{width}", width)
        xi, yi = z3.Bools(f"xi{width} yi{width}")
        rules = [("add_zero", x+0, x), ("zero_add", 0+x, x), ("sub_zero", x-0, x),
                 ("mul_one", x*1, x+1 if args.mutate else x), ("one_mul", 1*x, x),
                 ("mul_zero", x*0, z3.BitVecVal(0, width)), ("zero_mul", 0*x, z3.BitVecVal(0, width)),
                 ("and_zero", x & 0, z3.BitVecVal(0, width)), ("zero_and", 0 & x, z3.BitVecVal(0, width)),
                 ("xor_zero", x ^ 0, x), ("zero_xor", 0 ^ x, x), ("or_zero", x | 0, x),
                 ("zero_or", 0 | x, x), ("self_sub", x-x, z3.BitVecVal(0, width)),
                 ("self_xor", x ^ x, z3.BitVecVal(0, width)), ("self_and", x & x, x), ("self_or", x | x, x)]
        for name, before, after in rules:
            obligations.append((f"{width}:identity:{name}", before != after))
        for a in range(4):
            for b in range(4):
                # Every value/init state represented by either input is
                # represented by the joined abstraction.
                obligations.append((f"{width}:join:{a}:{b}",
                                    z3.And(z3.Or(concrete(a, x, xi), concrete(b, x, xi)),
                                           z3.Not(concrete(join(a, b), x, xi)))))
                for op in OPS:
                    before = z3.And(concrete(a, x, xi), concrete(b, y, yi))
                    out = concrete(transfer(op, a, b), operation(op, x, y), z3.And(xi, yi))
                    obligations.append((f"{width}:transfer:{op}:{a}:{b}", z3.And(before, z3.Not(out))))
            for op in OPS:
                out = concrete(transfer(op, a, a, True), operation(op, x, x), xi)
                obligations.append((f"{width}:same:{op}:{a}", z3.And(concrete(a, x, xi), z3.Not(out))))
    for name, counterexample in obligations:
        solver = z3.Solver()
        solver.set(timeout=10000)
        solver.add(counterexample)
        answer = solver.check()
        if answer != z3.unsat:
            raise AssertionError((name, str(answer), str(solver.model()) if answer == z3.sat else solver.reason_unknown()))
        queries.append(f"; {name}\n(reset)\n"+solver.to_smt2())
        results.append({"obligation": name, "result": "unsat"})
    # Known-wrong identity/join must produce counterexamples. This prevents
    # vacuous success from a harness that always returns unsat or false input.
    x = z3.BitVec("negative_x", 32)
    controls = []
    wrong_join = z3.And(concrete(2, x, z3.BoolVal(True)), z3.Not(concrete(1, x, z3.BoolVal(True))))
    for name, condition in [("wrong_mul_one", x*1 != x+1),
                            ("wrong_join_zero_one", wrong_join)]:
        solver = z3.Solver()
        solver.add(condition)
        assert solver.check() == z3.sat, name
        controls.append({"name": name, "result": "sat", "model": str(solver.model())})
    args.output.mkdir(parents=True, exist_ok=True)
    smt = "\n".join(queries)
    (args.output/"obligations.smt2").write_text(smt)
    report = {"revision": "R82", "solver": z3.get_version_string(), "widths": [8, 16, 32, 64],
              "proved_obligations": len(results), "results": results, "negative_controls": controls,
              "smt_sha256": hashlib.sha256(smt.encode()).hexdigest(),
              "model_source_sha256": hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
              "native_sources": {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest()
                                 for p in (ROOT/"compiler/ssa/cfg_bricks.S", ROOT/"compiler/ssa/ssa37.S")},
              "scope": "modeled identities, lattice join and arithmetic transfers; not native/CFG/compiler verification"}
    (args.output/"results.json").write_text(json.dumps(report, indent=2)+"\n")
    print("Bit-vector proofs PASS:", len(results), "unsat obligations;", len(controls), "sat negative controls")


if __name__ == "__main__":
    main()
