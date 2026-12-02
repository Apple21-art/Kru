# KFP, Kru Floating Points

KFP is an experimental CPU library for quantizing, dequantizing and taking dot products of block-scaled FP8 vectors. The Linux x86-64 object uses caller-owned memory. Its public ABI is in `include/kru_kfp169.h`.

Each consecutive group of up to 32 elements stores one byte per FP8 element and one shared scale byte. Select E4M3FN for greater significand precision or E5M2 for greater range within a group. The scale is an E8M0 exponent and byte `s` encodes `2^(s-127)`. Byte 255 is reserved. A group of zeros uses `s = 127` and retains each zero's sign.

For each nonzero group, KFP selects the smallest supported power of two for which `max(abs(input)) ≤ max_finite_fp8 × scale`. It divides each input by that scale and rounds the FP8 encoding to nearest, ties to even, including subnormals. Binary32 input and output are `uint32_t` bit encodings. Input NaNs and infinities are rejected. Decoding finite payloads whose value exceeds binary32 range returns signed infinity.

`kru_kfp_dot` accepts a pair of equally long views, including mixed formats. It forms each group sum exactly in a bounded integer, applies the shared scale product by shifting into separate 640-bit positive and negative accumulators, and rounds the final difference once to binary64. Exact zero returns +0. The payload rounding from quantization is part of the input to this calculation. The dot cannot recover information lost during quantization.

The API validates declared lengths, address arithmetic, format, finite encodings and disjoint writable spans. Input views may overlap each other. Their descriptor, value and scale bytes must remain readable and stable until the call finishes. Errors preserve the output, and successful calls preserve capacity tails. See `include/kru_kfp169.h` for status codes.

R169 tests compare encoding, decoding and the dot with a Python rational oracle. The benchmark compares two exact-dot implementations on the same host and records a synthetic quantization workload. Run `tests/r169/kfp.py` and `tests/r169/kfp_benchmark.py` with the built object to reproduce the corresponding checks. The block size and E8M0 convention are described by the [OCP Microscaling Formats specification](https://www.opencompute.org/documents/ocp-microscaling-formats-mx-v1-0-spec-final-pdf) and [NVIDIA cuDNN](https://docs.nvidia.com/deeplearning/cudnn/frontend/latest/operations/BlockScaling.html).
