# R273: race-free build publication

* Native wide/backend source and machine-code semantics are unchanged from R272.
* Do not modify `compiler/machine/wide180.sha256` during candidate CLI assembly.
  Build a temporary copy of `commands165.S` whose `.incbin` references
  the staged digest, and a temporary `driver75.S` that includes this copy.
* Guard the R273 rebuild command with a per-repository `flock` lock. This
  prevents simultaneous invocations of this version of the publisher.
* Test four abort points (including the moment after candidate CLI assembly),
  a concurrent-rebuilder attempt, and the candidate pair source smoke.
* Validate before installing both images; rollback all known metadata paths
  after an ordinary publication failure.

Limits: existing old-version rebuild scripts do not participate in R273's
lock; invoking one while publishing can still race. The lock is advisory.
The installed CLI/backend pair is not an atomic transaction for concurrent
readers or power failure. Full compiler parity remains blocked.
