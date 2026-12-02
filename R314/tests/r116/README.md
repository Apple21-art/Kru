# Kru R116 — single-field wrapper composition tests

`bash tests/r116/run.sh` verifies six positive native programs through direct and linked builds and typed SSA replay, and 10 rejection cases with atomic output preservation. `python3 tests/r116/differential.py --seed 1161 --cases 240` is an independent development-only full-width randomized constant oracle; it is not part of the Kru production compiler.
