# The Kru User Manual

**Version:** v0.4.0-alpha.1 / R314 · **Target:** Linux x86-64 · **License:** MIT

Kru is a native systems programming language and compiler. It is being developed toward a small, independently bootstrappable toolchain with predictable native execution, explicit resource management, and a substantial first-party numerical library. Ordinary supported programs compile to native Linux executables without requiring GCC, Clang, LLVM, an external assembler or linker, a virtual machine, or a garbage collector.

This manual documents the public R314 SDK as it exists today, not the syntax of an older historical compiler or the intended final language. Kru is an alpha: not all compiler routes accept the same programs, and the presence of a runtime object or implementation file does not establish that its interface is usable from arbitrary Kru source. Do not use it where production-grade safety, security or numerical certification is required.

## Contents

1. [Getting started](#1-getting-started)
2. [Compiler commands](#2-compiler-commands)
3. [Writing Kru](#3-writing-kru)
4. [Functions and control flow](#4-functions-and-control-flow)
5. [Arrays and aggregates](#5-arrays-and-aggregates)
6. [Floating-point arithmetic](#6-floating-point-arithmetic)
7. [Buffers, ownership and I/O](#7-buffers-ownership-and-io)
8. [Modules and imports](#8-modules-and-imports)
9. [Standard library](#9-standard-library)
10. [Native runtime libraries](#10-native-runtime-libraries)
11. [Selective mathematics packs](#11-selective-mathematics-packs)
12. [Compiler internals and performance](#12-compiler-internals-and-performance)
13. [Troubleshooting and limits](#13-troubleshooting-and-limits)
14. [Roadmap](#14-roadmap)
15. [Examples and further reference](#15-examples-and-further-reference)
16. [Complete source module inventory](#16-complete-source-module-inventory)

## 1. Getting started

### Requirements and installation

Use a Linux x86-64 machine or a Linux x86-64 WSL2 environment on Windows. The SDK does not currently target Windows PE executables, macOS Mach-O, ARM, or 32-bit x86. Keep the SDK directory and its companion executables, runtime images and modules together; copying only the `kru` binary is not a complete installation.

Download the portable Linux archive from [Releases](https://github.com/Apple21-art/Kru/releases), or clone the repository:

```sh
git clone https://github.com/Apple21-art/Kru.git
cd Kru/sdk
./kru version
./kru help
sha256sum -c SHA256SUMS
```

If using the release archive, extract it and enter `Kru-R314` instead of `Kru/sdk`. The checksum check detects accidental changes relative to the supplied manifest; it is not independent proof of publisher identity. The public version is v0.4.0-alpha.1 and the internal compiler version remains R314.

### Your first program

Create a file named `hello.kru`:

```kru
fn main()->i32 {
    puts("Hello, Kru!\n");
    ret 0;
}
```

From the SDK directory:

```sh
./kru build hello.kru /tmp/my-kru-hello
/tmp/my-kru-hello
```

The executable prints `Hello, Kru!`. `main` returns a process exit status. By convention, zero indicates success; some distributed examples deliberately return 19 when their checks pass. A shell only exposes a process status, not an arbitrary full-width numeric result.

Use fresh output filenames. A compiler may reject an existing destination rather than overwrite it. Never point a build at a source file or an important existing executable.

### SDK layout

| Location | Contents |
| --- | --- |
| `sdk/kru` | Public compiler driver |
| `sdk/compiler/` | Pinned executable and encoded compiler images |
| `sdk/stdlib/` | 93 importable source modules |
| `sdk/examples/` | Entry-point programs and tutorials |
| `sdk/runtime/` | Native object families and selective mathematics packs |
| `sdk/include/` | Public C-compatible native ABI headers |
| `sdk/docs/` | Historical math and pack interface documentation |
| `source/` | Curated implementation sources; not a standalone rebuild kit |
| `docs/` | Engineering report and release-level documentation |

## 2. Compiler commands

All examples below assume the current directory is the SDK. `SOURCE` denotes a source file, and `OUT` is a fresh output path. Run `./kru help` for the installed driver's exact options.

### Everyday commands

| Command | Purpose |
| --- | --- |
| `./kru version` | Display compiler version. |
| `./kru help` | Show command syntax and capabilities. |
| `./kru doctor` | Show platform and toolchain information. |
| `./kru build SOURCE OUT` | Ordinary stable compilation route. |
| `./kru fast-build SOURCE OUT` | Alternative existing stable build entry point. |
| `./kru check SOURCE` | Check source without publishing an executable. |
| `./kru run SOURCE OUT -- ARGS...` | Build and execute; forward program arguments. |
| `./kru fast-run SOURCE OUT -- ARGS...` | Alternate build-and-run entry point. |
| `./kru unified-build SOURCE OUT` | Try supported verified native/wide routes and fallback as needed. |
| `./kru unified-check SOURCE` | Check supported routes without ELF publication. |
| `./kru cfg-native SOURCE OUT` | Strict typed CFG/SSA native backend; strongest documented fixed-array path. |
| `./kru cfg-native SOURCE OUT --stack-only` | Strict native stack-only allocation reference. |
| `./kru wide-native SOURCE OUT` | Mature direct typed IR32 native lowering. |
| `./kru wide-build SOURCE OUT` | Wide frontend and backend, including supported buffer/floating-point programs. |
| `./kru wide-check SOURCE` | Check the wide source or Machine IR route. |
| `./kru ssa-check SOURCE` | Verify supported SSA, dominance and effect ordering without output. |

Use `build` for a simple first program, `cfg-native` for integer CFG/SSA and fixed-array programs, and `unified-build` or `wide-native` for features beyond strict lowering. A successful fallback is not proof the strict backend supports the same feature. Treat diagnostics as meaningful rather than assuming a different route implements an identical contract.

### Code generation options

- `build`, `fast-build` and `unified-build` accept `--speed` before the input, for compact native code and selected calling/frame optimizations. The name does not guarantee a speed improvement in every program.
- The same build commands accept `--compact` for packed ELF layout, subject to the backend's layout restrictions; `machine-build`, `fnir-build` and `link` also expose this option.
- `wide-build` supports `--debug`, `--legacy`, `--scalar-loops`, `--baseline`, `--aggressive-loops`, `--no-unroll` and `--no-vector`. Use the last two to isolate loop transformations; do not assume they apply to every command.
- `wide-native` and several SSA build variants accept `--baseline`. Use the baseline path when investigating ISA differences.

```sh
./kru build --speed examples/hello.kru /tmp/kru-speed
./kru cfg-native examples/arrays.kru /tmp/kru-array
/tmp/kru-array
echo $? # 19
```

### Compiler inspection and lower-level commands

These are useful for exploring Kru's output and debugging the compiler. Wire formats and experimental commands are not stable public interchange standards.

| Command family | Purpose |
| --- | --- |
| `source-hir`, `source-ssa`, `source-machine` | Emit the corresponding source pipeline stages. |
| `typed-hir`, `typed-ssa`, `typed-machine`, `typed-fnir` | Emit typed pipeline stages. |
| `emit-hir`, `emit-hir-ssa` | Inspect wide HIR and SSA. |
| `emit-ir` | Produce verified typed Machine IR (`.krmach`). |
| `emit-ir32` | Emit typed 32-bit-record transport (`.krir32`); this is not a 32-bit machine-code target. |
| `inspect-ir32 PACKET` | Structural inspection, not a proof of arbitrary semantic correctness. |
| `emit-cfg-ssa` | Emit canonical strict SSA graph (`.kssa`). |
| `emit-cfg-alloc` | Audit physical location assignment (`.kreg`), optionally `--stack-only`. |
| `emit-cfg-loops` | Audit recognized loop summaries (`.klop`). |
| `emit-ssa`, `emit-ssa-effects` | Legacy SSA value and typed effect graphs. |
| `emit-ssa-machine` | Emit verified SSA-to-Machine representation. |
| `ssa-build`, `ssa-opt-build`, `ssa-effect-opt-build`, `ssa-cfg-build`, `ssa-lower-build` | Legacy/transition build routes with different verification and optimization passes. |
| `ssa-wide-native`, `ssa-pair-native`, `ssa-dce-native`, `ssa-edge-native` | Specialized SSA-native routes; DCE is experimental and edge route emits an audit manifest. |
| `hir-ssa`, `ssa-machine`, `machine-build`, `fnir-machine`, `fnir-build` | Lower or build existing pipeline representations. |
| `object SOURCE OUT.o`, `link OUT.elf IN.o [IN2.o...]` | Native object production and linking, subject to format, symbol and capacity limitations. |
| `seed-build`, `image-build` | Reconstruct compiler images from their respective inputs. |
| `bootstrap`, `native-bootstrap` | Bootstrap/image verification entry points. |
| `runtime list`, `runtime object NAME OUT.o` | Enumerate and reconstruct registered native libraries. |
| `numeric`, `numeric41` | Native streaming numerical CLI; consult the numeric runtime guide for operation and file formats. |

Most emit/build commands take `IN OUT`; some accept typed packets instead of source. Check `help` for each accepted representation. For example:

```sh
./kru emit-ir32 examples/arrays.kru /tmp/arrays.krir32
./kru inspect-ir32 /tmp/arrays.krir32
./kru cfg-native /tmp/arrays.krir32 /tmp/arrays-from-ir
```

The driver also recognizes optional developer commands such as `test`, `examples`, `bench`, `conformance`, `audit`, `unified-test`, `capacity-test` and `verify`. The public SDK does not include the full Working Kit needed for those workflows. Do not install Python expecting that alone to restore the missing development files.

## 3. Writing Kru

### Statements and declarations

```kru
fn main()->i32 {
    let limit:i32 = 10;
    var value:i32 := 2;
    value += limit;
    assert_equal(value,12);
    ret 0;
}
```

- `fn` declares a function; `pub fn` marks a public function in supported source/module paths.
- `let` declares an immutable binding and `var` a mutable one. Type inference with `:=` is demonstrated in the supplied examples; typed declarations are also supported.
- `ret` returns a value. It is not spelled `return`.
- `//` starts a line comment.
- A completed statement can end in a newline in the R314 wide frontend. Separate statements on one line with semicolons. The semicolon in `[i32;4]` is part of the type and cannot be replaced by a newline.
- Braces delimit function bodies, control flow and standalone lexical scopes.

### Scalar types

| Type | Meaning | Range or representation |
| --- | --- | --- |
| `i8`, `i16`, `i32`, `i64` | Signed integers | Two's-complement, corresponding width |
| `u8`, `u16`, `u32`, `u64` | Unsigned integers | 0 through 2^width − 1 |
| `bool` | Boolean | Logical true/false in supported typed source |
| `f64` | Native floating point in the wide path | IEEE 754 binary64 |
| `buffer` | Opaque checked byte-buffer handle | Not a raw C pointer |
| `[T;N]` | Fixed-size scalar array | R314: T = i32/u32/i64/u64, N = 1–16 |

Narrow and wide paths have different type coverage. `i128`, `u128`, arbitrary-width scalar types, a general `str` type and the full historical type system are not established public R314 features. Multiword arithmetic is available separately through native libraries.

### Integer literals, operations and conversions

```kru
fn main()->i32 {
    var x := 0xffff_ffffu32;
    x += 1u32;
    assert_equal(x,0u32);
    let y := cast<u64>(x) + 5_000_000_000u64;
    assert_equal(y,5_000_000_000u64);
    ret 0;
}
```

Decimal literals, hexadecimal literals and digit separators are demonstrated by the SDK. Use suffixes such as `u32`, `i64` and `u64` to make the intended width explicit. Unsuffixed literals are context dependent. Supported arithmetic includes addition, subtraction, multiplication, division and remainder; comparisons include `==`, `!=`, `<`, `<=`, `>` and `>=`. Bitwise operations include `&`, `|`, `^`, `<<` and `>>`. Logical `&&`/`||` short-circuit in the demonstrated source profile. Parenthesize mixed expressions rather than relying on an undocumented full precedence table.

Conversions between distinct scalar types require attention to width and range. `cast<T>(value)` is demonstrated for checked integer conversions in stable source; do not assume every cast works in every wide route. Unsigned wrapping is demonstrated; use the explicit wrapping, saturating or widening library APIs when that behavior is part of the algorithm. Do not assume all signed overflow or invalid division behavior matches C or Rust.

### Constants and compile-time expressions

```kru
const BASE:i64 := comptime { -5_000_000_000 }
const MASK:u32 := comptime { (1 << 16) - 1 }
pub fn main()->i32 {
    assert_equal(BASE + 5_000_000_042i64,42i64)
    assert_equal(MASK,65535u32)
    ret 0
}
```

The stable source examples demonstrate typed compile-time constants, arithmetic and layout queries. `size_of<T>()`, `align_of<T>()` and `offset_of<T>(field)` can evaluate declared layouts at compile time. Layout support does not imply that the same type has a runtime representation or a C ABI. See `03_compile_time_layout.kru` and `07_signed_constants.kru`. A general unrestricted compile-time interpreter or reflection system is not guaranteed by these examples.

## 4. Functions and control flow

Functions have typed parameters and return values. Calls can be direct, nested or recursive within supported scalar signatures.

```kru
fn factorial(n:u64)->u64 {
    if n <= 1u64 { ret 1u64 }
    ret n * factorial(n - 1u64)
}
pub fn main()->i32 {
    assert_equal(factorial(12u64),479_001_600u64)
    ret 0
}
```

Use `if`/`else`, `while`, `loop`, `break` and `continue` for control flow. For example, the following sums the odd integers 1–9:

```kru
pub fn main()->i32 {
    var sum := 0;
    var n := 0;
    loop {
        n += 1;
        if n > 10 { break; }
        if (n & 1) == 0 { continue; }
        sum += n;
    }
    assert_equal(sum,25);
    ret 0;
}
```

The wide frontend also implements half-open counted ranges of the form `for i in start..end { ... }`. The start and end are evaluated once, the loop index is immutable, and `continue` advances the index. The implementation documents i32, i64 and u64 range tags. Do not assume general iterator, reference or collection traversal support.

`assert(condition)`, `assert_equal(actual,expected)` and `panic()` appear in distributed examples. Use them to test invariants and examples. Deep recursion consumes native resources; tail-call optimization is limited to recognized ABI-safe cases, not guaranteed for every recursive function.

## 5. Arrays and aggregates

### Fixed-size arrays (R314)

This is the new R314 fixed-array interface, not the general array system planned for Kru.

```kru
fn sample(xs:[i32;4],n:i32)->i32 {
    var copy:[i32;4] := xs;
    copy[2] += n;
    ret xs[2] + copy[2] + copy.len;
}
fn main()->i32 {
    var data:[i32;4] := [10,11,12];
    data[1] = 30;
    let result:i32=sample(data,data[1]);
    if result==58 {ret 19;}
    ret 7;
}
```

This is the shipped `examples/arrays.kru`. Compile with `cfg-native` and expect status 19. Typed literals can zero-fill remaining elements: `data` starts with `[10,11,12,0]`. Arrays support inferred literals, value copies, value parameters, `.len`, element mutation and expression elements. Passing an array by value creates an independent flattened value, not a reference to the original.

- Length: 1–16; element types: i32, u32, i64, u64.
- Literal indexing can be resolved at compile time. Runtime indexing uses i32 and is checked. Negative and out-of-range indices terminate with status 101 and `kru: array index out of bounds`.
- A runtime store validates the index before evaluating its right-hand side. Compound assignment evaluates the index once.
- An array argument occupies one physical scalar argument slot per element; the combined call ceiling is 16 slots in this path.
- Runtime selection still uses comparisons among scalar locations, rather than ordinary packed dynamically addressed storage.

**Not supported by this feature:** nested arrays, array returns, array references, general typed array slices and reference iteration. Byte-buffer views in chapter 7 are a different interface.

### Structs and aggregate lowering

Kru's wide compiler contains bounded nominal aggregate support: locally constructed flat structs, scalar field reads, internal by-value parameters and a limited checked pair-return path. Implementation limits include up to 16 scalar fields in the flat representation, and the flattened argument ceiling. The strict path and mature IR32 path need not accept the same aggregate forms.

The stable source layout example demonstrates this declaration:

```kru
struct Header {
    tag: u8
    payload: u64
    flags: u16
}
```

The `03_compile_time_layout.kru` example also declares a nested layout containing an array of headers. That is compile-time layout evidence only, not proof of arbitrary nested runtime structs or arrays. Wide aggregate implementation files document nominal literals of the form `Type { field: expression, ... }`, but construction, composition, escaping values and return signatures are restricted. Do not infer general C-compatible packing, mutable struct semantics, unions, payload enums or a complete aggregate ABI. Inspect the relevant wide source path and check each program using your intended backend.

## 6. Floating-point arithmetic

### Native wide f64

The native wide frontend exposes binary64 arithmetic, comparisons and explicit conversion/bit operations. This is separate from the older real-math modules, which accept u64 bit encodings.

| Operation | Purpose |
| --- | --- |
| `float64(i32)`, `float64i64(i64)`, `float64u64(u64)` | Convert an integer value to binary64. |
| `trunci64(f64)`, `truncu64(f64)` | Truncate to an integer; verify range first. |
| `f64bits(u64)`, `bits64(f64)` | Reinterpret binary64 bits without numerical conversion. |
| `sqrt64(f64)` | Native square root. |
| `abs64`, `copysign64` | Magnitude and sign operations. |
| `isnan64`, `isinf64`, `isfinite64`, `signbit64` | Floating-point classification. |
| `isnormal64`, `issubnormal64`, `iszero64` | Additional classification. |
| `nextup64`, `nextdown64`, `totalorder64` | Adjacent values and total-order operation. |
| `fpgetround()`, `fpsetround(i32)`, `fpflags()`, `fpclearflags()` | Native MXCSR rounding and exception status controls. |

Illustrative wide-source program using explicit conversions, not decimal floating literals:

```kru
fn main()->i32 {
    let a:f64 = float64(9);
    let b:f64 = sqrt64(a);
    if b == float64(3) {ret 0;}
    ret 1;
}
```

Try `wide-native` or `wide-build` rather than assuming strict integer CFG lowering supports f64. The exact floating environment matters; do not change rounding mode or enable flush-to-zero casually. The source math library's accuracy observations assume round-to-nearest-even, gradual underflow and masked exceptions. Hardware floating-point results are not exact real arithmetic.

### Binary64 bit-carrier math

```kru
use std::math::real160::roots as roots;
pub fn main()->i32 {
    let five := roots::hypot(4613937818241073152u64,4616189618054758400u64)
    assert_equal(five,4617315517961601024u64)
    ret 0
}
```

The inputs are IEEE 754 bit encodings of 3.0 and 4.0, not the integers interpreted as numerical floating values. The result encodes 5.0. This example is distributed as `18_real_math.kru`. When the selected route supports both interfaces, `bits64` and `f64bits` bridge the bit representation and f64 values. See [real mathematics](sdk/docs/math160-real.md) for precise domains, NaN behavior, rounding assumptions and tested error tolerances.

## 7. Buffers, ownership and I/O

The wide source frontend supports checked native byte buffers, not a general pointer or typed slice abstraction.

| Operation | Meaning |
| --- | --- |
| `buf(len)` / `buf64(len:i64)` | Allocate byte storage. |
| `buflen(b)` / `buflen64(b)` | Buffer length. |
| `get(b,index)` / `get64(b,index:i64)` | Read a byte. |
| `set(b,index,byte)` / `set64(b,index:i64,byte:i32)` | Write a byte. |
| `b[index]` | Checked source byte indexing in the supported wide profile. |
| `subbuf(b,offset,count)` / `subbuf64(b,offset:i64,count:i64)` | Bounded zero-copy byte view. |
| `fillbuf(b,byte,count)` / `fillbuf64(b,byte,count:i64)` | Fill a bounded region. |
| `copybuf(dst,src,count)` / `copybuf64(dst,src,count:i64)` | Copy bytes; do not assume undocumented overlap behavior. |
| `releasebuf(owner)->i32` | Release root storage and revoke associated aliases/views. |
| `readbuf(b,count)` / `readbuf64(b,count:i64)` | Input into a buffer. |
| `writebuf(b,count)` / `writebuf64(b,count:i64)` | Output from a buffer. |
| `readfd64(b,fd:i64,count:i64)` / `writefd64(b,fd:i64,count:i64)` | Checked file-descriptor I/O; i64 result, negative errno or partial count possible. |

Use counts in bytes, validate indexes and lengths, and handle partial I/O and errors. Releasing a root revokes its nested views; subsequent use of a revoked handle traps with status 101. A view does not own the backing allocation. Small metadata tombstones remain to enable revocation checks.

### Ownership and scope cleanup

The wide driver documents these forms:

```kru
own name:buffer=buf(N)
own other:buffer=moveown(name)
```

```kru
fn make()->own buffer {own x:buffer=buf(16); ret moveown(x);}
fn take(own x:buffer)->i32 {ret x[0];}
```

`own` expresses a scope-bound buffer owner; `moveown` transfers that ownership instead of duplicating it. Owned buffer parameters and return values have checked transfer paths. `defer releasebuf(buffer);` and `defer function(args...);` provide LIFO cleanup on supported scope exits. Use a single coherent ownership strategy: do not manually release an owned resource and then arrange another release through a defer or scope cleanup. Scope cleanup is not garbage collection and does not imply a complete Rust-style borrow checker.

### Console and raw OS interfaces

`putc(i32)`, `puts(literal)` and `getc()` are the driver's simple console primitives. `puts` supports a literal string; this does not establish arbitrary runtime strings or formatting facilities. File-descriptor buffer I/O is preferable to raw syscalls for byte buffers.

`linux_syscall(number:i64, ... up to six i64 arguments)->i64` exposes the raw Linux x86-64 syscall ABI in the wide path. It is unsafe, returns negative errno on Linux syscall errors, has no libc abstraction and does not turn opaque buffer handles into valid raw pointers. Know the relevant OS contract before calling it. General source-to-C FFI, portable file/network/process APIs and unrestricted pointer access are not established R314 interfaces.

## 8. Modules and imports

Kru source libraries are compiled through the native compiler. The standard library is shipped as source with a pinned resolver inventory; editing pinned modules may invalidate integrity checks. Local libraries can live under a `libs/` directory beside the consuming entry point.

```kru
use std::math::u64::bitops::popcount as count;
pub fn main()->i32 {
    assert_equal(count(18446744073709551615u64),64u32);
    ret 0;
}
```

The SDK demonstrates several styles: importing a single function, aliasing a module, using `alias::function(...)`, and older examples using dotted qualification. Follow the form used by the relevant module. A whole directory import may consume substantially more compiler capacity than an individual module.

The shipped `06_local_library` example has this structure:

```text
main.kru
libs/
    physics/
        mod.kru
        motion.kru
```

Its entry point imports `use physics as p;` and `use p::motion as motion;`, then calls `p.kinetic_energy(2,8)` and `motion.triple_speed(7)`. Read the complete example for resolver conventions. No separate manifest is needed for that example. A general package registry, semantic-versioned dependency resolution or package manager is not part of the documented public SDK.

## 9. Standard library

R314 ships 93 importable `.kru` modules. These are source modules, not 93 independent algorithms; some are compatibility wrappers or internal helpers. The complete module inventory is in chapter 16. The module source and the linked API guides define the precise signatures, sentinels and preconditions. Import only what you need.

### Integer arithmetic and bit operations

| Namespace (under `std::math`) | Available families |
| --- | --- |
| `int`, `int::*` | Minimum, maximum, sign, ordered clamp, wrapping absolute value, square and nonnegative power. |
| `i32::*`, `i64::*` | Absolute differences, division helpers, integer square root, powers, saturating and wrapping arithmetic; i32 also has widening. |
| `u32::*`, `u64::*` | Absolute differences, affine recurrence advancement, division, integer square root, mean, power, saturating and wrapping arithmetic; u32 has widening, u64 has limb helpers. |
| `u32::bitops::*`, `u64::bitops::*` | Bit length, byte swap, leading/trailing zero count, population count, reversal and rotations. |
| `bits`, `number_theory` | Legacy integer bit and number-theory functions. |

```kru
use std::math::i64::saturating as sat;
use std::math::i64::division as div;
use std::math::u64::isqrt as root;
pub fn main()->i32 {
    assert_equal(sat.add(9223372036854775807i64,1i64),9223372036854775807i64)
    assert_equal(div.div_floor(-7i64,3i64),-3i64)
    assert_equal(div.rem_euclid(-7i64,-3i64),2i64)
    assert_equal(root(18446744073709551615u64),4294967295u64)
    ret 0
}
```

The wide frontend also documents `clz32/64`, `ctz32/64` and `popcnt32/64` intrinsics with runtime dispatch and fallback in supported lowering. `mul_hi_u64(a,b)` provides the exact high 64 bits of an unsigned product in the source number-theory implementation. These do not make u128 a general source scalar type.

### Real mathematics

All inputs and results in this table use binary64 u64 bit carriers unless the particular function declares an integer argument or result. See the [real API guide](sdk/docs/math160-real.md).

| Module under `std::math::real160` | User operations |
| --- | --- |
| `bits` | abs, neg, copysign, is_nan, is_inf, is_finite, is_zero, signbit, ordered_key, minimum, maximum |
| `next` | next_up, next_down, next_after |
| `round` | trunc, floor, ceil, round_even, round_away |
| `scaling` | scalbn, ilogb |
| `cvt` | from_small, to_small |
| `roots` | sqrt, hypot, cbrt |
| `exp` | exp, expm1 |
| `log` | log, log1p, log2, log10 |
| `ipow` | powi |
| `power` | pow, pow_full |
| `trig` | sin, cos, tan, atan, atan2, asin, acos |
| `hyperbolic` | sinh, cosh, tanh, asinh, acosh, atanh |
| `spec` | erf, erfc, normal_cdf, normal_pdf |
| `mix` | clamp, lerp, smoothstep, inverse_lerp |

The `compact`, `reduce` and `trigred` modules and several other functions are implementation helpers, not unrestricted user-level APIs. Trigonometric arguments are radians; the updated real guide documents full finite binary64 forward trig, including large-argument reduction. The legacy `pow` contract is narrower than `pow_full`. Domain errors, signed zero, infinity, NaN, and conversion sentinels differ by operation; consult the guide. Accuracy tests are not proofs of correct rounding for every input.

### Discrete and exact mathematics

Use `std::math::disc160` and its compatibility namespace `std::math::discrete160`.

| Module | Operations |
| --- | --- |
| `disc160::int` | gcd, lcm, ceil_div, floor_log2, isqrt, is_square |
| `disc160::comb` | factorial, fibonacci, binomial, permute, catalan |
| `disc160::mod` | add, sub, mul, pow, inverse modulo u64 |
| `disc160::prime` | Deterministic u64 is_prime |
| `disc160::factor` | Divisor count, totient, encoded Möbius function, bounded certified prime-divisor search |
| `discrete160::*` | Compatibility entry points for combinatorics, divisors, modular arithmetic, number operations and primes |
| `nt164::*` | Lower-level modular reduction, Montgomery arithmetic and rho factor-search helpers with preconditions |

```kru
use std::math::disc160::comb as comb;
pub fn main()->i32 {
    assert_equal(comb::binomial(66u64,33u64),7219428434016265740u64)
    assert_equal(comb::fibonacci(93u64),12200160415121876738u64)
    ret 0
}
```

Exact here means exact within the function's documented domain, not unlimited integer size. Modular arithmetic uses variable-time algorithms and has no cryptographic timing promise. For `mod::inverse`, zero denotes no inverse; modular operations define their zero-modulus sentinels. `factor::bounded(n,seed,budget)` returns 1 for n < 2, 0 for a failed search, or a certified prime divisor of n; zero does not mean prime. `mobius` returns the encoded value μ+1. See [discrete math](sdk/docs/math160-discrete.md) and [number theory](sdk/docs/math164-number-theory.md).

### Complex numbers

`std::math::cx164` provides construction, classification, arithmetic and magnitude/norm functions using two binary64 bit fields. This is a bounded finite arithmetic profile, not a general native complex type with operator overloading. See [the source](sdk/stdlib/math/cx164.kru) for signatures and [the mathematics atlas](sdk/docs/R164-MATH-ATLAS.md) for coverage.

### Bytes and checksums

| Module under `std::bytes` | Purpose |
| --- | --- |
| `ascii` | ASCII classification/conversion helpers. |
| `packing` | Byte packing and extraction. |
| `crc32` | CRC-32 operations. |
| `crc32::combine` | Combine independently finalized checksums. |
| `adler32` | Streaming byte updates and chunk checksum combination, added in R314. |

```kru
use std::bytes::adler32 as adler;
pub fn main()->i32 {
    assert_equal(adler::update_byte(1u32,65u32),4325442u32);
    assert_equal(adler::combine(4325442u32,4390979u32,1u64),12976260u32);
    ret 19;
}
```

The Adler-32 initial state is 1, and the combine function accepts a full u64 right-chunk length. CRC combination has an example in `examples/combine.kru`. CRC and Adler are error-detection checksums, not cryptographic authentication. For cryptographic hashes, use the native runtime interface described next.

## 10. Native runtime libraries

The runtime is a second layer of the SDK. These are native Linux x86-64 objects with documented low-level ABIs, not necessarily modules importable with `use`. They are materialized on demand from pinned images and bundles. The public headers define calling conventions, data layouts, status codes, required capacities and workspace. Some families lack a public header in this distribution; consult their runtime README, ABI file and implementation source instead.

```sh
./kru runtime list
./kru runtime object science164 /tmp/kru-science164.o
./kru runtime object bigint53 /tmp/kru-bigint53.o
```

The driver verifies reconstruction against the registered object digest. Native consumers may need an appropriate external object linker or toolchain to integrate a particular object; materializing one is not the same as successfully linking arbitrary C or Kru programs with it. The normal Kru compiler does not load all these objects by default. Older generations coexist because they preserve distinct ABIs and provenance.

### All 23 registered object families

| Family | Functionality and interface |
| --- | --- |
| [numeric41](sdk/runtime/numeric41/README.md) | Baseline numeric kernels and streaming CLI. [Header](sdk/include/kru_numeric41.h). |
| [numeric42](sdk/runtime/numeric42/README.md) | CPU-dispatched numeric kernels and streaming CLI. [Header](sdk/include/kru_numeric42.h). |
| [numeric43](sdk/runtime/numeric43/README.md) | Parallel/worker numeric APIs. [Header](sdk/include/kru_numeric43.h). |
| [numeric44](sdk/runtime/numeric44/README.md) | Extended parallel/buffer numeric APIs. [Header](sdk/include/kru_numeric44.h). |
| [numeric45](sdk/runtime/numeric45/README.md) | Extended checked native numeric operations. |
| [numeric48](sdk/runtime/numeric48/README.md) | Checked views and broadcasting-related numerical kernels. |
| [numeric49](sdk/runtime/numeric49/README.md) | Low-precision formats: half, BF16, FP8 and packed 4-bit storage/conversions. [Header](sdk/include/kru_lowp49.h). |
| [math50](sdk/runtime/math50/README.md) | Exact multiword arithmetic. [Headers](sdk/include/kru_mp50.h), [f80](sdk/include/kru_f8050.h). |
| [math51](sdk/runtime/math51/README.md) | Multiword arithmetic and Karatsuba multiplication. [Header](sdk/include/kru_mp51.h). |
| [math52](sdk/runtime/math52/README.md) | Later multiplication family, including schoolbook/Karatsuba/Toom and further transform kernels in the implementation. [Header](sdk/include/kru_mp52.h). |
| [bigint53](sdk/runtime/bigint53/README.md) | Signed arbitrary-size integer storage, arithmetic and decimal codecs within caller-supplied capacity. [Header](sdk/include/kru_bigint53.h). |
| [lowmul109](sdk/runtime/lowmul109/ABI.md) | Specialized low-product multiplication ABI. |
| [linalg152](sdk/runtime/linalg152/) | Native linear algebra kernels. [Header](sdk/include/kru_linalg152.h). |
| [science160](sdk/runtime/science160/) | Dense/sparse numerical kernels, factorizations, solves, FFT, convolution and statistics. [Header](sdk/include/kru_science160.h). |
| [science164](sdk/runtime/science164/README.md) | QR factorization and full-rank least squares, Q application/thin Q and panel operations. [Header](sdk/include/kru_science164.h). |
| [kfp169](sdk/runtime/kfp169/README.md) | Kru Floating Points: block-scaled FP8 quantization/dequantization and exact-accumulation dot product. [Header](sdk/include/kru_kfp169.h). |
| [crypto169](sdk/include/kru_crypto169.h) | SHA-256, SHA-512, HMAC-SHA256, HKDF-SHA256, Linux random bytes. |
| [cryptoaead169](sdk/include/kru_cryptoaead169.h) | ChaCha20-Poly1305 authenticated encryption with detached tag. |
| [cryptox169](sdk/include/kru_cryptox169.h) | X25519 scalar multiplication and public-key derivation. |
| [modword170](sdk/runtime/modword170/README.md) | Exact u64 modular arithmetic, division, GCD and square-root kernels. [Header](sdk/include/kru_modword170.h). |
| [core170](sdk/runtime/core170/README.md) | Freestanding memory and Linux I/O primitives. [Header](sdk/include/kru_core170.h). |
| [core172](sdk/runtime/core172/README.md) | Later core memory/I/O ABI. [Header](sdk/include/kru_core172.h). |
| [core181](sdk/runtime/core181/README.md) | Cached CPU feature probe, XOR and u64 sum with scalar/SSE2/AVX2/AVX-512F specialization. |

The authoritative registry is [runtime/objects.tsv](sdk/runtime/objects.tsv). Consult it rather than guessing an object name from a source filename.

### Scientific computing

The [science160 ABI guide](sdk/docs/math160-science.md) and headers document native vector and matrix primitives such as dot, norm, sum, AXPY, GEMV and GEMM; LU, Cholesky, triangular and tridiagonal solvers; sparse CSR matrix-vector multiplication; radix-2 FFT; convolution and basic moments/statistics. The science164 object adds compact unpivoted Householder QR, full-column-rank least squares, application of Q or its transpose, thin Q and panel operations. The caller supplies live contiguous memory, correctly sized outputs/workspace, appropriate non-overlapping spans and the documented floating environment. The native QR interface uses row-major binary64 storage. Error codes and output-preservation guarantees are specific to each API; read the header before writing bindings.

This is a collection of numerical kernels, not a full NumPy/SciPy/BLAS/LAPACK implementation or a general source-language tensor interface. The bundled numerical libraries do not automatically make large matrices expressible as R314 fixed arrays.

### Big integers and multiword arithmetic

The BigInt family exposes signed large-integer representation and operations with explicit capacities and decimal conversion. The MP families supply lower-level multiword arithmetic; consult [BigInt notes](sdk/docs/math160-bigint.md), the family READMEs and headers for exact storage requirements, aliasing, errors and multiplication/division profiles. This is native ABI functionality, not a promise of unbounded integer literals or a built-in source `bigint` type.

### KFP and low-precision arithmetic

KFP groups up to 32 consecutive values into a block with one shared E8M0 scale and E4M3FN or E5M2 FP8 payloads. Input binary32 values are passed as bit encodings; finite inputs are quantized using a shared power-of-two scale and round-to-nearest-even. Its dot operation forms exact integer accumulations of the quantized values and rounds the final result once to binary64. It does not recover precision lost during quantization. NaNs and infinities are rejected at the input quantization boundary. For memory layout, scale-byte rules and statuses, read the [KFP README](sdk/runtime/kfp169/README.md) and header.

The numeric49 low-precision conversions are separate from KFP. Neither object makes FP8 a general source-language primitive.

### Cryptography

The public native headers expose SHA-256 and SHA-512 one-shot and streaming functions, HMAC-SHA256 generation/verification, HKDF-SHA256, Linux `getrandom`, ChaCha20-Poly1305 and X25519. These APIs use caller-provided readable/writable spans; their alias, context and error contracts are explicit in the headers. AEAD open authenticates before writing plaintext under its documented conditions; callers must ensure nonce uniqueness for encryption. X25519 reports a low-order/all-zero shared-result error. These primitives do not constitute a full secure protocol, TLS stack, general-purpose cryptographic framework or independently audited security guarantee. Do not deploy alpha cryptography for protecting real secrets without appropriate independent review.

### Hardware specialization

`core181` documents native CPU feature detection and kernel-level runtime selection. Its feature mask intersects the permitted paths with actually usable hardware/OS support; it does not enable absent CPU features. The object offers an XOR byte kernel and u64 wrapping sum. The SDK supports baseline x86-64/SSE2 and selected specialized code paths, not automatic AVX-512 optimization of every Kru function. Dispatch crossover sizes are heuristics and should be measured on the target workload.

## 11. Selective mathematics packs

Kru includes versioned native mathematics packs (`pack162`, `pack163`, `pack164`). These are authenticated code catalogs, not a VM, interpreter, general package registry or arbitrary plugin loader. The R164-format loader authenticates a selected function's transitive dependency closure against a pinned root, copies code privately, applies checked relative relocations, compacts it and transitions memory from writable to executable. The selected code executes natively; it is not executed directly from an untrusted file mapping.

From the SDK directory, the documented pack164 usage is:

```sh
runtime/pack164/loader.elf runtime/pack164/math164.kpack math::real160::bits::abs 13838435755002691584
runtime/pack164/loader.elf --emit runtime/pack164/math164.kpack main > /tmp/kru-pack-program
chmod +x /tmp/kru-pack-program
/tmp/kru-pack-program
```

The first command writes eight little-endian bytes, not a decimal string. Inspect it with a binary-aware tool if you want to read the number. Use a fresh output path when redirecting an emitted program; shell redirection can overwrite files independently of the compiler's publication protections. The loader supports decimal unsigned 64-bit arguments and its documented scalar emission subset. Numeric IDs must be qualified with the exact catalog root. The provider `main` checks the pack's exported operations.

The updated pack164 guide documents 76 public named exports plus the provider `main`. The exact public catalog is [FUNCTIONS.tsv](sdk/runtime/pack164/FUNCTIONS.tsv). Read the [pack162](sdk/docs/pack162-loader.md), [pack163](sdk/docs/pack163-loader.md) and [pack164](sdk/docs/pack164-loader.md) specifications for format-specific details and trust boundaries. Do not confuse those exports with the 93 source modules or the 23 runtime object families.

## 12. Compiler internals and performance

### Compilation model

The wide compiler implements a native pipeline organized around typed high-level IR (HIR), verified value/effect/memory static single assignment (SSA), machine-oriented IR and ELF generation. The strict CFG path lowers a narrower typed control-flow graph directly to x86-64. The mature direct IR32 path supports a broader collection of verified operations. The stable route and historical support images remain part of the public distribution while parity is unfinished.

Implementation work represented in R314 includes dominance checks, predecessor-specific PHI handling, effect ordering, register allocation with spill/stack reference modes, common-subexpression elimination, scalar optimization, constant folding, dead-code elimination experiments, loop summaries and bounded loop transformations, selected SIMD and CPU dispatch, short frame addressing, calling convention work, guarded tail calls, and DWARF debugging work. The corresponding `emit-*` commands expose some of those representations. This is not a claim that every optimization runs on every route or that the debugger can represent every source feature.

### Bootstrap

```sh
./kru native-bootstrap
```

Use a writable SDK directory. The R314 bootstrap reconstructs historical seed/image stages, checks a fixed point, regenerates selected images and compares the reconstructed native CLI to the running binary. It uses pinned input images. **This is image-based bootstrap verification, not a complete source-level self-host.** The curated public `source/` directory does not include the complete developer build environment.

### What the release measured

The [R314 engineering report](docs/Kru-R314-Engineering-Report.md) records one array-update benchmark on an Intel Xeon Platinum 8573C: 500,000 updates per process, five input seeds and medians over 21 shuffled rounds including process startup. GCC 14.2 and Clang 19.1 were built at `-O3`.

| Compiler/path | Compile time (ms) | Run time (ms) | Compile peak RSS (KiB) | ELF (bytes) |
| --- | ---: | ---: | ---: | ---: |
| Kru cfg-native | 0.837 | 5.571 | 424 | 907 |
| Kru stack-only | 0.735 | 5.688 | 424 | 1,519 |
| Kru wide-native | 0.601 | 5.624 | 260 | 2,293 |
| GCC | 29.994 | 0.690 | 15,488 | 498 |
| Clang | 63.335 | 0.628 | 72,488 | 432 |

Kru compiled this particular program faster and used less measured compiler memory. GCC and Clang produced faster and smaller executables. The report also records slightly slower R314 compile times than R313 for three other paired workloads. Benchmark results vary with program, flags, architecture, OS, compiler route, setup and measurement method. Do not extrapolate these numbers to arbitrary software or claim general superiority.

The supplied release audit reports 35 historical suites, 610 stable compiler assertions and 545 native integration assertions; array coverage includes 64 type/length combinations and 1,088 checked runtime selections per route. The SDK audit imported and ran all 93 source modules. These are reported release results, not proof of correctness for all programs. The full historical logs and development test harnesses are not included in the public packaging-only update.

## 13. Troubleshooting and limits

| Symptom | What to check |
| --- | --- |
| `Exec format error` | Run the SDK on Linux x86-64, including suitable WSL2; the binary is not a Windows `.exe`. |
| `Permission denied` | Keep executable permissions from the release archive; check mount permissions and whether the filesystem is marked `noexec`. |
| Companion or module not found | Restore the complete SDK layout; do not copy the driver alone. |
| Output was not generated | Check the command's exit status, diagnostics, output path, compiler route and syntax coverage. Try a fresh output name. |
| Compiler rejects wide features on strict route | Use `wide-native`, `wide-build` or `unified-build` as appropriate, and verify the result. This does not remove the strict limitation. |
| Array index error/status 101 | Check that the runtime i32 index is nonnegative and less than `.len`. |
| Buffer access traps | Check bounds, byte count, root ownership and whether a view has been revoked. |
| Floating conversion looks incorrect | Separate bit reinterpretation from numeric conversion; check type, range and FP environment. |
| Import fails | Verify namespace, local `libs/` layout and pinned source integrity. Reduce imports if capacity is exhausted. |
| Compiler capacity diagnostic | Reduce functions, expression/IR size, locals or flattened parameters; split work into smaller units where supported. |
| Developer command requires Working Kit | The public SDK is not the full development distribution. |
| Bootstrap fails | Check installation integrity, available writable cache directory and pinned image files. |
| Native object link fails | Verify object size/format constraints, symbols, ABI and required dependencies. The presence of an object does not imply every native link route supports it. |

The driver source documents narrow limits of 254 virtual values and 511 records, and a wider native fallback with a 16-argument ceiling. Some wide/source paths document up to 256 functions, but record, identifier, local, register and aggregate limits vary across generations. There is no single universal capacity contract for all routes. Prefer the actual installed driver's diagnostics and small reproductions over historical constants in older math guides.

### Minimal public regression check

```sh
./kru version
sha256sum -c SHA256SUMS
./kru build examples/hello.kru /tmp/kru-smoke-hello
/tmp/kru-smoke-hello
./kru cfg-native examples/arrays.kru /tmp/kru-smoke-arrays
/tmp/kru-smoke-arrays
echo $? # expected 19
./kru build --speed examples/adler.kru /tmp/kru-smoke-adler
/tmp/kru-smoke-adler
echo $? # expected 19
./kru cfg-native examples/u64_div.kru /tmp/kru-smoke-div
/tmp/kru-smoke-div
echo $? # expected 19
```

These filenames must be fresh. The checks are based on shipped examples; they do not replace the full developer regression suite. A failure report should include the release/version, platform, exact command, minimal source, expected behavior, actual stderr and exit status, and whether the failure also occurs on another applicable route. See [SECURITY.md](SECURITY.md) for security-reporting guidance.

## 14. Roadmap

The intended destination is a general-purpose native systems language and a compiler capable of compiling itself. The following is a living direction rather than a release schedule or promise of final syntax. It separates work explicitly identified as open in the R314 release from broader mathematical and language ambitions. No item is marked done solely because an old source file or research prototype exists.

### A. Open R314 release gates

| Area | Current position | Remaining work / completion criterion |
| --- | --- | --- |
| Self-hosting | Seed/image bootstrap verifies a fixed point. Ten historical stage4 array functions run. | Compile and execute the complete compiler from Kru source; demonstrate reproducible source-built fixed points. |
| Stage4 | Full signature scan reaches the `str` return at line 307; no full executable. | Implement the required types, expressions, calling conventions and bodies; run the complete historical fixture. |
| Stage5 | Full scan stops at `unsafe fn` at line 137; no executable. | Complete required unsafe/function semantics and all later blockers; build and run the entire fixture. |
| Compiler unification | Strict CFG/SSA and mature IR32 routes coexist. | Close semantic and codegen gaps, compare equivalent results and retire the historical compiler only when regression gates pass. |
| Array representation | Checked flattened integer arrays, 1–16 elements. | Packed runtime addressing, efficient dynamic indexing, general range proofs, larger/nested arrays, returns, references, typed slices and reference iteration. |
| Aggregate ABI | Flat nominal fields/value parameters and bounded internal pair-return support. | Generalized aggregate construction, composition, mutation, return/argument ABI, and cross-language ABI parity. |
| Native optimization | Working scalar/CFG analyses, selected loops and register allocation. | Broaden register allocation, spills, coalescing, live-range handling, calls and optimization under pressure; preserve exact semantics. |
| Runtime performance | Strong compile-time result on the reported array fixture; runtime and ELF size lose there. | Improve addressing, code layout, branches and data movement; compare identical workloads against optimized competitors across hardware. |

### B. Language and systems direction

These are broader project goals or candidate extensions; they do not constitute public R314 APIs. Their semantics, syntax and order may change.

| Domain | Intended direction |
| --- | --- |
| Scalar types | Broader native integer widths including historical i128/u128 goals, consistent signed/unsigned conversions, overflow rules and a complete floating-point type system. |
| Text and collections | General strings, typed slices/views, richer arrays, dynamic containers, iterators and reusable standard collection APIs. |
| Type system | Complete aggregate semantics, payload enums, generics, static traits, methods and compile-time specialization. |
| Compile time | Expand deterministic compile-time evaluation, type/constant computations and reusable compile-time algorithms with resource bounds. |
| Ownership and safety | General lifetimes, move semantics, shared/unique access rules, aliasing versus mutability, safe views, deterministic destruction, checked unsafe boundaries and resource wiping. Existing buffer ownership is an initial bounded implementation, not completion. |
| Native interoperability | Complete System V AMD64 ABI including floating and aggregate calls, explicit foreign interfaces, robust object linking and safer native runtime bindings. |
| OS capabilities | Broader portable file, memory, process, networking and concurrency APIs, built on explicit platform contracts; no hidden mandatory VM or GC. |
| Tooling | Better parser/type diagnostics, source spans, debug information and unwinding, build/dependency workflows, testing, formatting, documentation and editor integration. |
| Platform scope | Additional operating systems and ISAs are longer-term research goals; the released SDK supports Linux x86-64 only. |

### C. Mathematical and scientific roadmap

The repository's [math coverage atlas](sdk/docs/R164-MATH-ATLAS.md) compares domains with existing libraries and identifies gaps. It is an implementation map, not a claim of parity with those libraries.

| Domain | Existing foundation | Future direction |
| --- | --- | --- |
| Dense linear algebra (BLAS) | Dot, sum, norm, AXPY, GEMV, GEMM. | More types/layouts/strides/transposes, blocked SIMD and threaded kernels, systematic tuning. |
| Factorizations (LAPACK) | LU, Cholesky, triangular/tridiagonal solves, unpivoted QR. | Pivoted and rank-revealing QR, SVD, eigenproblems, multiple-RHS coverage, condition and error estimates, complex matrices. |
| Arrays/tensors | Scalar source math, fixed small arrays, selected contiguous/view native kernels. | General dtype/shape/stride/view model, broadcasting, alias/lifetime contracts, fused expressions, tiled execution. |
| Signals/FFT | Radix-2 FFT, twiddles and direct convolution. | Mixed radix, Bluestein, real/multidimensional transforms, reusable plans/codelets, broader convolution and signal processing. |
| Sparse computation | CSR matrix-vector multiplication. | Sparse solvers, preconditioners, additional layouts and efficient storage-aware algorithms. |
| Statistics | Basic moments, reductions, normal PDF/CDF and selected approximations. | More distributions, stable tail probabilities, fitting, estimation, inference and statistical routines. |
| Numerical analysis | Scalar real math and selected native science kernels. | Quadrature, interpolation, root finding, optimization, ODE/PDE solvers and numerical error control. |
| Exact arithmetic | Multiword, BigInt, exact u64 modular arithmetic and combinatorics. | Higher-level integer/rational/decimal APIs, adaptive multiplication/division, reusable modular contexts and larger domains. |
| Real/complex precision | Binary64 arithmetic and bit-carrier math; selected finite complex operations and precision kernels. | Wider precision, specified rounding modes, rigorous transcendental error bounds, intervals and ball arithmetic. |
| Exact algebra | Integer/combinatorial building blocks. | Polynomial/rational algorithms, finite fields, algebraic numbers, exact matrices and symbolic manipulation. |
| Symbolic mathematics | Numeric/exact building blocks only. | Expression graphs, canonicalization, symbolic calculus, simplification and equation solving. |
| Formal mathematics | Tests, independent oracles and limited developer proofs. | Formal language/numeric semantics and machine-checkable proof infrastructure; tests alone are not proofs. |
| KFP/low precision | Native block-scaled FP8 and low-precision storage APIs. | Broader formats, conversions and kernels, source integration and systematic accuracy/performance validation. |
| Cryptography | Selected first-party native primitives. | Broader reviewed interfaces, safe source integration, side-channel and protocol assurance, independent audits. |

### D. Compiler and distribution direction

| Domain | Intended direction |
| --- | --- |
| Typed IR | Unify HIR, value/effect/memory SSA and machine lowering across the full language. Evolve versioned binary IR and validators without silent narrowing. |
| Optimization | General range analysis, alias/memory analysis, inlining, register allocation, loop unrolling/vectorization, instruction selection and architecture-specific optimization. Measure code size and compile overhead as well as execution. |
| CPU selection | Keep a baseline x86-64/SSE2 path and extend safe runtime dispatch, CPU multiversioning and AVX-family acceleration with OS-state checks and QEMU/real-hardware validation. |
| Linking and code reuse | Grow demand linking, selected dependency closure, authenticated streaming/Merkle validation, reusable code blocks and minimal footprint beyond the existing math-pack model. |
| Bootstrap trust | Full source self-host, deterministic rebuilds and a documented independent trust/verification strategy; historical image equality is only one prerequisite. |
| Performance objective | Pursue competitiveness or superiority in compile latency, memory, runtime and output size. Use reproducible, equivalent-work benchmarks against GCC/Clang and relevant domain libraries, with losses preserved. No universal victory is established. |
| Public delivery | Keep the runnable SDK small and usable, separate the complete development workspace, maintain a current language guide and API references, and publish versioned release notes and compatibility boundaries. |

Recommended next order: close strict/mature language parity and source self-hosting prerequisites; replace flattened dynamic array access with a general checked addressing model; complete native ABI/source library integration; broaden optimization and numerical APIs with repeatable correctness checks. These priorities are not calendar commitments.

## 15. Examples and further reference

All paths below refer to files in the public repository. The showcase directory is particularly useful because examples are small and assertion-bearing. The shipped examples provide stronger evidence than speculative syntax in a roadmap.

| Example | What it demonstrates |
| --- | --- |
| [hello](sdk/examples/hello.kru) | Console output and main. |
| [arrays](sdk/examples/arrays.kru) | Checked fixed-array value semantics. |
| [u64_div](sdk/examples/u64_div.kru) | Full-width runtime unsigned division. |
| [adler](sdk/examples/adler.kru) | Adler-32 streaming update/combine. |
| [combine](sdk/examples/combine.kru) | CRC-32 checksum combination. |
| [01](sdk/examples/showcase/01_mixed_integers.kru) | Mixed integer widths and explicit conversions. |
| [02](sdk/examples/showcase/02_recursion.kru) | Recursion. |
| [03](sdk/examples/showcase/03_compile_time_layout.kru) | Compile-time struct layout. |
| [04](sdk/examples/showcase/04_control_flow.kru) | Loops, branches and assertions. |
| [05](sdk/examples/showcase/05_standard_library.kru) | Standard library imports. |
| [06](sdk/examples/showcase/06_local_library/main.kru) | Local source libraries. |
| [07](sdk/examples/showcase/07_signed_constants.kru) | Signed compile-time constants. |
| [08](sdk/examples/showcase/08_function_composition.kru) | Function composition. |
| [09](sdk/examples/showcase/09_power_of_two_math.kru) | Power-of-two arithmetic. |
| [10](sdk/examples/showcase/10_constant_division.kru) | Constant division. |
| [11](sdk/examples/showcase/11_integer_library.kru) | Integer library operations. |
| [12](sdk/examples/showcase/12_cfg_integer_facts.kru) | Integer facts in CFG. |
| [13](sdk/examples/showcase/13_bit_operations.kru) | Library bit operations. |
| [14](sdk/examples/showcase/14_affine_recurrence.kru) | Affine recurrence advancement. |
| [15](sdk/examples/showcase/15_native_rotates.kru) | Native rotations. |
| [16](sdk/examples/showcase/16_native_bit_operations.kru) | Native bit operations. |
| [17](sdk/examples/showcase/17_bounded_count_casts.kru) | Bounded bit-count casts. |
| [18](sdk/examples/showcase/18_real_math.kru) | Binary64 bit-carrier math. |
| [19](sdk/examples/showcase/19_discrete_math.kru) | Exact discrete mathematics. |
| [20](sdk/examples/showcase/20_library_composition.kru) | Larger real/exact library composition. |

Further reading: [README](README.md), [SDK README](sdk/README.md), [release notes](RELEASE.md), [R314 engineering report](docs/Kru-R314-Engineering-Report.md), [runtime registry](sdk/runtime/objects.tsv), [driver command implementation](source/compiler/native_driver/commands165.S), [real math](sdk/docs/math160-real.md), [discrete math](sdk/docs/math160-discrete.md), [science ABI](sdk/docs/math160-science.md), [BigInt](sdk/docs/math160-bigint.md), [number theory](sdk/docs/math164-number-theory.md), and [math atlas](sdk/docs/R164-MATH-ATLAS.md).

Some SDK guides retain older implementation descriptions and refer to private development files not shipped in alpha.1. Where old source-feature statements conflict with R314, prefer the current release notes and the actual compiler. A future revision should update this manual when syntax, runtime ABIs, module inventories or supported targets change.

## 16. Complete source module inventory

The following 93 file-backed import modules are listed in the R314 pinned resolver inventory ([stdlib314.sha256](source/compiler/resolver165/stdlib314.sha256)). Click a path for its actual function declarations and implementation. Module importability does not mean every helper is a stable public operation or accepts unrestricted inputs. Package-level imports may expose more than one file and are not counted separately here.

| Namespace | File-backed modules | Count |
| --- | --- | ---: |
| `std::bytes` | [adler32](sdk/stdlib/bytes/adler32.kru), [ascii](sdk/stdlib/bytes/ascii.kru), [crc32](sdk/stdlib/bytes/crc32.kru), [crc32::combine](sdk/stdlib/bytes/crc32/combine.kru), [packing](sdk/stdlib/bytes/packing.kru) | 5 |
| `std::math` | [bits](sdk/stdlib/math/bits.kru), [cx164](sdk/stdlib/math/cx164.kru), [int](sdk/stdlib/math/int.kru), [number_theory](sdk/stdlib/math/number_theory.kru) | 4 |
| `std::math::disc160` | [comb](sdk/stdlib/math/disc160/comb.kru), [factor](sdk/stdlib/math/disc160/factor.kru), [int](sdk/stdlib/math/disc160/int.kru), [mod](sdk/stdlib/math/disc160/mod.kru), [prime](sdk/stdlib/math/disc160/prime.kru) | 5 |
| `std::math::discrete160` | [combinatorics](sdk/stdlib/math/discrete160/combinatorics.kru), [divisors](sdk/stdlib/math/discrete160/divisors.kru), [modular](sdk/stdlib/math/discrete160/modular.kru), [number](sdk/stdlib/math/discrete160/number.kru), [primes](sdk/stdlib/math/discrete160/primes.kru) | 5 |
| `std::math::i32` | [abs_diff](sdk/stdlib/math/i32/abs_diff.kru), [division](sdk/stdlib/math/i32/division.kru), [isqrt](sdk/stdlib/math/i32/isqrt.kru), [pow](sdk/stdlib/math/i32/pow.kru), [saturating](sdk/stdlib/math/i32/saturating.kru), [widening](sdk/stdlib/math/i32/widening.kru), [wrapping](sdk/stdlib/math/i32/wrapping.kru) | 7 |
| `std::math::i64` | [abs_diff](sdk/stdlib/math/i64/abs_diff.kru), [division](sdk/stdlib/math/i64/division.kru), [isqrt](sdk/stdlib/math/i64/isqrt.kru), [pow](sdk/stdlib/math/i64/pow.kru), [saturating](sdk/stdlib/math/i64/saturating.kru), [wrapping](sdk/stdlib/math/i64/wrapping.kru) | 6 |
| `std::math::int` | [abs_wrapping](sdk/stdlib/math/int/abs_wrapping.kru), [clamp_ordered](sdk/stdlib/math/int/clamp_ordered.kru), [max](sdk/stdlib/math/int/max.kru), [min](sdk/stdlib/math/int/min.kru), [pow_wrapping_nonneg](sdk/stdlib/math/int/pow_wrapping_nonneg.kru), [sign](sdk/stdlib/math/int/sign.kru), [square_wrapping](sdk/stdlib/math/int/square_wrapping.kru) | 7 |
| `std::math::nt164` | [mont](sdk/stdlib/math/nt164/mont.kru), [reduce](sdk/stdlib/math/nt164/reduce.kru), [rho](sdk/stdlib/math/nt164/rho.kru) | 3 |
| `std::math::real160` | [bits](sdk/stdlib/math/real160/bits.kru), [compact](sdk/stdlib/math/real160/compact.kru), [cvt](sdk/stdlib/math/real160/cvt.kru), [exp](sdk/stdlib/math/real160/exp.kru), [hyperbolic](sdk/stdlib/math/real160/hyperbolic.kru), [ipow](sdk/stdlib/math/real160/ipow.kru), [log](sdk/stdlib/math/real160/log.kru), [mix](sdk/stdlib/math/real160/mix.kru), [next](sdk/stdlib/math/real160/next.kru), [power](sdk/stdlib/math/real160/power.kru), [reduce](sdk/stdlib/math/real160/reduce.kru), [roots](sdk/stdlib/math/real160/roots.kru), [round](sdk/stdlib/math/real160/round.kru), [scaling](sdk/stdlib/math/real160/scaling.kru), [spec](sdk/stdlib/math/real160/spec.kru), [trig](sdk/stdlib/math/real160/trig.kru), [trigred](sdk/stdlib/math/real160/trigred.kru) | 17 |
| `std::math::u32` | [abs_diff](sdk/stdlib/math/u32/abs_diff.kru), [affine_advance](sdk/stdlib/math/u32/affine_advance.kru), [division](sdk/stdlib/math/u32/division.kru), [isqrt](sdk/stdlib/math/u32/isqrt.kru), [mean](sdk/stdlib/math/u32/mean.kru), [pow](sdk/stdlib/math/u32/pow.kru), [saturating](sdk/stdlib/math/u32/saturating.kru), [widening](sdk/stdlib/math/u32/widening.kru), [wrapping](sdk/stdlib/math/u32/wrapping.kru) | 9 |
| `std::math::u32::bitops` | [bitlen](sdk/stdlib/math/u32/bitops/bitlen.kru), [bswap](sdk/stdlib/math/u32/bitops/bswap.kru), [clz](sdk/stdlib/math/u32/bitops/clz.kru), [ctz](sdk/stdlib/math/u32/bitops/ctz.kru), [popcount](sdk/stdlib/math/u32/bitops/popcount.kru), [revbits](sdk/stdlib/math/u32/bitops/revbits.kru), [rotl](sdk/stdlib/math/u32/bitops/rotl.kru), [rotr](sdk/stdlib/math/u32/bitops/rotr.kru) | 8 |
| `std::math::u64` | [abs_diff](sdk/stdlib/math/u64/abs_diff.kru), [affine_advance](sdk/stdlib/math/u64/affine_advance.kru), [division](sdk/stdlib/math/u64/division.kru), [isqrt](sdk/stdlib/math/u64/isqrt.kru), [limb](sdk/stdlib/math/u64/limb.kru), [mean](sdk/stdlib/math/u64/mean.kru), [pow](sdk/stdlib/math/u64/pow.kru), [saturating](sdk/stdlib/math/u64/saturating.kru), [wrapping](sdk/stdlib/math/u64/wrapping.kru) | 9 |
| `std::math::u64::bitops` | [bitlen](sdk/stdlib/math/u64/bitops/bitlen.kru), [bswap](sdk/stdlib/math/u64/bitops/bswap.kru), [clz](sdk/stdlib/math/u64/bitops/clz.kru), [ctz](sdk/stdlib/math/u64/bitops/ctz.kru), [popcount](sdk/stdlib/math/u64/bitops/popcount.kru), [revbits](sdk/stdlib/math/u64/bitops/revbits.kru), [rotl](sdk/stdlib/math/u64/bitops/rotl.kru), [rotr](sdk/stdlib/math/u64/bitops/rotr.kru) | 8 |
| **Total** | | **93** |
