# R219 — Checked FD I/O and unified native command routing

R219 extends the R218 production **assembly-only** Linux x86-64 wide compiler.
The two new operations reuse the R213 revocable descriptor and R193 signed
64-bit bounds checks, without exposing a raw buffer pointer or adding a VM,
libc dependency, garbage collector, or generated runtime library.

## New source-level operations

```kru
fn main()->i32 {
  own data:buffer=buf64(32);
  let n:i64=readfd64(data,0,4);
  if n!=4 {ret 1;}
  let written:i64=writefd64(data,2,n);
  if written!=n {ret 2;}
  ret 0;
}
```

| Opcode | Signature | Typed Machine wire fields |
| --- | --- | --- |
| 104 | `readfd64(buffer,fd:i64,count:i64)->i64` | `dst:i64, a:buffer, b:i64 fd, imm low16: i64 count virtual ID; high16 zero` |
| 105 | `writefd64(buffer,fd:i64,count:i64)->i64` | Same |

Semantics:

- Both validate the buffer descriptor/root revocation state and ensure
  `0 <= count <= view length` before calling Linux `read(2)` or `write(2)`.
  These checks trap with exit status **101**. They work on nested views and
  borrowed arguments without changing buffer ownership or FD ownership.
- A valid request is capped to the Linux kernel's maximum single transfer
  (`0x7ffff000` bytes). A partial transfer returns its actual byte count;
  EOF returns zero. Kernel errors are returned as negative `-errno` values.
- An interrupted syscall (`-EINTR`) with no bytes transferred is retried.
  Other errors are not hidden, and ordinary partial transfers are not retried.
- File descriptors are plain i64 Linux FD numbers, not owned handles. Callers
  must manage the FD lifecycle themselves. Linux `syscall` changes RCX and
  R11; the emitted loop does not depend on either surviving the kernel call.
- Both operations are mandatory optimizer **effect barriers** regardless of
  whether the result is used. The type verifier checks every operand and
  the reserved immediate bytes. The must-defined verifier, pruning, frame-slot
  coloring and register-allocation scoring all account for the count operand
  encoded in `imm`. No unverified raw IR packets are published as ELFs.
- Only baseline x86-64 instructions are emitted for these operations. Linux
  x86-64 remains the only generated target; this is not general C FFI.

## Driver parity fix

The R218 `kru build` and `kru check` commands rejected valid R218
`linux_syscall` programs, despite acceptance by `kru wide-build`.
The narrow frontend's diagnostic was `undefined function`, which the
R184 wide-fallback classifier did not recognize. R219 adds a narrow,
fail-closed retry for that diagnostic, verifies the pinned wide compiler,
and publishes output only when full wide validation succeeds.

The same guarded fallback is now enabled on `unified-build` and
`unified-check`, not only `build` and `check`. A source with a genuinely
undefined function fails both compilers and never publishes an ELF. The
legacy R184 regression retains its historical narrow-failure expectation
unless `KRU_UNIFIED_FALLBACK_R219=1` requests the new behavior.

## Reproduce

```sh
sh tools/development/rebuild_r219_native.sh
sh tests/r219/native_multisystem.sh
./kru build tests/r218/linux_syscall6.kru /tmp/works.elf
./kru check tests/r219/roundtrip.kru
```

The new regression suite makes 236 assertions across optimized, debug,
baseline, and combined modes, including invalid typed packets, invalid
source, actual FD bytes, traps on stale aliases and excess lengths, and
first-party CLI routes. All inherited R218–R180 regressions and fixed-point
bootstrap pass. 40 unchanged reference source/mode pairs produce
byte-identical native ELFs relative to R218.

## Open architecture

This work does **not** implement a unified full-language HIR/SSA pipeline,
unrestricted global XMM/GPR register allocation, complete borrow/escape
inference, general SysV aggregate/extern FFI, complete IEEE/libm, ARM/AArch64,
or QEMU cross-generation execution. It is a tested R219 feature release,
not a claim that Kru 1.0 is complete.
