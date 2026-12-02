# R231 verification evidence

The inherited release suite was executed in two portions on the same rebuilt
R231 compiler: `inherited-part-one.log` records rebuild/bootstrap, baseline
ISA and R229/R228 initial checks; the first aggregate command reached its
execution-window limit, so `inherited-part-two.log` records the remaining
inherited gate sequence and its `TEST_SEQUENCE_RC=0`. No gate was marked as
passed merely because it began. `new-and-rechecked-gates.log` contains direct
R230 and R231 tests and the corrected R229 compiler scaling test, all passing.

Run `sh tools/development/rebuild_r231_native.sh` to execute these gates in
one command on a machine without the execution-window restriction. This
log structure is not a claim that a single uninterrupted aggregate run was
completed during this validation session.
