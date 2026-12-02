# R167 planned real convolution

The `science160` object exports three additional functions for full binary64 linear convolution with a fixed kernel. Call `kru_sci160_convolve_fft_sizes` once for the two lengths, `kru_sci160_convolve_fft_plan` with the kernel, and `kru_sci160_convolve_fft` for each input. All three functions and their status codes are declared in [the public header](../../../../include/kru_science160.h).

For input length `A` and kernel length `B`, let `N` be the least power of two at least `A+B-1`. All counts below are doubles. The sizing outputs are separate `size_t` objects.

| Buffer | Required count | Use |
| --- | ---: | --- |
| Kernel | `B` | Read while creating the plan |
| Plan | `2*N+4` | Written during planning and read during execution |
| Planning scratch | `2*N` | Temporary storage for plan creation |
| Execution scratch | `N` | Separate writable storage per execution |
| Output | `A+B-1` | Written on success |

The plan owns a copy of the transformed kernel. A caller can release the kernel and planning scratch after setup. The same read-only plan can serve concurrent calls with disjoint writable buffers. Plan spans, output spans and workspace spans include the full declared capacities when checking for overlap. A noncryptographic 64-bit checksum detects accidental corruption of the opaque plan. The plan has no stable serialization format across ABI versions.

Execution packs adjacent real samples into a complex FFT of length `N/2`. Forward decimation in frequency and inverse decimation in time use the same bit-reversed spectrum order, so the two transforms need no standalone permutation. The runtime combines conjugate bins, multiplies by the saved kernel spectrum, and reconstructs the packed inverse input in place. SSE2 handles pairs of binary64 lanes. The length-one case is a scalar multiply. Both planning and application take `O(N log N)` operations for `N > 1` and use caller-owned memory.

The FFT has its own rounding profile, especially for near-zero outputs after cancellation. Finite input can produce `KRU_SCI160_RANGE` if a transform intermediate exceeds the binary64 range. Both functions check finiteness before committing their result. Failed plan creation leaves the plan untouched, and failed execution leaves the output untouched. The existing compensated direct convolution API also supports full convolution with `A+B-1` scratch doubles and `O(A*B)` operations.

## Native comparison

All timings use one pinned CPU and direct native ABI calls inside native repetition loops on an AMD EPYC 9V74. The benchmark extracts the released R166 Daily archive by SHA-256, reconstructs its original `science160` object using the archived `kru` binary, and verifies the object's digest before linking. The R166 complex FFT workload builds full convolution from the released forward and inverse FFT functions with a prepared kernel spectrum. The FFTW 3.3.10 peer uses `FFTW_ESTIMATE`, reusable real forward and inverse plans, finite input/output scans, inverse normalization, and the same power-of-two padding and full output as Kru. R167 additionally validates buffer spans and the plan checksum each time. All buffers are allocated before timing. No interpreter boundary is included in a timed call.

The values below are medians in microseconds across three input seeds and three rotated/reversed trial groups per seed. Each method uses calibrated batches targeting at least 7 ms. R166 direct has no setup operation. FFTW setup includes warm planner calls, the kernel FFT, and plan destruction. Kru setup includes twiddle generation and the kernel FFT.

| Input × kernel | N | R167 apply | R166 direct | R166 complex apply | FFTW apply | R167 setup | R166 complex setup | FFTW setup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16 × 16 | 32 | 0.228 | 0.429 | 0.622 | 0.155 | 0.368 | 0.444 | 13.502 |
| 64 × 64 | 128 | 0.965 | 7.069 | 2.770 | 0.376 | 1.352 | 1.864 | 13.784 |
| 256 × 256 | 512 | 4.341 | 129.493 | 12.375 | 1.746 | 5.919 | 8.244 | 26.517 |
| 1,024 × 1,024 | 2,048 | 19.672 | 2,403.209 | 55.596 | 6.784 | 23.918 | 34.738 | 29.183 |
| 1,500 × 901 | 4,096 | 45.137 | 3,346.232 | 125.860 | 16.216 | 52.263 | 78.119 | 34.928 |
| 4,096 × 64 | 8,192 | 96.020 | 881.762 | 282.517 | 43.476 | 109.785 | 169.113 | 43.861 |
| 4,096 × 4,096 | 8,192 | 93.599 | 33,613.025 | 270.663 | 43.638 | 122.825 | 167.616 | 44.233 |
| 8,192 × 513 | 16,384 | 245.043 | 11,342.106 | 634.465 | 109.850 | 251.710 | 380.214 | 79.189 |
| 16,384 × 17 | 32,768 | 504.059 | 1,482.345 | 1,382.586 | 227.057 | 506.265 | 810.134 | 115.790 |

