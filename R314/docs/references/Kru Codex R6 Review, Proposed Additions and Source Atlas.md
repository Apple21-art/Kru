# Kru Codex R6 Review, Proposed Additions and Source Atlas

Oct 26, 2026 · @snake

Revision 6 is a serious, internally consistent language spec (about 6,000 lines, 117 chapters, 303 tracked requirements), and its weakest area is numerics and math, which is where my additions go.

## What the Codex says

| Volume | Core decisions | My read |
| --- | --- | --- |
| I Foundations | Ten principles, explicit machine model, no GC, no VM | Clear, and the rest of the spec actually obeys it |
| II Language | `let`/`var` with `:=`, `ret` always explicit, postfix `@` load, explicit capture lists on closures, exhaustive `match` with guards, modular integer math, traps on div-by-zero and bad shifts | Strong. Postfix `@` and capture lists are distinctive, good ideas |
| III Memory | Stack, heap, arena. No borrow checker. A reference may not outlive its region. Aliasing XOR mutability checked per function | Smartest trade in the spec: scope nesting instead of lifetime inference |
| IV Traits | Static dispatch only, monomorphization, generic bodies checked once, no blanket impls | Clean, but too small for math (see section 2) |
| V Compiler | Lexer, Pratt parser, AST, HIR, MIR (CFG), own x86-64 backend, no LLVM, comptime in a sandboxed interpreter, deterministic builds | Realistic and honest about what runs where |
| VI Stdlib | io, mem, fs, net, thread, sync, crypto, db, str, collections | Wide, but each module is a one-paragraph sketch |
| VII Security | `secure` structs and arenas, SecureString, comptime literal encryption, stack and register wiping, hardened ELF by default, capability manifests | The most original volume. Compile-time capability deny lists are a real differentiator |
| VIII Kru-X | UI language, component-scoped arenas, WASM target | Fine, but it competes for attention with the compiler |
| IX to XII | Diagnostics, style, toolchain, future and rejected designs | The rejected-designs list is a strength: it says no on purpose |
| XIII (R6) | 1.0 contract: 131 BLOCKER of 303 items, evidence statuses, matched C benchmarks, 100k differential programs, 1 TiB streaming test, self-hosting fixed point | Unusually rigorous. It is a release process more than a language chapter |

## What stands out

- **Panics are observable.** Exit code 101 with a `kru:` line, never a hardware trap. That makes your differential tests meaningful.
- **SSA already has a home in the spec.** Chapter 111 requires phi nodes or typed block parameters, and says the 16-local and 128-record limits are implementation limits, not Codex limits. That is exactly the wall R18 hit.
- **Open decisions are listed.** Chapter 117 names 12, including the thread-safety contract (a `Send`/`Sync` equivalent), pointer provenance, float casts and NaN, and the ABI for `str`, slices and enums.
- **Contradictions to fix before freeze.** `true` and `false` are both literals and shadowable built-ins, and generic calls like `f<T>(x)` need parser-time symbol knowledge. Chapter 117 already flags both.

## Proposed Codex R7 additions

The biggest gap is that Kru cannot yet write a vector, matrix or complex number the way a person would write it on paper: the spec's own `Vector2` example has to call `a.add(b)`. These are my proposals, not Codex text, and each one is written to pass your Final Rule (simpler systems code, nothing hidden).

### A. Math and numerics

