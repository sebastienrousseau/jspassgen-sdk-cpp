<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Development

The single entry point for working on jspassgen-sdk-cpp: the toolchain,
how to run every CI gate locally, how the tests are laid out, and how a
release is made. [CONTRIBUTING.md](CONTRIBUTING.md) has the rules
for a pull request.

## Toolchain

| Tool | Version | Used for |
| :--- | :--- | :--- |
| A C++17 compiler | GCC or Clang 18 in CI on Linux, Apple Clang on macOS, MSVC on Windows | Everything |
| CMake | 3.20 or newer (CI: the runner's) | Configure, build, install |
| clang-format | 18 | `make format-check` |
| clang-tidy | 23.1.6, the PyPI wheel (`mise install`, or `pipx install clang-tidy==23.1.6`) | `make tidy` |
| rust-code-analysis-cli | 0.0.25 (`cargo install --locked`) | `make complexity` |
| gcovr | 8.9 (`mise install`, or `pipx install gcovr==8.9`), with GCC and its `gcov` | `make coverage` |
| Python | 3.12 or newer | The scripts in `scripts/` |
| vhs, ttyd, ffmpeg | Any recent | `make demo` only |

GoogleTest 1.18.0 is fetched by CMake from its release archive pinned by
SHA-256; there is nothing to install for it. `mise.toml` pins the tools
mise can install (`mise install`), at the versions CI runs. clang-tidy
23.1.6 is the one clang-tidy for CI and local runs: clang-tidy 18 cannot
parse the libstdc++ headers of GCC 16.

## Every CI gate, locally

| CI job (workflow) | Local command | What it checks |
| :--- | :--- | :--- |
| Format, file size, complexity and clang-tidy (`ci.yml`, `lint`) | `make versions format-check filesize complexity tidy` | Version files agree, clang-format 18, 500 lines per file, the AGENTS.md complexity ceilings, clang-tidy 23.1.6 |
| Build and unit tests, GCC and Clang with ASan and UBSan (`ci.yml`, `build`) | `make test example`; with sanitizers `make test CMAKE_ARGS="-DCMAKE_CXX_FLAGS='-fsanitize=address,undefined' -DCMAKE_EXE_LINKER_FLAGS='-fsanitize=address,undefined'"` | Warnings as errors, ctest, the example runs |
| macOS and Windows (`ci.yml`, `platforms`) | `cmake -S . -B build -DJSPASSGEN_WERROR=ON && cmake --build build && ctest --test-dir build` | The `arc4random_buf` and `BCryptGenRandom` backends |
| Coverage of the library (`ci.yml`, `coverage`) | `make coverage` | Line and branch coverage of `src/` and `include/jspassgen/` from ctest, built by GCC and measured by gcovr 8.9, at or above the floors ([Coverage](#coverage)) |
| Fuzz `random_int` (`ci.yml`, `fuzz`) | `make fuzz CXX=clang++-18` (`FUZZ_SECONDS`, default 60) | The libFuzzer target `tests/fuzz/random_int_fuzz.cpp`, built with ASan and UBSan, holds the `random_int` contract for 60 seconds of generated input |
| Installed CMake package (`ci.yml`, `package`) | `make package-test` | `cmake --install`, then `find_package(jspassgen CONFIG)` from `tests/package/` |
| API compatibility with the last tag (`ci.yml`, `api`) | `make api-check` | The previous `v*` tag's `examples/` and its tests that include only public headers compile and link, without running, against this tree; passes when there is no earlier tag |
| Markdown, spelling, licences, README shape, links (`docs-lint.yml`) | `npx markdownlint-cli2 "**/*.md"`, `codespell`, `reuse lint`, `scripts/readme-check.sh`, `lychee --offline '**/*.md'` | Style, typos, SPDX on every file, the README template, intra-repo links |
| CodeQL (`codeql.yml`), Scorecard (`scorecard.yml`), DCO (`dco.yml`) | none | Static analysis, supply-chain score, `Signed-off-by` on every commit |
| Release, on a pushed `v*` tag (`release.yml`, `check`) | `scripts/check-release-tag.sh v<version> jspassgen-sdk-cpp HEAD`, `make check`, then `scripts/verify-source-archive.sh <archive> <work-dir>` on a `git archive` of the tag | The tag, the gate, and that the source archive builds, tests and installs on its own |

`make check` runs the cheap local gate: versions, format, file size,
complexity, the `-Werror` build, ctest, the example, the coverage
floors and clang-tidy. A tool that is not installed is reported and
skipped, and so is the coverage gate off Linux or without GCC; CI
always has them.

`make api-check` (`scripts/api-check.sh`) checks source compatibility,
since the SDK ships as source
([ADR 0002](docs/adr/0002-cmake-package-github-release-no-registry.md)).
It takes the last `v*` tag before the version in `CMakeLists.txt`
(`git describe`), keeps that release's `examples/` and the `tests/`
files whose quoted includes are all public headers (`jspassgen/...`)
or the test support (`support/...`), and compiles and links them
against this tree's headers and library (`tests/api/CMakeLists.txt`).
It does not run them: their version assertions change every release.
Any compile or link error fails it, a deliberate break included, which
the `0.0.x` lifecycle allows
([Stability guarantees](README.md#stability-guarantees)). It needs
the tags, so it refuses a shallow clone.

Not here yet, because there is nothing for them to run: a rendered
manual and benchmarks. Each arrives with the code that gives it
something to check.

## Test layout

| Path | Runs | Needs |
| :--- | :--- | :--- |
| `tests/os_random_source_test.cpp` | `OsRandomSource`: argument checks, ranges, chi-square uniformity of bytes and integers, the bias test against a plain modulo | Nothing |
| `tests/unbiased_test.cpp` | The rejection sampling, driven by scripted 64-bit words | Nothing |
| `tests/fuzz/` | The `random_int` fuzz target: its contract (`random_int_contract.cpp`), the libFuzzer entry point, and the seed inputs ctest replays through it | Nothing; `make fuzz` needs Clang with libFuzzer |
| `tests/version_test.cpp` | `kVersion` matches `CMakeLists.txt` | Nothing |
| `tests/support/` | Pearson's chi-square statistic | Nothing |
| `tests/package/` | A consumer of the installed package | `make package-test` |
| `tests/api/` | The previous release's examples and public-header tests, built against this tree | `make api-check` and the `v*` tags |

The statistical tests compare against the chi-square critical value at
p = 1e-9: a correct source fails one by chance about once in a billion
runs.

## Coverage

`make coverage` (`scripts/coverage.sh`, and CI's `coverage` job) builds
the library and the tests with GCC's `--coverage` in `build-coverage/`,
runs ctest, and has gcovr 8.9 measure the library only: `src/` and
`include/jspassgen/`, not the tests or the examples. Each source line
counts once, covered when any instance of it ran (`--merge-lines`).
Without that, gcovr counts each instance as a line of its own: the
three instantiations of `uniform_below`, and with GCC 16 (not GCC 13)
`RandomSource`'s deleting destructor
(`include/jspassgen/random_source.hpp` line 20, which no test calls),
so the totals would depend on the compiler. Nothing is excluded: no
exclusion marker, and no filter beyond the two directories.

| Measured, Linux (`getrandom`) | Covered | Floor |
| :--- | :--- | :--- |
| Lines | 37 of 40, 92.5% | 92% |
| Branches | 19 of 28, 67.9% | 67% |

GCC 13.3 (CI's `ubuntu-24.04`) and GCC 16.2 report these same counts.
Each floor is the measured value rounded down, enforced with gcovr's
`--fail-under-line` and `--fail-under-branch`. The floors only rise:
a change that covers more raises them in `scripts/coverage.sh`, and
none lowers them. The backends for macOS, the BSDs and Windows are
compiled out on Linux; the `platforms` job runs the tests on them
without measuring coverage.

What is not covered is a failure the tests cannot produce on demand:
`getrandom` refusing a request, or an allocation failing.

- `src/os_random_source.cpp` lines 63, 64 and 66, and the branches on
  line 62 (`got < 0` true) and line 63 (`errno == EINTR`, both sides):
  `os_fill` handling a failed `getrandom`. With flags 0 and a valid
  buffer, `getrandom` fails only with `EINTR`, when a signal handler
  interrupts it (once the pool is ready, only on a request of more
  than 256 bytes), or with `ENOSYS`, on a kernel without the call
  (before Linux 3.17). The first is a race a test cannot win on demand;
  the second needs another kernel.
- The two branches on line 66: GCC's normal and exception edges for
  constructing the `std::system_error` that line throws, which never
  runs.
- The branches on lines 95 and 103: GCC's exception edges for
  `fill_bytes` and `uniform_below` throwing inside `random_int`, which
  happens only when `getrandom` fails (the buffer there is never null).
- The branches on line 86 and on `src/unbiased.cpp` line 12: GCC's
  exception edges for the constructor of the `std::invalid_argument`
  each line throws, taken only when allocating its message fails, which
  no test provokes.

Reaching the `getrandom` paths needs a seam that can make the call
fail, which the generators' design should settle first. After
`make coverage`, this lists the branches not taken (`--txt-metric line`
lists the lines not run):

```sh
gcovr --root . --filter src/ --filter include/jspassgen/ --merge-lines \
  --txt-metric branch build-coverage
```

## Release model

Versions are `0.0.x`, one `0.0.1` step at a time, in lockstep with the
jspassgen suite ([AGENTS.md](AGENTS.md)). Work is prepared on
`feat/v<version>` and merged into `main` through one pull request, the
only one open against `main`.

`.github/workflows/release.yml` releases a pushed `v<version>` tag as a
GitHub release, with no package registry
([ADR 0002](docs/adr/0002-cmake-package-github-release-no-registry.md)).
The first release is `0.0.22`.

1. On `feat/v<version>`: move the version in `CMakeLists.txt` and the
   files `scripts/verify-release-versions` lists, and date the
   `CHANGELOG.md` heading.
2. After `make demo` re-renders `.github/demo.gif`, publish it to the
   cloudcdn.pro repository as
   `clients/jspassgen-sdk-cpp/v1/images/demo-<version>.gif` and point
   the README's demo at
   `https://cloudcdn.pro/jspassgen-sdk-cpp/v1/images/demo-<version>.gif`.
   Images are served only from cloudcdn.pro, which serves
   `/<project>/v1/` as immutable with a one-year cache, so a published
   file is never replaced: a new GIF gets a new name. Merge the release
   pull request into `main` once CI is green.
3. Tag `main` with a signed annotated tag, check it with
   `git verify-tag v<version>` (`KEYS.asc`) and
   `scripts/check-release-tag.sh v<version> jspassgen-sdk-cpp HEAD`,
   and push it:
   `git tag -s v<version> -m "jspassgen-sdk-cpp v<version>"`.
4. The `check` job refuses a tag that is not annotated, not signed, not
   on the checked-out commit, or whose message or version does not match
   `project(... VERSION)` in `CMakeLists.txt`. It runs `make check` with
   every tool installed, makes the source archive
   `jspassgen-sdk-cpp-<version>.tar.gz` with `git archive` from the tag,
   and runs `scripts/verify-source-archive.sh` on it: the extracted
   archive builds with warnings as errors, ctest passes, and the
   `tests/package/` consumer builds against its installed package. It
   writes `SHA256SUMS`. CI cannot verify the signature itself; step 3
   does.
5. The `github-release` job waits for a maintainer to approve the
   `release` environment, then drafts the GitHub release
   `jspassgen-sdk-cpp <version>` with the archive and `SHA256SUMS`. The
   maintainer writes the Highlights and publishes the draft.

The `release` environment (required reviewer, deployable from `main`
and `v*` tags) is a repository setting, not a file here; it must exist
before the first tag is pushed.
