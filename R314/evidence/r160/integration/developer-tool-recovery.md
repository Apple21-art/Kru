# Developer comparator recovery

The first inherited full-suite attempt passed through r92, then r93's Clang
comparator terminated with SIGBUS. This was not a Kru program/compiler failure.
The downloaded Ubuntu libllvm18 package hash matched the archive index, but the
workspace-extracted libLLVM.so.1 was93,058,048B instead of its tar entry's
123,215,144B. Re-extracting that one member into private /tmp storage restored
Clang compilation. The initial full-suite failure log remains full-suite.log.
Developer tool files are excluded from the delivered Kru archive. No comparator
was replaced by another implementation or faked to obtain a pass.