| # | Addition | Why | Touches |
| --- | --- | --- | --- |
| A1 | **Operator traits** (`Add`, `Sub`, `Mul`, `Div`, `Neg`, `Rem`, `Index`, `AddAssign`...). `a + b` on a struct becomes `Add::add`, resolved at compile time. Still no `+` on strings, no allocation allowed in the contract | `operator` is reserved but unused. Without this, math code is unreadable. Static dispatch keeps it zero-cost and traceable | Ch 11, 12, 32 |
| A2 | **Associated types** (`type Output`) in traits | `Mat * Vec` returns a `Vec`, `Vec * f32` returns a `Vec`. Operator traits need an output type | Ch 32, 34 |
| A3 | **Const generics**: `Mat<T, const R: usize, const C: usize>`, `[T; N]` over a parameter | Ch 49 already mentions const generic arguments, but Ch 21 never defines them. Matrices need them | Ch 21, 49 |
| A4 | **Math value types** in `kru::math`: `Vec2/3/4<T>`, `Mat2/3/4<T>`, `Quat`, `Complex<T>`, `Rect`, `Fixed<I, F>`, `Rational`. Plain structs, `Copy`, no heap, layout `#[repr(C)]` | The "math structs" idea. Library, not syntax, so the language stays small | Ch 53, 104 |
| A5 | **SIMD vector primitives**: `f32x4`, `f32x8`, `i32x4`... with lane-wise operators, shuffle, masks, horizontal reductions. Scalar fallback when the target lacks the unit | R6 already requires XMM register classes (Ch 112) and `kru::simd` (E21). Make it a type so the optimizer can reason about it | Ch 9, 112 |
| A6 | **Strict float semantics**: IEEE-754 binary32/64, round-to-nearest-even, denormals kept, NaN propagates, no fast-math by default, no silent FMA contraction. `cast<i32>(f)` panics on NaN or out of range (matches integer casts). `#[fast_math]` opt-in per function. `fma()` is explicit | Ch 117 item 7 leaves all of this open. Panic-on-bad-cast fits your Chapter 18 model | Ch 9, 18 |
| A7 | **Deterministic math library**: `sin`, `cos`, `exp`, `log`, `pow` written in Kru with published ULP bounds, not linked from libm. Comptime uses the same code, so compile-time and run-time results are bit-identical | Principle VII (deterministic builds) is broken by platform libm differences | Ch 50, E9 |
| A8 | **Integer op families** in `kru::num`: `wrapping_*`, `checked_*` (returns `Option`), `saturating_*`, `overflowing_*`, widening multiply (`u64 * u64 -> u128`), `rem_euclid`, `div_floor`, `isqrt`, `pow`, `abs_diff` | Ch 9 says these exist but never names them | Ch 9 |
| A9 | **`BigInt` and `Decimal`** with an explicit allocator argument | Allocation stays visible. Needed for crypto and money | Ch 104 |
| A10 | **Row or column major, handedness, angle units written down**: I would pick column-major, right-handed, radians | Every engine argues about this later. Decide once | A4 |

### B. Language gaps the math work exposes

| # | Addition | Why |
| --- | --- | --- |
| B1 | **Anonymous tuple types** `(i32, f64)` with destructuring `let (q, r) := divmod(a, b)` | Only tuple structs exist today. Multiple returns are constant in numeric code |
| B2 | **Ranges as values** (`Range<T>`) and an `Ordering` enum | Ranges are syntax only. Sorting and clamping need `Ordering` |
| B3 | **Generic impls over one type constructor** (`impl<T: Num> Add for Vec3<T>`), keeping fully blanket `impl<T> Trait for T` deferred | Ch 36 bans all `impl<T>`. Without a middle step, generic math types need one impl per scalar type |
| B4 | **More built-in traits and derives**: `Default`, `Hash`, `Ord`, and derive for `Add`, `Sub`, `Mul`, `Neg` on newtypes | Lets `struct Meters(f64)` behave like a unit type for free |
| B5 | **`defer`** (already reserved) for non-stack cleanup | Arenas skip `drop`; `defer` gives a visible way to run cleanup there |

### C. Compiler and conformance additions (from what R18 showed)

