<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions
advance in `0.0.1` steps in lockstep with the jspassgen suite.

## [0.0.26] - Unreleased

### Changed

- Version 0.0.26, in lockstep with the jspassgen suite: `CMakeLists.txt`,
  `CITATION.cff`, the SECURITY and SUPPORT tables, the install snippets,
  the bug template, the package test and the README demo.

### Fixed

- The README, DEVELOPMENT.md and GOVERNANCE.md spoke of releases in the
  future tense, as written before 0.0.22; GitHub releases with a source
  archive have shipped since. The README's suite paragraph says every
  member has shipped 0.0.25.

## [0.0.25] - 2026-12-08

### Changed

- Version 0.0.25, in lockstep with the jspassgen suite: `CMakeLists.txt`,
  `CITATION.cff`, the SECURITY and SUPPORT tables, the install snippets,
  the bug template and the package test.
- Workflow actions, from Dependabot: `github/codeql-action` 4.39.3 to
  4.39.5, `actions/setup-node` 7.1.0 to 7.2.0 and
  `ossf/scorecard-action` 2.5.0 to 2.6.0, each still pinned by commit
  SHA.
- The README logo loads from cloudcdn.pro
  (`https://cloudcdn.pro/jspassgen/v1/logos/jspassgen.svg`, the same
  bytes) instead of raw.githubusercontent.com, as jspassgen's own README
  does since 0.0.25.

### Fixed

- The release notes' checksums list `SHA256SUMS` itself, so every
  asset attached to a release has its SHA-256 in the notes. The 0.0.23
  and 0.0.24 notes omitted it; the 0.0.24 notes were corrected.

## [0.0.24] - 2026-11-21

### Added

- Releases carry their SLSA build provenance. The release workflow
  attests every release file with `actions/attest-build-provenance`,
  signed through Sigstore and stored as a GitHub attestation, and
  attaches the bundle, listed in the release checksums, as
  `jspassgen-sdk-cpp-<version>.intoto.jsonl`. Check a download with
  `gh attestation verify <file> --repo sebastienrousseau/jspassgen-sdk-cpp`.
  This answers the OpenSSF Scorecard Signed-Releases check.

### Changed

- Version 0.0.24, in lockstep with the jspassgen suite: `CMakeLists.txt`,
  `CITATION.cff`, the SECURITY and SUPPORT tables, the install snippets,
  the bug template and the package test.

## [0.0.23] - 2026-11-20

### Added

- A libFuzzer target for `random_int`'s contract
  (`tests/fuzz/random_int_fuzz.cpp`): `max` below 1 is rejected, results
  stay in `[0, max)`, the rejection threshold is exactly 2^64 mod `max`,
  and the rejection sampling takes the first accepted word and reduces
  it modulo `max`. `make fuzz` and the CI `fuzz` job run it with Clang,
  ASan and UBSan for 60 seconds; ctest replays its seed inputs on every
  platform.
- `.github/CODEOWNERS`: the maintainer owns every file.

### Changed

- Version 0.0.23, in lockstep with the jspassgen suite: `CMakeLists.txt`,
  `CITATION.cff`, the SECURITY and SUPPORT tables, the install snippets,
  the bug template and the package test.

## [0.0.22] - 2026-11-18

The scaffold of the C++ SDK, first shipped at 0.0.22, the jspassgen
suite's first shared version. No password generator yet: the
ports wait for jspassgen's conformance kit.

### Added

- `jspassgen::RandomSource`, the random port (`fill_bytes`,
  `random_int(max)`), matching the core's `RandomGeneratorPort`.
- `jspassgen::OsRandomSource`: `getrandom(2)` on Linux,
  `arc4random_buf(3)` on macOS and the BSDs, `BCryptGenRandom` on
  Windows; unbiased `random_int` by rejection sampling, and
  `std::invalid_argument` for a `max` below 1.
- `jspassgen::kVersion`, generated from `CMakeLists.txt`.
- GoogleTest suite: argument checks, ranges, chi-square uniformity of
  bytes and integers, and a bias test that a plain modulo fails.
- Example `random_draws`, the README Quick Start.
- CMake build (C++17, CMake 3.20) and an installed package:
  `find_package(jspassgen 0.0.22 CONFIG)` with target
  `jspassgen::jspassgen`.
- Gates: `make check` (versions, clang-format 18, file size, complexity
  ceilings, warnings as errors, ctest, the example, clang-tidy 18), GCC
  and Clang with ASan and UBSan, macOS and Windows builds, the package
  test, CodeQL, Scorecard, DCO, markdownlint, codespell, REUSE and
  lychee.
- Release workflow (`.github/workflows/release.yml`) for a pushed
  `v<version>` tag: `scripts/check-release-tag.sh` refuses a tag that
  is not annotated, not signed, not on the built commit, or whose
  message is not `jspassgen-sdk-cpp v<version>` or whose version is not
  the one in `CMakeLists.txt`; then `make check`, a `git archive` source
  archive that `scripts/verify-source-archive.sh` builds, tests and
  installs on its own, `SHA256SUMS`, and a draft GitHub release behind
  the `release` environment's required reviewer.
- Documentation: README, AGENTS.md, CONTRIBUTING.md, DEVELOPMENT.md,
  GOVERNANCE.md, SUPPORT.md, SECURITY.md, docs/ and decision records
  0001 and 0002.
