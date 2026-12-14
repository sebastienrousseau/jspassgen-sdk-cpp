#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Source compatibility with the previous release. The SDK ships as
# source (docs/adr/0002), so what must keep working is a caller's code.
# This takes the last v* tag before this tree's version, keeps that
# release's examples/ and tests/ files whose quoted includes are all
# public headers (jspassgen/...) or the test support (support/...), and
# compiles and links them against this tree's headers and library
# (tests/api/CMakeLists.txt). They are not run: their version assertions
# change every release. Any compile or link error fails. With no
# earlier tag there is nothing to compare against, and it passes.
#
# Usage: scripts/api-check.sh [build-dir]   (default build-api; CMAKE
# overrides the cmake binary)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
cmake="${CMAKE:-cmake}"

version=$(sed -n 's/^project(jspassgen VERSION \([0-9.]*\) .*/\1/p' CMakeLists.txt)
[ -n "$version" ] || { echo "api-check: no version in CMakeLists.txt" >&2; exit 1; }
# A shallow clone has no tags to find: fail rather than pass unchecked.
if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
  echo "api-check: shallow clone; fetch the full history and tags" >&2
  exit 1
fi
if ! tag=$(git describe --tags --abbrev=0 --match 'v*' --exclude "v${version}" HEAD 2>/dev/null); then
  echo "api-check: no v* tag before v${version}: nothing to compare against"
  exit 0
fi

mkdir -p "${1:-build-api}"
build=$(cd "${1:-build-api}" && pwd)
baseline="$build/baseline"
rm -rf "$baseline"
mkdir -p "$baseline"
git archive "$tag" | tar -x -C "$baseline"

# The quoted includes of a file that name neither a public header nor
# the test support.
private_includes() {
  grep -E '^[[:space:]]*#[[:space:]]*include[[:space:]]*"' "$1" |
    grep -vE '"(jspassgen|support)/' || true
}

programs=()
tests=()
while IFS= read -r file; do
  rel=${file#"$baseline"/}
  if [ -n "$(private_includes "$file")" ]; then
    echo "api-check: ${tag} ${rel}: skipped, includes a header that is not public"
  elif grep -qE '^int main\(' "$file"; then
    programs+=("$rel")
  else
    tests+=("$rel")
  fi
done < <(find "$baseline" \( -path "$baseline/examples/*" -o -path "$baseline/tests/*" \) \
  -name '*.cpp' | sort)
if [ ${#programs[@]} -eq 0 ] && [ ${#tests[@]} -eq 0 ]; then
  echo "api-check: ${tag} has no example or public-header test to compile" >&2
  exit 1
fi
echo "api-check: ${tag} programs: ${programs[*]:-none}"
echo "api-check: ${tag} tests: ${tests[*]:-none}"

list() { local IFS=';'; echo "$*"; }
"$cmake" -S . -B "$build" -DCMAKE_BUILD_TYPE=Debug -DJSPASSGEN_BUILD_TESTS=ON \
  -DJSPASSGEN_BUILD_EXAMPLES=OFF -DJSPASSGEN_INSTALL=OFF \
  -DJSPASSGEN_API_BASELINE="$baseline" -DJSPASSGEN_API_VERSION="${tag#v}" \
  -DJSPASSGEN_API_PROGRAMS="$(list "${programs[@]}")" \
  -DJSPASSGEN_API_TESTS="$(list "${tests[@]}")"
"$cmake" --build "$build" --target jspassgen_api_check --parallel
echo "api-check: ${tag}'s ${#programs[@]} programs and ${#tests[@]} test files compile and link against ${version}"
