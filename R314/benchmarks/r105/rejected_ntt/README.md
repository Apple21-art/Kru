# Rejected exact Montgomery NTT experiment

This independent exact two-prime NTT implementation passed 700 GMP product-oracle cases and uses only caller-owned scratch, but on this test host it was about 4x slower than the existing Kru Toom engine at 8192 limbs and 12x slower than GMP. It is **not** linked into or selected by the pinned runtime. The result is preserved for future transform research, not evidence of a GMP win. Compile and test separately using a host C compiler and GMP for the oracle.
