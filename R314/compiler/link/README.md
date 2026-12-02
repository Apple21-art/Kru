# R37 bounded native static-PIE ELF linker

`elf-link37.elf.hex` and `elf-link37.bundle.hex` independently reconstruct the
same freestanding syscall-only x86-64 linker through Kru R0 and R2. The `.S`
file and `development_build.py` are offline development ledgers, requiring
GNU `as`/`ld` only when deliberately regenerating the pinned release bytes.
Normal bootstrap, linking, and `tests/link37/run.sh` invoke no host assembler,
host linker, C runtime, Python, or system dynamic loader.

The wire ABI remains `KRULNK35`, little-endian `u32 count`, `u32 reserved=0`,
`count` object lengths, then concatenated ELF object bytes. The native program
reads standard input, emits exactly one complete ELF image on standard output,
and returns 0, or returns 1 without emitting image bytes for rejected input.
The CLI owns filesystem validation and atomic publication.

Supported inputs are ELF64 little-endian x86-64 ET_REL, with up to 32 sections
and one symbol table per object. Any number of allocated executable, read-only,
initialized writable PROGBITS sections, and writable NOBITS sections can be
combined. Output is ET_DYN static PIE: headers/text in RX PT_LOAD, optional
read-only PT_LOAD, optional RW PT_LOAD, and an NX GNU_STACK. Protection classes
start on separate 4096-byte pages; allocated section alignment is honored up to
4096. NOBITS increases RW `p_memsz`, never `p_filesz`; Linux supplies zero-filled
storage, including the partial final file page and subsequent BSS pages.

SHT_RELA may target any supported PROGBITS section and must reference that
object's symbol table. Section offsets, symbol extents, relocation writes,
metadata arithmetic, signed addends, and narrowing are checked before output.
Local symbols are object scoped. Strong global definitions override weak ones,
including references from the weak definition's object. Duplicate strong names
reject even if unused. With only weak definitions the first input definition
wins. Undefined strong references reject. Undefined weak names evaluate to zero
only in accepted absolute relocations; PC-relative references to such names
reject because they would depend on the runtime load bias.

| Relocation | Accepted provenance and checks |
| --- | --- |
| R_X86_64_PC32 (2), PLT32 (4) | Defined allocated symbol, `S+A-P`, signed 32-bit checked |
| R_X86_64_PC64 (24) | Defined allocated symbol, `S+A-P`, signed arithmetic checked |
| R_X86_64_32 (10) | SHN_ABS or undefined weak zero, unsigned 32-bit checked |
| R_X86_64_32S (11) | SHN_ABS or undefined weak zero, signed 32-bit checked |
| R_X86_64_64 (1) | SHN_ABS or undefined weak zero, `S+A` modulo 2^64 |

Absolute relocations against allocated symbols reject: storing their image
address without runtime relocation would produce incorrect pointers after ASLR.
R_X86_64_RELATIVE (8), GOT relocations, REL, dynamic linking, shared libraries,
archives, TLS, COMDAT/groups, SHN_COMMON, extended section numbering, and
allocated flags beyond WRITE/ALLOC/EXECINSTR are unsupported and reject. PC64 is
a link-time relative displacement; this implementation makes no dynamic-linker
or runtime-relative-relocation claim. Nonallocated metadata is not emitted.
Relocations targeting NOBITS or nonallocated sections reject.

Bounds are 1–8 objects, 64–16384 bytes per object, packet smaller than 131072
bytes, at most 512 symbols per object, 1024 relocations per relocation section,
262144 output bytes, and 1048576 bytes of image virtual extent. Inputs may contain
empty sections; zero alignment means one byte per ELF convention. A relocation
may name a section-end label, but `_start` must point inside executable storage.

Release ELF SHA-256:
`c2018bcfbd819e56acc1191561397fa7546ed263b59e85cad28eed09712b8878`

Decoded R2 bundle SHA-256:
`5212277635822f5680eaaff800acc25a1e05d7ab613fd9a9d0c147f08ca1b83f`

ABS64 arithmetic is checked against an explicitly executed GNU ld 2.42 reference
using the same pinned object bytes. The cases include setting bit 63, negative
addends, unsigned carry, signed underflow, and two high-bit operands. Full-width
ABS64 stores `S+A` modulo 2^64; the 32/32S narrowing checks remain unchanged.
The reference command, resulting five qwords, and exit status are recorded in
the original snapshot under `tests/link37/logs/gnu-abs64-reference.log`.

The root `SHA256SUMS` pins the source and textual hex files. Development tests in
`tests/link37/development_test.py` execute reconstructed native code against
pinned ELF fixtures; `development_fuzz.py` mutates ELF metadata deterministically
and checks rejection or well-formed segment bounds without executing mutated
output. Logs record the initial expected feature failure, null metadata
regression failure, reconstruction hashes, 51 native link cases, and 1000
mutation cases. These are bounded qualification, not a proof for arbitrary ELF.
