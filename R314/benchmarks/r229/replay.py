"""Paired CLI, IR replay, and bootstrap measurements for R228 and R229."""
import json
import shutil
import subprocess
import tempfile

from compare import cases, here, measure, new, old, stats


def main():
    raw, summary = {}, {}
    with tempfile.TemporaryDirectory(prefix="kru-r229-replay-") as folder:
        t = Path(folder)
        out = t / "sample"
        images = ((old / "kru", "r228"), (new / "kru", "r229"))
        jobs = {}
        for name in ("tiny", "loop", "straight5300"):
            src = cases[name]
            for op in ("ssa-cfg-build", "emit-hir-ssa"):
                jobs[f"{name}/{op}"] = (op, (src, out), 0)
            for op, cmd, suffix in (("HIR replay", "emit-hir", ".krhir"),
                                    ("Machine replay", "emit-ssa-machine", ".krmach")):
                intermediate = []
                for image, release in images:
                    item = t / f"{name}-{release}{suffix}"
                    subprocess.run([image, cmd, src, item], check=True)
                    intermediate.append(item)
                jobs[f"{name}/{op}"] = (
                    "ssa-cfg-build" if suffix == ".krhir" else "wide-build",
                    tuple((item, out) for item in intermediate), 0)
        for op in ("fast-build", "run", "fast-run"):
            args = (cases["tiny"], out) if op == "fast-build" else (cases["tiny"],)
            jobs[f"tiny/{op}"] = (op, args, 42 if op != "fast-build" else 0)
        for key, (op, args, expected) in jobs.items():
            rows = [[], []]
            remove = out if len(args) == 2 else "-"
            for batch in range(5):
                for i in ((0, 1) if batch % 2 == 0 else (1, 0)):
                    operands = args[i] if key.endswith(" replay") else args
                    rows[i].extend(measure([images[i][0], op, *operands], remove, 9, expected)[1:])
            raw[key], summary[key] = rows, [stats(row) for row in rows]
            print(key, summary[key], flush=True)
        rows = [[], []]
        for image, release in images:
            kit = t / release
            shutil.copytree(image.parent, kit)
            subprocess.run([kit / "kru", "bootstrap"], check=True, stdout=subprocess.DEVNULL)
        for batch in range(5):
            for i in ((0, 1) if batch % 2 == 0 else (1, 0)):
                kit = t / images[i][1]
                rows[i].extend(measure([kit / "kru", "bootstrap"], "-", 9)[1:])
        raw["bootstrap/warm"], summary["bootstrap/warm"] = rows, [stats(row) for row in rows]
        print("bootstrap/warm", summary["bootstrap/warm"], flush=True)
    (here / "replay-results.json").write_text(json.dumps({"raw": raw, "summary": summary}, indent=2) + "\n")


if __name__ == "__main__":
    main()
