# Native Machine Backend R215: owned-return contract

This addendum documents new source-level transfer syntax. The ABI and Machine IR packet are unchanged from R214.

```
fn build(n:i32)->own buffer {
  own data:buffer=buf(n);
  ret moveown(data);
}
fn main()->i32 {
  own data:buffer=build(64);
  ret buflen(data);
}
```

`->own buffer` is stored as source function metadata in an unused 4-byte signature slot, with the existing `buffer` ABI type tag. Only an `own` lexical local can be moved from a function. The compiler elides only that owner's scheduled release on the selected return path, then runs other defers, validates that the descriptor has not been revoked, and returns the existing typed buffer handle. The caller can adopt the result with `own`. Ownership metadata is gone before Machine type checking and emission; both regular and ownership-returning functions still use the same native scalar ABI.

The compiler requires a directly final top-level `ret moveown(name);` for owned functions, as a conservative guarantee against fallthrough. See `docs/R215-ENGINEERING-REPORT.md` for exceptions and limitations. This change does not imply a general borrow checker or aggregate/foreign ABI implementation.
