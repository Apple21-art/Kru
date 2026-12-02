# R165 native transition — latest user steering

User explicitly requires removing Bash from all production compiler/import paths.
The prior scoped tail-lowering design is superseded. Its completed math/QR/backend
work, 123-group pass, reviews, and reproducible images are a pre-transition base,
not a claim that production is already all-native.

Required: full assembly resolver retaining local/standard/legacy paths, folder
ordering, aliases/direct aliases/self/dotted calls/fields, cycle/module/source caps
and failure atomicity; native driver imports and source/IR/run/check/link commands;
native R0/R2 bootstrap/repair and all runtime-object reconstruction/list/aliases.
No compatibility-shell fallback for supported production operations. Developer
oracles/build originators remain explicit separate tooling; no production host C,
Python, Bash, sed, grep, sha256sum, dirname or mv/cp dependency.

Proof: /nonexistent PATH builds with imports and project layouts, actual exec
supervision/denial of shell interpreter paths, native missing-image recovery,
R0/R2 fixed-point and object identity, semantic parity with immutable R164,
security/atomicity/concurrency, broad regression and honest timings. Preserve
all mathematical improvements. R165 release remains unfinished until these gates.
