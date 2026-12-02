# Kru Revised 6 Codex — R58.6 Typed IR Implementation Addendum

**Normative language semantics are unchanged.** `ret` remains the intentional concise return syntax. This addendum records currently implemented serialization and verification behavior, not a change to the target completeness of the Revised 6 Codex.

R58.6's implemented integer HIR wire header is `KRHIR059`, extending the existing bounded `KRHIR037` core with `KRHTYP59` followed by two little-endian 32-bit counts, F declared return type IDs and F fixed 256-byte per-vreg scalar-type maps. Type IDs currently map to `1=i32, 2=i64, 3=u64, 4=u32`. The witness is exactly `16 + 257×F` bytes.

Canonical typed SSA has header `KRSSA059`. After the embedded HIR and ordinary SSA records/PHIs it stores `KRTYP059` followed by three little-endian u32 counts (`N` instructions, `F` functions, `P` allocated PHIs), a reserved zero u32, then N per-record definition type bytes, F×16 potential ABI parameter type bytes, and P PHI type bytes. The native verifier regenerates the entire SSA including the type IDs from HIR rather than trusting a supplied SSA type table. PHI edges must resolve to the same four-scalar type as their variable.

Old HIR and SSA versions continue to be recognized by explicit legacy paths; `KRSSA059` is distinct from historical `KRSSA058`. This metadata is a *transitional* bounded integer implementation. The target generalized IR still requires unique, canonical type IDs and layout descriptors for all Codex types, 32-bit or larger value IDs, full typed CFG/memory SSA, ownership/provenance, register-class/aggregate ABI legalization and scalable allocation. No unsupported features should be silently accepted or presented as implemented.