R167 repeated application is 1.97–351.21× faster than R166 direct and 2.64–3.01× faster than R166 composed complex FFT by median paired ratios. FFTW applies 1.45–2.91× faster than R167 across these same shapes. At 16 × 16, adding setup makes a single R167 call slower than R166 direct. A/A shape medians span 0.979–1.085 and individual A/A ratios span 0.494–1.902. The largest R167 error across the timed inputs was `6.78e-16` of the maximum absolute compensated-direct result. [Raw observations](benchmark-raw.ndjson), [paired ratios and error by shape](benchmark-summary.json), and [environment and hashes](benchmark-metadata.json) accompany the results.

R166's composed complex FFT requires `3*N` retained twiddle/kernel doubles and `4*N` apply scratch doubles. R167 uses `2*N+4` and `N` respectively. The FFTW wrapper retains `N+2` filter doubles and two FFTW plan handles, with `2*N+2` doubles for the real and frequency work arrays. FFTW internal plan storage is outside those counts. All counts exclude the input and output.

## Reference methods

- FFTW exploits Hermitian redundancy in real transforms and provides reusable native plans with optional search-based planning. The measured FFTW configuration uses its estimate planner. [Real-data transforms](https://www.fftw.org/fftw3_doc/One_002dDimensional-DFTs-of-Real-Data.html) · [Plan execution](https://www.fftw.org/doc/Using-Plans.html) · [Planner flags](https://www.fftw.org/doc/Planner-Flags.html)
- PocketFFT supports real and complex transforms, uses Bluestein for large prime factors, and supplies a broader transform and length range than this radix-2 convolution. [PocketFFT upstream](https://github.com/mreineck/pocketfft)
- SciPy offers direct/FFT method selection, overlap-add for very unequal inputs, and smooth padded FFT lengths. The accuracy tests use SciPy `fftconvolve` and independent long-double direct convolution. Native timings use the FFTW C ABI. [Method selection](https://docs.scipy.org/doc/scipy/reference/generated/scipy.signal.choose_conv_method.html) · [FFT convolution](https://docs.scipy.org/doc/scipy/reference/generated/scipy.signal.fftconvolve.html) · [Overlap-add](https://docs.scipy.org/doc/scipy/reference/generated/scipy.signal.oaconvolve.html) · [Padding lengths](https://docs.scipy.org/doc/scipy/reference/generated/scipy.fft.next_fast_len.html)

## Reproduction

Run from the Working Kit. The contract tests use Python, NumPy and SciPy. The benchmark harness requires GCC, GNU binutils and FFTW 3 at `libfftw3.so.3`. The native reconstruction and link use the shipped Kru driver, and the resulting test executable has no ELF interpreter or dynamic section.

```sh
python tests/r167/signal_native.py
python tests/r167/signal_contract.py
python tests/r160/check_native.py
./kru runtime object science160 /tmp/r167-science160.o
taskset -c 3 python tests/r167/signal_bench.py \
  --r166-daily /path/to/Kru-R166-Daily-Use.zip \
  --object /tmp/r167-science160.o --output /tmp/r167-signal-benchmark
```

The new contract tests cover 16 length pairs, plan reuse and immutability, read-only overlap, scaled values, impulses, subnormals, arithmetic overflow, invalid spans, corrupt plans, aliasing and both allocation edges. The inherited science suite passes 13 tests and 42 protected-page calls. The frozen object is 21,392 bytes and has 24 exports, zero imports and zero writable section bytes. The developer originator and assembly ledger both reproduce it exactly. Its 4,174 instruction boundaries agree between GNU and LLVM decoders. [Qualification log](qualification.log) · [Decoder record](decoder.json)
