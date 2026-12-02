# Retained independent review harness

These are exact copied reviewer files and reported logs, not subsequently edited
implementations. To replay the standalone review harness, copy this directory to
a sibling named `r159-review` beside the extracted `Kru-R159`; run review.py there.
It writes only to that review directory. reconstruct.py additionally requires the
preserved R158 tree as a sibling `Kru-R158` for baseline symbol comparison.
The normal maintained tests under tests/r159 need no prior full tree.

Original review paths/logs reflect the actual check environment. Reproducing the
native originator bit-for-bit requires matching GCC13.3/binutils2.42 flags.
The reviewer did not execute timing, full frontend gates or final packaging.