| # | Addition | Why |
| --- | --- | --- |
| C1 | **Choose block parameters over phi nodes** in Ch 111 | Ch 111 allows either. Block parameters have no phi-ordering bugs and are easier to verify |
| C2 | **A conformance ladder**: L0 scalar i32 (today), L1 ints and bool with branches, L2 user calls, L3 structs and arrays, L4 refs and arenas, L5 generics and traits, L6 stdlib. Each fixture is tagged with a level | "9 of 42" hides progress. A ladder shows which level each rejected file is waiting on |
| C3 | **Observable output in the minimal profile**: a `print_i32` or raw `write` intrinsic, and a stated rule for how `main`'s i32 maps to the 8-bit exit status | Exit codes lose the top 24 bits, so oracle tests cannot see wrong high bits |
| C4 | **Stack frames with spills** as a stated backend requirement before register allocation | Removes the 16-local wall |

### What the math structs look like

```kru
#[derive(Copy, Clone, PartialEq, Debug)]
struct Vec3 {
    x: f32
    y: f32
    z: f32
}

impl Add for Vec3 {
    type Output := Vec3
    fn add(self, other: Self) -> Vec3 {
        ret Vec3 { x: self.x + other.x, y: self.y + other.y, z: self.z + other.z }
    }
}

impl Mul<f32> for Vec3 {
    type Output := Vec3
    fn mul(self, k: f32) -> Vec3 {
        ret Vec3 { x: self.x * k, y: self.y * k, z: self.z * k }
    }
}

struct Mat<T, const R: usize, const C: usize> {
    cols: [[T; R]; C]      // column-major
}

fn lerp(a: Vec3, b: Vec3, t: f32) -> Vec3 {
    ret a + (b + a * -1.0) * t
}
```

Everything above is static dispatch and stack storage, so it satisfies Principles III and IV without any hidden cost.

### Decisions I need from you

- Do you accept operator traits, given that `operator` is reserved and Ch 12 rejects overloading? My argument: Ch 12 bans type-based overload resolution, while operator traits resolve to one definition by the receiver's type.
- Column-major or row-major, and radians only?
- Should SIMD be a primitive type (A5) or only a library over intrinsics?

## Source atlas: what to study, ranked

This is ordered from the most advanced, production-grade work down to smaller, higher-leverage things for a project your size. Each row says what to steal and which Codex requirement it serves. Rows with a link were checked in this session; the rest are from my own knowledge, so verify names and versions before depending on them.

### If you only open ten tabs

