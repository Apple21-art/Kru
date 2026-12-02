#!/usr/bin/env bash
# Development-only originator; never used by the production compiler.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/r161-backend
for item in machine/machine37 object/elf-object34 link/elf-link37; do
  name=${item#*/}
  as --64 -o "build/r161-backend/$name.o" "compiler/$item.S"
  ld -s -pie --no-dynamic-linker --build-id=none --hash-style=gnu \
    -o "build/r161-backend/$name.elf" "build/r161-backend/$name.o"
done
as --64 -o build/r161-backend/backend_rusage.o tests/r161/backend_rusage.S
ld -s --build-id=none -z noexecstack -o build/r161-backend/backend_rusage \
  build/r161-backend/backend_rusage.o
