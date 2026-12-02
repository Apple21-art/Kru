#!/usr/bin/env bash
# Optional comparator only; never used by normal Kru builds or runtime.
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: build_openblas153.sh PRIVATE_DEVELOPMENT_DIRECTORY' >&2;exit 2; }
mkdir -p "$1"
python3 - "$1" <<'PY'
from pathlib import Path
import sys,urllib.request,tarfile,hashlib
root=Path(sys.argv[1]).resolve();p=root/'OpenBLAS-0.3.34.tar.gz'
if not p.exists():
 with urllib.request.urlopen('https://github.com/OpenMathLib/OpenBLAS/releases/download/v0.3.34/OpenBLAS-0.3.34.tar.gz',timeout=60) as src,p.open('wb') as dst:
  while b:=src.read(1048576):dst.write(b)
assert hashlib.sha256(p.read_bytes()).hexdigest()=='cd7e129868320cc2d033afa920e31202dfe0b8066a5b66661900ccc0f197dfed'
if not (root/'OpenBLAS-0.3.34').exists():
 with tarfile.open(p) as t:t.extractall(root,filter='data')
PY
cd "$1/OpenBLAS-0.3.34"
make -j6 TARGET=HASWELL BINARY=64 INTERFACE64=1 NUM_THREADS=9 NO_LAPACK=1 NOFORTRAN=1
# Runtime benchmark explicitly sets one thread; MAX_THREADS=9 is build capacity.
