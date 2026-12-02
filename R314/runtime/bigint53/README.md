# R143 native BigInt object: shared unsigned rectangular entry

The bigint53 object now additionally exports `kru_mp52_mul_rect`, declared by
`include/kru_mp52.h` (include that header separately from `include/kru_bigint53.h`). It multiplies
unequal unsigned lengths directly with zero scratch. Signed `kru_big53_mul`
uses the same rectangular magnitude kernel for unequal lengths, with sign
validation at the signed ABI boundary. Equal lengths keep the balanced
multiplication and scratch contract.

See runtime/math52/README.md and docs/R143-ENGINEERING-REPORT.md for the checked
span/alias/capacity contract, thin-product measurements and balanced losses.
This is a native ABI extension, not a Kru-source BigInt type. Normal object
reconstruction uses pinned Kru R0/R2 images; host tools are development only.
