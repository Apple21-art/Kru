#!/usr/bin/env python3
"""Seeded, grammar-valid scalar CFG differential programs; developer oracle only."""
from pathlib import Path
import argparse
import hashlib
import json
import random
import cfg_oracle as native

ROOT = Path(__file__).resolve().parents[2]
SEED = 0x82CF6


def program(typ, rng):
    nodes = []
    lines = ["pub fn main()->i32 {ret 0}", f"fn tested(c:i32,x:{typ})->{typ} {{",
             f"var a:=x", f"var b:=1{typ}", f"var factor:=0{typ}", "var i:i32:=0i32"]
    for cycle in range(2):
        yes, no = rng.choice([0, 1, 3, "x"]), rng.choice([0, 1, 3, "x"])
        mask = 1 << cycle
        show = lambda v: v if isinstance(v, str) else str(v)+typ
        lines += [f"if (c & {mask}i32) != 0i32 {{", f"factor = {show(yes)}", "} else {",
                  f"factor = {show(no)}", "}", "a = a * factor"]
        nodes.append(("branch", mask, yes, no))
        for _ in range(3):
            dst = rng.choice(["a", "b", "factor"])
            op = rng.choice(["+", "-", "*", "&", "^", "|"])
            left, right = rng.choice(["a", "b", "factor", "x", 0, 1]), rng.choice(["a", "b", "factor", "x", 0, 1])
            lines.append(f"{dst} = {show(left)} {op} {show(right)}")
            nodes.append(("assign", dst, op, left, right))
        count = rng.randrange(1, 4)
        update = rng.choice(["keep", "increment", "zero", "one"])
        lines += ["i = 0i32", f"while i < {count}i32 {{", "a = a * factor + b", "b = b ^ a"]
        if update == "increment":
            lines.append(f"factor += 1{typ}")
        elif update in ("zero", "one"):
            lines.append(f"factor = {int(update == 'one')}{typ}")
        lines += ["i += 1i32", "}"]
        nodes.append(("loop", count, update))
    lines += ["ret a ^ b ^ factor", "}"]
    return "\n".join(lines)+"\n", nodes


def model(typ, nodes, c, x):
    state = {"a": x, "b": 1, "factor": 0, "x": x}
    def val(v):
        return state[v] if isinstance(v, str) else v
    for node in nodes:
        if node[0] == "branch":
            _, mask, yes, no = node
            state["factor"] = val(yes if c & mask else no)
            state["a"] = native.normalize(state["a"]*state["factor"], typ)
        elif node[0] == "assign":
            _, dst, op, left, right = node
            a, b = val(left), val(right)
            result = {"+": lambda: a+b, "-": lambda: a-b, "*": lambda: a*b,
                      "&": lambda: a & b, "^": lambda: a ^ b, "|": lambda: a | b}[op]()
            state[dst] = native.normalize(result, typ)
        else:
            _, count, update = node
            for _ in range(count):
                state["a"] = native.normalize(state["a"]*state["factor"]+state["b"], typ)
                state["b"] = native.normalize(state["b"] ^ state["a"], typ)
                if update == "increment":
                    state["factor"] = native.normalize(state["factor"]+1, typ)
                elif update in ("zero", "one"):
                    state["factor"] = int(update == "one")
    return native.normalize(state["a"] ^ state["b"] ^ state["factor"], typ)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--programs-per-type", type=int, default=128)
    ap.add_argument("--json", type=Path, default=ROOT/"docs/verification/r82/random-cfg.json")
    args = ap.parse_args()
    rng = random.Random(SEED)
    folder = ROOT/"build/r82/random-corpus"
    folder.mkdir(parents=True, exist_ok=True)
    cases, calls, rows = 0, 0, []
    for typ in native.CTYPES:
        width = int(typ[1:])
        edges = [native.normalize(v, typ) for v in (0, 1, 2, 3, (1 << (width-1))-1,
                                                  1 << (width-1), (1 << width)-2, (1 << width)-1)]
        for index in range(args.programs_per_type):
            text, nodes = program(typ, rng)
            (folder/f"{typ}-{index:04d}.kru").write_text(text)
            hir = native.stage(native.FRONT, text.encode(), "--typed")
            old = native.stage(native.OLD, hir)
            new = native.stage(native.NEW, hir)
            old_image = native.stage(native.MACHINE, native.stage(native.OLD, old))
            new_image = native.stage(native.MACHINE, native.stage(native.NEW, new))
            values = [(c, x) for c in (-3, 0, 1, 2, 3, 4, 5, 7) for x in edges]
            values += [(rng.randrange(-100, 100), native.normalize(rng.getrandbits(width), typ)) for _ in range(16)]
            calls += native.run_native_pair(old_image, new_image, typ, values, lambda c, x: model(typ, nodes, c, x))
            cases += 1
            rows.append({"type": typ, "index": index, "source_sha256": hashlib.sha256(text.encode()).hexdigest(),
                         "hir_records": int.from_bytes(hir[12:16], "little"), "ssa_changed": old != new,
                         "calls": len(values)*2})
        print("PASS random CFG", typ, args.programs_per_type, "programs", flush=True)
    report = {"revision": "R82", "seed": SEED, "programs": cases, "native_calls": calls,
              "changed_ssa": sum(r["ssa_changed"] for r in rows), "results": rows,
              "scope": "seeded scalar grammar subset, not the Codex 100k-program gate"}
    args.json.parent.mkdir(parents=True, exist_ok=True)
    args.json.write_text(json.dumps(report, indent=2)+"\n")
    print("Random CFG oracle PASS:", cases, "programs,", calls, "full-width calls")


if __name__ == "__main__":
    main()
