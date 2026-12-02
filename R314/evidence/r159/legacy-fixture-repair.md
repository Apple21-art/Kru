The second actual full attempt passed114groups then stopped in r156. The private
NULL-input fixture passed cap257 for n32, expecting the old local258-word check
to reject before input access. R159 needs only194local words, so257 is sufficient
and NULL is outside bz_3n's private valid-input contract. The resulting segfault
was a stale private-capacity fixture, not a valid public arithmetic invocation.

Repair: retain the exact same early-capacity/unchanged-buffer assertion with
literal cap193 (independently32+33+64+65-1). All public validation, error atomics,
query contracts and production bytes are unchanged. Add an unmodified clean
control before r156's six mutant trials so unrelated fixture failures cannot
kill every mutant. The affected fixture and mutation group were rerun before
restarting both actual complete project commands. Old attempt logs retained.

The maintained fixture now uses valid zero-dividend/normalized-divisor arrays
instead of NULL. Future private-layout changes therefore produce an assertion
rather than undefined pointer access. The insufficient193-word capacity and
unchanged-buffer checks remain.