1. **Braun et al., "Simple and Efficient Construction of SSA Form" (2013).** Builds SSA straight from the AST with no dominator tree. It is the shortest path from your CFG backend to SSA with block parameters.
2. **[Cranelift and regalloc2](https://cfallin.org/projects/).** The closest design to Kru in size and goals, and regalloc2 ships with a symbolic checker you can copy the idea of.
3. **Go's `cmd/compile` SSA backend.** A readable SSA backend with its own assembler and linker, and a per-pass HTML viewer.
4. **[QBE](https://c9x.me/compile/users.html).** A small SSA backend used by cproc and Hare. Read its IL as a model for your serialized SSA.
5. **[Zig's self-hosted backends](https://ziglang.org/download/0.15.1/release-notes.html).** The only recent case of a language dropping LLVM for its own x86-64 backend.
6. **Wimmer and Franz, "Linear Scan Register Allocation on SSA Form" (2010).** Your Ch 112 allows linear scan first. This is the version to implement.
7. **Boissinot et al., "Revisiting Out-of-SSA Translation".** Turning block parameters into moves has two classic bugs (lost copy, swap). This paper explains both.
8. **Two independent disassemblers plus [uops.info](https://uops.info) and Agner Fog's tables.** Run every byte in your ledgers through two decoders and compare. It is cheap and catches encoding mistakes.
9. **[YARPGen](https://users.cs.utah.edu/~regehr/yarpgen-oopsla20.pdf) and C-Reduce.** The generator and test-case minimizer behind your 100k-program gate.
10. **[abi-cafe](https://github.com/Gankra/abi-cafe).** Generates cross-compiler ABI tests, which is most of your Appendix M items 1 to 3.

### Tier 1: production compilers (most advanced)

| Source | What it is | What to steal | Serves |
| --- | --- | --- | --- |
| LLVM (X86 backend, GlobalISel, MIR text format) | The industry backend | Run `llc -O2` as an oracle for your passes. Copy the MIR text dump idea for your Machine IR | C2 to C11, D1 to D4 |
| GCC (GIMPLE, IRA/LRA allocators, `-fdump-tree-*`) | The other industrial compiler | Per-pass dump format, and the `gcc.c-torture` test suite | C5 to C8, A27 |
| [Cranelift](https://cfallin.org/projects/) | Rust-based codegen for x86-64, aarch64, riscv64, s390x | ISLE (declarative lowering rules), regalloc2, the e-graph mid-end | D1, D2, C6 to C8 |
| [Zig self-hosted backend](https://ziglang.org/download/0.15.1/release-notes.html) | x86-64 backend is default in Debug builds; LLVM is meant to become optional; own linker | Staging: debug-quality backend first, optimizer later. Warning from their notes: incremental compilation is still experimental and has known miscompile bugs, so gate your Ch 51 cache behind the verifier | D1, D7, B15 |
| Go `cmd/compile` and `cmd/link` | SSA backend, rewrite-rule DSL, own assembler and linker, no LLVM | `GOSSAFUNC`-style per-pass viewer, rewrite rules as data, linker layout | C3, D7, D23 |
| rustc MIR, NLL borrowck, Miri | Dataflow-based memory checks and a UB-detecting interpreter | MIR dataflow framework for Ch 24 to 26; model Miri when you write the comptime interpreter | B8 to B10, B13 |
| Swift SIL (ownership SSA) | SSA with ownership tracked in the IR | Move checking expressed on SSA | B8 |
| MLIR (and Mojo built on it) | Multi-level IR with a verifier per operation | The pattern of typed ops plus per-op verifiers, not the dependency | C14, Ch 111 |
| HotSpot C2 and Graal | Sea-of-nodes optimizing JIT compilers | Only if you ever leave CFG SSA. Read Click and Paleczny (1995) first | C-series, later |

### Tier 2: small compilers you can read end to end

| Source | What it is | What to steal | Serves |
| --- | --- | --- | --- |
| [QBE](https://c9x.me/compile/users.html) | Small SSA backend. Users include cproc (C11), Hare, SCC, PACC | Its IL as a design for `KRUSSA`. Also compile your fixtures to QBE IL as a second oracle | C3, D1, D2 |
| [Hare / harec](https://harelang.org/documentation/faq.html) | Systems language with a written spec, built on QBE | Spec-first process and stdlib layout | Vol VI |
| cproc | C11 front end on QBE, used to bootstrap GCC | A real-world test target for your conformance ladder | My C2 (conformance ladder) |
| chibicc (Rui Ueyama) | C compiler written commit by commit, self-hosts | The history is a lesson plan that matches your Appendix I phases | App. I |
| TinyCC | One-pass C compiler that writes ELF directly | Direct-emission tricks, and the speed model for your 100 ms target | D7, Ch 115 |
| Wirth's Oberon compiler ("Compiler Construction", free PDF) | Whole compiler in a few thousand lines | Minimal code generation from a typed tree | B-series |
| [Guix full-source bootstrap](https://guix.gnu.org/ru/blog/2023/the-full-source-bootstrap-building-from-source-all-the-way-down), stage0-posix, hex0, live-bootstrap | Compilers grown from a tiny hand-authored binary seed | The same idea as your R0/R2 stages. Copy their seed-to-compiler ladder and their audit story | Ch 115 bootstrap gate |
| David Wheeler's diverse double-compiling | A way to check a self-hosted compiler against an independent one | Verifying your self-compilation fixed point (stage N equals stage N+1) | Ch 115 |
| Odin, Jai, C3, Vale, Austral, Hylo, Roc | Systems-language peers | Odin: arena and temp allocators. Jai: compile-time execution. Vale: generational references. Austral: a small rigorous spec with linear types. Hylo: mutable value semantics, close to your aliasing rule | Vol III, A5 |

### Tier 3: verified and proof-grade compilers

| Source | What it is | What to steal | Serves |
| --- | --- | --- | --- |
| CompCert | Coq-verified C compiler | Translation validation: check the allocator's output instead of proving the allocator | D2, D3 |
| CakeML | Verified ML compiler with an x86-64 backend, bootstrapped inside the logic | How to state and keep evidence that a compiler is correct | Ch 115 evidence model |
| Alive2 and Souper | Translation validator and superoptimizer for LLVM | Check each of your peephole and DCE rewrites with an SMT solver (Z3) | Ch 111 proof obligations |
| Crocus (verification of Cranelift instruction selection) | SMT checks of ISLE rules | One proof per lowering rule. From memory, check the paper | D1 |
| egg / egglog | Equality saturation with e-graphs | A later optimizer. Cranelift's e-graph mid-end is the practical version | C6, C7 |
| Jasmin and HACL\* | Verified constant-time crypto toolchains | What "constant time" actually requires, for your `secure` rules | Vol VII |

### Tier 4: algorithms and papers for what you build next

| Source | What it gives you | Serves |
| --- | --- | --- |
| Braun et al. 2013, "Simple and Efficient Construction of SSA Form" | SSA built directly from source, phi (or block parameters) created on demand | C1, C3 |
| Cooper, Harvey, Kennedy, "A Simple, Fast Dominance Algorithm" | Dominators in roughly 30 lines | C4, verifier |
| Appel, "SSA is Functional Programming" and Kelsey on CPS and SSA | Why block parameters and phi are the same thing, which backs my C1 | C1 |
| Poletto and Sarkar (1999); Wimmer and Franz (2010) | Linear scan, then linear scan on SSA | D2, D3 |
| Hack, Grund, Goos, "Register Allocation for Programs in SSA Form" | SSA interference graphs are chordal, so allocation is cheap and spills are separable | D2 |
| George and Appel, "Iterated Register Coalescing" | Graph-coloring allocator with move coalescing | D2 |
| Boissinot et al., "Revisiting Out-of-SSA Translation" | Correct lowering of phi and block parameters to moves | D2 |
| Click and Paleczny (1995); Click, global value numbering | Sea-of-nodes IR and GVN | C6, C7, later |
| Granlund and Montgomery (1994); Warren, "Hacker's Delight" | Division by a constant as multiply and shift, plus bit tricks | your 4x branch-loop gap |
| Aho, Ganapathi, Tjiang (Twig); Fraser, Hanson, Proebsting (iburg) | Tree pattern matching for instruction selection | D1 |
| Cooper and Torczon, "Engineering a Compiler"; the free SSA Book; Muchnick | Textbook coverage of everything above | all |

### Tier 5: x86-64, ELF, ABI ground truth

| Source | What it gives you | Serves |
| --- | --- | --- |
| Intel SDM vol. 2, AMD APM, an x86 opcode map (ref.x86asm.net) | Encodings for your hand-written bytes | D1 |
| XED, Zydis, iced-x86, Capstone, `objdump`, `ndisasm` | Disassemblers to decode every ledger independently | D1, ledger audit |
| Agner Fog's manuals and instruction tables, [uops.info](https://uops.info), uiCA, `llvm-mca` | Latency and throughput data to explain why your loops are 2.5x to 4x slower than clang | Ch 115 |
| [AMD64 psABI](https://gitlab.com/x86-psABIs/x86-64-ABI) | The calling convention, already linked in your Codex | D5, D6 |
| [abi-cafe](https://github.com/Gankra/abi-cafe) | Generated cross-compiler ABI tests | Appendix M |
| Ian Lance Taylor's linker series; mold and the wild linker; "Linkers and Loaders" | How linkers lay out sections and apply relocations | D7, D9, D23 |
| ELF gABI, DWARF 5 spec, `readelf`, `dwarfdump` | Binary format and debug info | D7, D13 |
| Linux `tools/include/nolibc` and musl's startup code | Libc-free `_start` and syscall wrappers | D20 |

### Tier 6: testing and evidence (matches Chapter 115)

| Source | What it gives you | Serves |
| --- | --- | --- |
| Csmith, [YARPGen](https://users.cs.utah.edu/~regehr/yarpgen-oopsla20.pdf) | Random programs free of undefined behavior; YARPGen targets loops and vectorization | 100k differential gate |
| C-Reduce / cvise | Shrinks a failing program to a minimal one | Bug triage |
| EMI (equivalence modulo inputs) | Metamorphic testing: change dead code, output must not change | Optimizer testing |
| AFL++, libFuzzer | Coverage-guided fuzzing for your IR and ELF parsers | 100k adversarial gate |
| LLVM `lit` and FileCheck; rustc UI tests; Go `errorcheck` | How to test expected diagnostics and codegen | K-codes, A27 |
| gcc c-torture, c-testsuite, llvm-test-suite | Existing programs you can port to Kru fixtures | A27 |
| Valgrind, ASan, UBSan, `dudect` | Memory errors and statistical constant-time checks | U7, Vol VII |
| Mytkowicz et al., "Producing Wrong Data Without Doing Anything Obviously Wrong"; Coz; hyperfine; Compiler Explorer | Benchmark bias, causal profiling, and diffing your asm against clang | Ch 115 |

### Tier 7: memory, concurrency and security semantics (Volumes III and VII)

| Source | What it gives you | Serves |
| --- | --- | --- |
| Tofte and Talpin region inference, MLKit, Cyclone, Verona | The research ancestors of your arena scope rule | Ch 23 to 26 |
| Rust reference, Rustonomicon, Stacked Borrows and Tree Borrows (Ralf Jung et al.), Miri | A worked UB catalog and pointer provenance models | A10, Ch 117 item 4 |
| Boehm and Adve (2008); Batty et al. (2011); herdtools7, litmus7, CppMem | The C11 memory model and tools to test atomics lowering | A6, D18, App. M |
| Pony reference capabilities | A safe thread-transfer model, your open `Send`/`Sync` decision | Ch 117 item 3 |
| WASI, Deno permissions, Capsicum, Joe-E | Capability systems for your manifest deny lists | Ch 66 |
| `explicit_bzero`, OpenSSL cleanse, `sodium_memzero`, Rust `zeroize` | Wiping that the optimizer cannot delete. Your dead-store elimination must treat secure wipes as volatile | Ch 61 to 64 |
| [Reproducible Builds](https://reproducible-builds.org/docs/source-date-epoch/), Mokhov et al. "Build Systems a la Carte", Salsa | Deterministic builds and a sound incremental cache | Ch 50, 51 |

### Tier 8: math and numerics (supports section 2)

| Source | What it gives you | Serves |
| --- | --- | --- |
| Berkeley SoftFloat and TestFloat | Software IEEE floats and a test suite. Use SoftFloat in the comptime interpreter so compile-time and runtime floats match | A6, A7 |
| Goldberg (1991), Muller's Handbook of Floating-Point Arithmetic, Kahan's notes, Herbie | Float semantics and accuracy | A6 |
| CORE-MATH, CRlibm, musl libm, FreeBSD msun, SLEEF | Correctly rounded or well-bounded math functions, and vectorized ones | A7 |
| Ryu, Dragonbox, Schubfach; Eisel-Lemire (fast\_float) | Shortest float printing and fast, exact float parsing | `fmt`, `num` |
| glam, nalgebra, Eigen, GLM, DirectXMath, Unity.Mathematics, zmath, Odin `core:math/linalg` | Existing vector and matrix types: layout, alignment, handedness conventions | A4, A10 |
| Highway, xsimd, Agner Fog's vectorclass | Portable SIMD API design | A5 |
| GMP internals, Knuth vol. 2, General Decimal Arithmetic spec (Cowlishaw) | Big integer and decimal algorithms | A9 |
| Goto and van de Geijn, "Anatomy of High-Performance Matrix Multiplication"; BLIS | How to write a fast matrix multiply kernel | NumPy-class goals |

### Tier 9: tooling and ecosystem

| Source | What it gives you | Serves |
| --- | --- | --- |
| rust-analyzer architecture notes, Salsa | Incremental, query-based language servers | Q-series |
| tree-sitter, and Kate's KSyntaxHighlighting XML format | Syntax highlighting, which Appendix I says you use in Kate | N4, Appendix O |
| Wadler, "A Prettier Printer"; gofmt | Formatter design with idempotency | N-series |
| Elm's error-message design, rustc's error index, codespan-reporting and ariadne | Rendering your three-part diagnostics | Ch 76 to 80 |
| Go modules (minimal version selection), Cargo lockfile, Nix | Lockfile and dependency resolution designs | A20, A21, M-series |
| rustdoc doctests, mdBook | Compile-tested documentation and a Book | P6, Appendix O |
| `rr`, GDB, LLDB | Record-replay and DWARF-driven debugging | R7 |

### Overdrive potentials (higher risk, high payoff)

- **Equality saturation and e-graphs** (egg, Cranelift's mid-end) to replace hand-ordered optimization passes.
- **Translation validation with an SMT solver** (Alive2 style) so every optimization is checked automatically, which turns your "mechanically testable proof obligation" line into code.
- **Partial evaluation** (weval from the Cranelift author's projects): turn your comptime interpreter into a specializer.
- **Superoptimization** (Souper) to find peephole rules you would not write by hand.
- **A second independent frontend**: compile your fixtures with QBE or a small C-like subset as a second oracle, so you are never judged by only your own compiler.

## Suggested order of attack

Do the measuring tools first, then remove the 16-local limit, then make branches and loops flow through SSA, because everything after that depends on it. Each step has a gate, so you can tell whether it worked.

1. **Make results visible.** Add observable output (my C3) and run every byte ledger through two disassemblers. Gate: oracle tests can see all 32 bits of a result.
2. **Tag the 42 Codex fixtures with the conformance ladder (my C2).** Gate: the scan prints a count per level, so "9 of 42" becomes "9 of the L0 to L1 files".
3. **Stack frames with spills (my C4).** Gate: the "19 live increments" file compiles, and the 16-local rejection test is replaced by a new boundary.
4. **CFG SSA with block parameters, built the Braun way (my C1).** Add dominance and a verifier that runs before and after each pass. Gate: all existing R16 to R18 tests pass, and 100k differential programs match.
5. **Out-of-SSA plus linear scan** (Boissinot, Wimmer and Franz). Gate: the branch benchmark drops below about 2x of `clang -O2`, and the allocator passes a symbolic checker like regalloc2's.
6. **User functions with the SysV ABI.** Gate: abi-cafe scalar and small-struct cases pass. This is conformance level L2.
7. **Structs, arrays, slices, bounds checks, tuples (B1).** Level L3.
8. **References, arenas and the aliasing checks on MIR.** Level L4. Make dead-store elimination treat `secure` wipes as volatile before you enable it.
9. **Generics and traits, then operator traits and math types (A1 to A5).** Level L5. This is when the math structs become possible.
10. **Minimal stdlib, then the HTTP demonstrator** from Chapter 116. Level L6.

If you do only one thing this week, do steps 1 and 2: they cost little and make every later step measurable.
