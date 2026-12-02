# Function-level Machine IR inspection

The Working Kit adds `tools/development/inspect_machine.py`. The function filter follows Go's `GOSSAFUNC` technique of narrowing a compiler view to one function. Kru's view is the Machine IR exported by the native CLI. The binary format stores zero-based function ordinals and places the entry function at index 0. [Go SSA inspection](https://go.dev/src/cmd/compile/internal/ssa/README) · [Compiler research](../competitor-compilers.md)

Run from the Working Kit root with Python 3.10 or newer.

```sh
./kru typed-machine examples/showcase/04_control_flow.kru /tmp/control.machine
python3 tools/development/inspect_machine.py /tmp/control.machine --function 1
python3 tools/development/inspect_machine.py /tmp/control.machine --function 1 --records
python3 tests/r167/compiler_inspect.py -v
```

The first inspection selects the 21-record `gcd` body. Both peak live-in and peak live-out are four virtual registers. Record 10 conditionally exits to 20 and record 19 jumps back to 6. [Complete summary output](example-gcd.json)

Without `--function`, the report covers all functions. Each summary gives the module-wide start offset, function size and argument count, typed signature when available, opcode counts, CFG reachability, branch targets, direct callees and virtual-register liveness. Branch targets and successor records are function-relative. Call targets are module-wide function ordinals. `--records` adds explicit uses, definitions and successors with live-in/out counts, plus the unmodified immediate from the wire. A `null` liveness count marks a CFG-unreachable record. `live_across` counts values needed on both sides of a call, excluding call-defined results.

The inspector reads `KRMACH31`, `KRMACH60`, `KRMACH62` and `KRMAC161`. It bounds the input and checks structural fields across the entire packet, including functions outside the selected view. This covers directory partitions, typed signature witnesses, opcode and register shapes, local branch targets and call indexes, arities and return forms. Errors exit 2 and write diagnostics to stderr. The liveness analysis follows the encoded CFG and counts virtual registers before rematerialization, register allocation and instruction selection. The native Machine stage remains responsible for semantic validation and code generation. [Machine format](../../../../compiler/machine/FORMAT.md) · [R161 backend](../../../R161-BACKEND.md)
