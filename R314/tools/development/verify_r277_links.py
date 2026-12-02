#!/usr/bin/env python3
"""Audit symbolic links used by R277 generation kit; local, unsigned consistency only."""
import json
import os
from pathlib import Path
import sys

ROOT=Path(__file__).resolve().parents[2]

def links():
    result={}
    for here, dirs, files in os.walk(ROOT, followlinks=False):
        for name in [*dirs,*files]:
            p=Path(here)/name
            if p.is_symlink():
                result[p.relative_to(ROOT).as_posix()]=os.readlink(p)
        dirs[:]=[d for d in dirs if not (Path(here)/d).is_symlink()]
    return dict(sorted(result.items()))

def main():
    recorded=json.loads((ROOT/'R277_SYMLINKS.json').read_text())
    actual=links()
    if actual!=recorded:
        new=set(actual)-set(recorded)
        missing=set(recorded)-set(actual)
        changed={k for k in set(recorded)&set(actual) if recorded[k]!=actual[k]}
        print('R277 link mismatch', 'extra', sorted(new), 'missing', sorted(missing), 'changed', sorted(changed), file=sys.stderr)
        return 1
    for rel,target in actual.items():
        p=ROOT/rel
        try:
            resolved=p.resolve(strict=True)
            if not resolved.is_relative_to(ROOT.resolve()):
                print(f'R277 link escapes kit: {rel} -> {target}', file=sys.stderr)
                return 1
        except (OSError,RuntimeError):
            print(f'R277 broken/circular link: {rel} -> {target}', file=sys.stderr)
            return 1
    print(f'Verified {len(actual)} generation symbolic links (local unsigned inventory).')
    return 0

if __name__=='__main__':
    raise SystemExit(main())
