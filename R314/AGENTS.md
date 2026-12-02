# Kru engineering requirements

The user requires correctness across the whole feature, with tough and varied
positive, negative, boundary and interaction tests. Keep this requirement in
force for future compiler work; a single demonstration is not feature parity.

- State the implemented domain, unsupported cases and safety preconditions.
- Test applicable widths/signedness, zero/one/large sizes, boundaries, malformed
  inputs, alternate CFGs, aliases, lifetimes and interactions with other features.
- Verify complete observable behavior: full-width values, effects and their
  order, traps, exit state, diagnostics/status and publication artifacts. Low-byte
  process exit values alone do not establish wide-integer correctness.
- Include independent mathematical/interpreter oracles and retained executable
  references. Do not treat agreement between routes sharing code as independent
  proof. Verify optimizer decisions and deliberate rejection boundaries as well
  as successful execution. Mutation tests must distinguish valid mutations from
  invalid ones and must check for crashes and partial publication.
- Exercise GPR allocation, spills, PHI transfers, syscall clobbers and relevant
  ABI/ownership/FP/debug interactions. Explicitly mark dimensions outside the
  changed path's supported domain; do not claim they are implemented there.
- Keep regressions for failures; make randomized cases deterministic and retain
  failing inputs. Update the coverage matrix and run the appropriate full gate.
- Report test fixtures and coverage separately from repeated invariant assertion
  counts. Finite tests are evidence, not proof that every possible program works.
- Preserve first-party native assembly compilation, working public commands,
  explicit fallback provenance, atomic no-overwrite output and clean rebuilds.
- Keep the mature backend until full replacement parity, bootstrap, ownership,
  ABI, optimization, FP, debug and compatibility gates actually pass.
- Measure GCC/Clang and other competitors fairly, publish losses/unmeasured
  categories, and never infer universal superiority from a finite scorecard.
