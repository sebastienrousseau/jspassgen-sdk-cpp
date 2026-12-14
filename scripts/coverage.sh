#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# The coverage gate. Builds the library and the GoogleTest suite with
# GCC's --coverage in a build directory of its own, runs ctest, and has
# gcovr measure the line and branch coverage of the library only (src/
# and include/jspassgen/, not the tests or examples), counting each
# source line once (--merge-lines). It fails when either is below its
# floor. DEVELOPMENT.md ("Coverage") lists what is not covered and why.
#
# The floors hold for the Linux backend (getrandom) built by GCC. On
# another system, when COV_CXX is not GCC, or without gcovr, it says so
# and skips; CI always runs it.
#
# Usage: scripts/coverage.sh [build-dir]   (default build-coverage;
# CMAKE, CTEST, GCOVR, GCOV, COV_CC and COV_CXX override the tools, and
# GCOV must be the gcov of COV_CXX's GCC)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# The floors in percent: the measured coverage, rounded down. Raise them
# when coverage rises; never lower them.
line_floor=92
branch_floor=67

cmake="${CMAKE:-cmake}"
ctest="${CTEST:-ctest}"
gcovr="${GCOVR:-gcovr}"
gcov="${GCOV:-gcov}"
cc="${COV_CC:-gcc}"
cxx="${COV_CXX:-g++}"
build="${1:-build-coverage}"

if ! command -v "$gcovr" >/dev/null 2>&1; then
  echo "coverage: $gcovr not found: coverage gate skipped (CI runs it)"
  exit 0
fi
compiler=$("$cxx" --version 2>/dev/null || true)
if [ "$(uname -s)" != Linux ] || [[ "$compiler" != *"Free Software Foundation"* ]]; then
  echo "coverage: the floors hold for GCC on Linux, not $cxx on $(uname -s): skipped (CI runs it)"
  exit 0
fi

"$cmake" -S . -B "$build" -DCMAKE_BUILD_TYPE=Debug -DJSPASSGEN_WERROR=ON \
  -DJSPASSGEN_BUILD_EXAMPLES=OFF -DJSPASSGEN_INSTALL=OFF \
  -DCMAKE_C_COMPILER="$cc" -DCMAKE_CXX_COMPILER="$cxx" \
  -DCMAKE_CXX_FLAGS=--coverage -DCMAKE_EXE_LINKER_FLAGS=--coverage
"$cmake" --build "$build" --parallel
# Counts from an earlier run stay in the .gcda files and could hide a
# drop, so every run starts from zero.
find "$build" -name '*.gcda' -delete
"$ctest" --test-dir "$build" --output-on-failure
"$gcovr" --root . --filter 'src/' --filter 'include/jspassgen/' --merge-lines \
  --gcov-executable "$gcov" --txt-metric line --txt-metric branch --txt-summary \
  --fail-under-line "$line_floor" --fail-under-branch "$branch_floor" "$build"
echo "coverage: lines and branches at or above their floors (${line_floor}% and ${branch_floor}%)"
