# R179 assembly-only wide-Machine execution fixtures

All `.S` files are input packets written in GNU assembler syntax, using
`.ascii`, `.long`, `.word`, `.byte`, `.rept` and `.zero` to serialize the
versioned wide Machine record format. They do not use Python.

To build a fixture packet on a development host:

```sh
as --64 -o /tmp/pressure255.o tests/r179/pressure255.S
objcopy --dump-section .rodata=/tmp/pressure255.wmach /tmp/pressure255.o
./kru wide-build /tmp/pressure255.wmach /tmp/pressure255.elf
/tmp/pressure255.elf
printf '%s\n' "$?"
```

Expected *process exit codes* (not stdout text):

| Fixture | Expected | What is checked |
| --- | ---: | --- |
| pressure255 | 128 | 255 live values / no 8-bit re-coloring |
| call16 | 136 | SysV 16-argument scalar call |
| loop | 190 | Backward edge and changing values |
| diamond | 9 | Definitely assigned branch join |
| large_id | 123 | ID 65,534 and dense stack slots |
| f64 | 2 | SSE2 binary64 bit-carrier instructions |
| divoverflow | 101 | Trapping signed `INT64_MIN / -1` |
| udiv_full | 255 | Full-width unsigned quotient |
| divzero | 101 | Trapping division by zero |
| bad_join | compiler rejects (2) | Unassigned value at CFG merge |
| opcodes | compiler rejects (2) | Illegal/mismatched type witness |

`wide-build` will not replace an existing output file. Remove the previous
output before rerunning a fixture. The executable return codes are only the
low eight bits of the scalar `main` result, per Linux process-exit semantics.

For the inherited source compiler, compare `./kru build` and `./kru fast-build`
executables from a simple `.kru` program. These paths are independent of the
new wide Machine emitter and are still bound by the older one-byte IR IDs.
