# Revised 6 Codex — R58.11 Implementation Addendum

**Status: implemented bounded subset, not a normative change to the original Codex.**

R58.11 makes one part of Chapter 30's deterministic aggregate layout rules executable inside the first-party Linux x86-64 compiler. Named field structs, tuple structs, and unit structs have declaration-order static layouts computed during compilation. All fields align naturally; the enclosing structure's alignment is the maximum field alignment; final sizes round up to that alignment. A fixed-length array repeats the complete element stride. Every size/offset arithmetic step is checked for overflow, preventing miscomputed or wrapped layouts.

This subset additionally enforces unique aggregate/field names, finite bounds (64 declarations, 64 fields, 16 levels of nested layout descriptors), and resolution of by-value named dependencies already declared earlier in the translation unit. Unsupported attributes, incomplete types and unsupported runtime aggregate operations remain errors.

The type layout descriptors are **source-stage only** and are not canonical type identities propagated through HIR/SSA/Machine IR. When struct construction, field access, aggregate ABI lowering, ownership and provenance are implemented, they must derive from the same layout representation, with a new versioned type-table wire format and verifier. This addendum does not claim those systems exist already.

No Codex keyword changes: `fn`, `let`, `var`, `mut`, and **`ret` remain concise**.
