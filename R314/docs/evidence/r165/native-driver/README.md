# R165 native production command transition

`driver75.S` initializes its installation root once, then dispatches explicit
native support, explicit development tooling, and the production command table.
There is no production shell fallback. `commands165.S` owns public production
command and argument dispatch; `pipeline165.S` runs verified native stages with
anonymous file descriptors and atomically publishes an exclusive random output
file. The native resolver receives its installation root and original source
path and returns a complete source snapshot through an anonymous descriptor.

`native_driver_contract.py` checks 29 commands per source mode (plain/imported).
Each run uses `PATH=/nonexistent` and the independent `exec_watch` supervisor,
which intercepts actual descendant `execve`/`execveat` attempts and permits only
ELF images beneath the installation and test-output roots. Merely changing PATH
would not detect an absolute `/bin/bash` fallback. The old driver was observed
attempting `/bin/bash` for typed HIR; the supervisor denied it. All 58 current
command cases have zero denied execs. The three standalone-stage environment
knobs additionally require observed source, SSA and Machine images and the
absence of the fused image.

`native_driver_security.py` checks 22 additional cases: source/output identity,
hardlinks, final symlinks, FIFO rejection, absent output parent, failed source
atomicity and temporary-file cleanup, ephemeral and explicit run status,
standalone modes, object permissions, link aliases and legal/illegal object
counts, successful linking of eight distinct objects, and eight concurrent
builds with identical output bytes.

The JSON in this directory was generated from the integration candidate
`kru165-dev` linked with the real native support and final resolver image
`f6f14063cc9443edbd0f6a8dd296dd96b1ff150fd15645557b2e3e23a9b7fe90`.
It is a transition checkpoint, not the final release qualification. The release
CLI must be rebuilt with the final pin originator and these scripts rerun on it.
The temporary local pin filler and test binary are development-only and are not
part of the production implementation or release package.
