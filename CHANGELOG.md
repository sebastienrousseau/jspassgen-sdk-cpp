<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions
advance in `0.0.1` steps in lockstep with the jspassgen suite.

## [0.0.26] - 2026-12-10

### Added

- The README's Security section links the project's [OpenSSF Best
  Practices entry](https://www.bestpractices.dev/projects/17857), which
  reached the passing level on 2026-12-09.
- `make api-check` and the CI `api` job: source compatibility with the
  previous release, since the SDK ships as source (ADR 0002).
  `scripts/api-check.sh` takes the last `v*` tag before the version in
  `CMakeLists.txt` and compiles and links, without running, that
  release's `examples/` and the tests that include only public headers
  against this tree's headers and library (`tests/api/`). Any compile
  or link error fails it; with no earlier tag it says so and passes.
  Against v0.0.25 it builds 2 programs and 3 test files. DEVELOPMENT.md
  no longer lists the check as missing for want of a release.
- A coverage gate: `make coverage` (`scripts/coverage.sh`), run by
  `make check` and by the CI `coverage` job. It builds the library and
  the tests with GCC's `--coverage`, runs ctest, and has gcovr 8.9
  measure the line and branch coverage of `src/` and
  `include/jspassgen/` only, each source line counted once, with
  nothing excluded. The floors are the measured values rounded down,
  92% of lines (37 of 40) and 67% of branches (19 of 28), the same
  counts with GCC 13 and GCC 16, and they only rise. What is not
  covered is the handling of a failed `getrandom` and the exception
  edges GCC counts on calls that throw only when `getrandom` or an
  allocation fails: DEVELOPMENT.md lists each line and branch and why
  a test cannot reach it without a seam. `mise.toml` pins gcovr 8.9,
  which the coverage job, the release gate and the devcontainer install
  with pipx. DEVELOPMENT.md no longer lists the gate as missing.

### Changed

- Dependabot waits 7 days after a release before it proposes an update
  (`cooldown` `default-days: 7` on every ecosystem in
  `.github/dependabot.yml`), the minimum release age applied to every
  dependency. Security updates are not delayed.
- Version 0.0.26, in lockstep with the jspassgen suite: `CMakeLists.txt`,
  `CITATION.cff`, the SECURITY and SUPPORT tables, the install snippets,
  the bug template, the package test and the README demo.
- One clang-tidy for CI and local runs: 23.1.6, the PyPI wheel.
  `mise.toml` pins it, and the CI lint job, the release gate and the
  devcontainer install it with pipx in place of the apt clang-tidy 18
  (18.1.3 in CI; `mise.toml` pinned 18.1.8), which cannot parse GCC 16's
  libstdc++ headers, so `make tidy` failed locally. clang-format stays
  at 18. The seven findings clang-tidy 23.1.6 reports in the tests are
  fixed in the code: no check is disabled and no `NOLINT` added.
- `mise.toml` pins what CI runs: codespell 2.4.3 (was 2.4.1), which
  `actions-codespell` v2.4.3 installs, and REUSE 6.3.0 (was 6.2.0), the
  `fsfe/reuse:6` image `reuse-action` v6.0.0 runs. It pins uv 0.13.12,
  through which mise installs the `pipx:` tools, so `mise install` works
  with no global tools, and Node 24.23.0 instead of `24`, which could
  resolve to an older 24.x such as 24.14.0: 24.23.0 bundles npm 11.21.3,
  which honours `min-release-age`, and 24.14.0's npm 11.9.0 ignores it.
- The README demo loads from cloudcdn.pro, the only host for images, as
  `https://cloudcdn.pro/jspassgen-sdk-cpp/v1/images/demo-0.0.26.gif`,
  instead of raw.githubusercontent.com. That path is immutable, so each
  re-rendered GIF gets a new versioned name: `scripts/readme-check.sh`
  requires that form, and the release runbook in DEVELOPMENT.md
  publishes `.github/demo.gif`, still the source `make demo` renders,
  under the new name.
- The release workflow installs rust-code-analysis-cli fresh on every
  tag (`cargo install --locked --version 0.0.25`) instead of restoring
  it with `actions/cache`, so a cache written by another workflow run
  cannot reach a release (zizmor `cache-poisoning`).

### Fixed

- The README, DEVELOPMENT.md and GOVERNANCE.md spoke of releases in the
  future tense, as written before 0.0.22; GitHub releases with a source
  archive have shipped since. The README's suite paragraph says every
  member has shipped 0.0.26.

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
