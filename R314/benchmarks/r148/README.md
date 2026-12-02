# Private paired arithmetic study

Run `python3 benchmarks/r148/run.py`, then `python3 benchmarks/r148/analyze.py`.
Development dependencies: GCC13.3/binutils2.42 and system GMP6.3.0 with64-bit limbs. Production Kru reconstruction has none of these dependencies. The observer reconstructs native objects and uses genuine indirect calls for candidate, baseline and GMP (dlsym), with equal exact operation/outputs and allocated caller buffers outside timing. GMP mpn assumes valid inputs; Kru's public ABI validates capacities/aliases. That difference is disclosed, not removed from the measured public APIs.

Mode0: multiplication speed; mode1: minimum-scratch division; mode2: optional expanded-scratch division. Implementations0 R147,1 R148,2 GMP,3 identical R148 A/A. The frozen exact R147 native object is retained as hexadecimal experimental input, outside any installed profile.

Five deterministic seeds, three timed trials, two calibration rounds,15ms target batches, two process runs, reverse case order on the second run, rotated/reversed implementation order. All full product or quotient/remainder buffers are checked against GMP after each batch. Raw sample count is not a count of independent programs. Five seed-block bootstrap intervals use5,000 resamples after medians within each process. Report A/A effects and all losses.

The164 cases include80 multiplication shapes and42 division shapes in each scratch mode. Dimensions include odd/crossover widths, near-square,1:2,1:4,1:8/thin rectangles, short quotients and threshold-adjacent inputs. The original46 multiplication cases remain. Separate mathematical tests cover empty/untrimmed/sparse/error/overlap cases that cannot be forced through GMP mpn's different preconditions.

CPU model, boot identity, observer/object/GMP identities and case matrix are pinned in final-manifest.json. Different hosts or binaries cannot resume one window. Timing covers warm library calls; no physical cold disk/cache, cycles, energy or peak RSS claims. Missing fields are UNKNOWN. No universal GMP/NumPy, cross-architecture or source-compiler claim.
