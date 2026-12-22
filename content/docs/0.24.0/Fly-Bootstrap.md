+++
aliases = ["/docs/fly-bootstrap/"]
title = "Building Fly"
description = "How Fly builds itself: the chain of pinned seeds (C++ up to 0.14.x, self-host from 0.15), the three bootstrap stages, what each shipped artifact is compiled by, the guards that run at every stage, and the known limits of the current bootstrap."
template = "docs-page.html"
weight = 7
+++

# Building Fly from source

Fly is **self-hosted**: the compiler, the runtime and the standard library are
written in Fly. Building it therefore needs a Fly compiler to start from. That
starting compiler is the **seed**, and the process that goes from the seed to
the released toolchain is the **staged bootstrap**.

This page describes the bootstrap as it is implemented in `ci/linux/*.sh` and
`ci/windows/*.ps1` of the `release/0.21.X` branch. The scripts are the source of
truth; the two sets mirror each other step for step. The POSIX scripts serve
Linux x86_64, macOS arm64 (from 0.14.9) and Linux aarch64 (from 0.24.0): what
differs between the systems is set once in `ci/linux/platform.sh`.

---

## The chain of seeds

Each release series is built by one pinned seed, and each series has its own
branch, so the whole chain can be rebuilt from sources in order:

| Series | Branch | Seed | Seed written in |
|---|---|---|---|
| 0.14.x | `release/0.14.X` | 0.13.19, the C++ reference (`release/0.13.X`) | C++ |
| 0.15.x | `release/0.15.X` | 0.14.9, the last 0.14.x release | Fly |
| 0.16.x | `release/0.16.X` | 0.15.2 | Fly |
| 0.17.x | `release/0.17.X` | 0.16.0 | Fly |
| 0.18.x | `release/0.18.X` | 0.17.0 | Fly |
| 0.19.x | `release/0.19.X` | 0.18.0 | Fly |
| 0.20.x | `release/0.20.X` | 0.19.0 | Fly |
| 0.21.x | `release/0.21.X` | 0.20.0 | Fly |
| 0.22.x | `release/0.22.X` | 0.21.0 | Fly |
| 0.23.x | `release/0.23.X` | **0.22.0** | Fly |

From 0.15 the seed is the previous **self-host** release: the C++ compiler is
frozen at 0.13.19 and only starts the chain from scratch (0.13.19 builds 0.14.x,
whose 0.14.9 builds 0.15.x). The rest of this section describes the C++ seed of
the 0.14.x series.

The C++ seed is deliberately small. It has no standard library, no package manager
and no test runner: it exists to turn the 0.14.x sources into a first working
`fly`. The rule that follows from this is the **bootstrap subset**:

> The sources under `compiler/`, `runtime/` and `std/lib` may only use syntax
> the pinned seed can parse, because the seed compiles all of them at stage 1.
> From 0.15 the limit is what the previous self-host release compiles.

Language features that go beyond the seed are available to user programs, not to
the tree itself: the compiler, the runtime, the std and, since 0.18.0,
the tools, which the seed builds at stage 1 too.

### The seed pin

The seed version is pinned in `ci/linux/stage0.sh` and `ci/windows/stage0.ps1`
(`FLY_VERSION`: **0.13.19** on `release/0.14.X`, **0.14.9** on `release/0.15.X`,
**0.15.2** on `release/0.16.X`, **0.16.0** on `release/0.17.X`, **0.17.0** on
`release/0.18.X`, **0.18.0** on `release/0.19.X`, **0.19.0** on `release/0.20.X`, **0.20.0** on `release/0.21.X`, **0.21.0** on `release/0.22.X`, **0.22.0** on `release/0.23.X`),
with the SHA-256 of each platform's archive. A C++ seed was re-cut only when the
tree needed something from it. The history of the C++ pins documents why each
one was needed:

| Seed | What it brought to the tree |
|---|---|
| 0.13.13 | array subscript `a[i]`, `T[N]` declarations, reference-counted array buffers |
| 0.13.14 | first seed with **no std**: `bin/fly` + two headers + the C runtime archive |
| 0.13.15 | no CLI test runner; a lone `suite` is the test entry |
| 0.13.16 | a generated `.fly.h` is a declaration file, with no `{}` stubs |
| 0.13.17 | `.fly.h` is the only textual file in a lib directory (declarations + generic templates) |
| 0.13.18 | `return expr` replaces the implicit `out` variable; every path must return; NRVO |
| 0.13.19 | macOS arm64 (the language of 0.13.18) — the last C++ seed |
| 0.14.9 | first self-host seed (`release/0.15.X`): stage 1 runs the same commands as stage 2 |
| 0.15.2 | `release/0.16.X`: stage 1 is `fly build` on the repository's `Manifest.fly` |
| 0.16.0 | `release/0.17.X`: stage 1 is the stage 2 command run by the seed, target by target; `fly` links the compiler library; the ABI probes against the seed run again; one `fly build` builds the tools too (`Workspace.fly`) |
| 0.17.0 | `release/0.18.X`: the seed knows `Workspace.fly`, so stage 1 is one `fly build` of the workspace, tools included; the seed's `fly` loads its compiler library and shared runtime; its Windows archive has no `bin/` (fly-lang/fly#375) |
| 0.18.0 | `release/0.19.X`: the tree uses functions as values, complete generics, `for … in` over containers, ranges and interpolation; the seed runs on the tree's LLVM, 22.1.8 (fly-lang/fly#413) |
| 0.19.0 | `release/0.20.X`: the tree is built by a seed with threads, `wipe` functions and one header per namespace; a library the seed builds has the failure layout of 0.19.0, which the tree refuses (fly-lang/fly#441, fly-lang/fly#444) |
| 0.20.0 | `release/0.21.X`: the standard library fails with enum constants and reads `error.code`, which only a seed with the error model compiles |
| 0.21.0 | `release/0.22.X`: the tree is built by the previous release; a library the seed builds has the calling convention of 0.21.0, which the tree refuses (fly-lang/fly#502) |
| 0.22.0 | `release/0.23.X`: the tree is built by the previous release; a library the seed builds links with a program the tree builds |

`stage0` checks the installed seed with `--version` and replaces it when it does
not match the pin; the swap is atomic, so a failed download never leaves a
machine without a seed.

---

## The stages

```text
stage 0   download          seed fly (0.22.0 on release/0.23.X)  +  LLVM 22.1.8
              │
stage 1   seed fly build    runtime → std → compiler → fly → tools  ──▶  .fly/bootstrap/stage1/{bin,lib}
              │             then stage1 fly rebuilds the std
              │             then: test_runtime, test_std, test_compiler   (run by stage1 fly)
              │
stage 2   stage1 fly build  runtime, std, compiler+driver, tools  ──▶  .fly/bootstrap/stage2/{bin,lib}
          (profile dist)    + the LLVM pieces: the release, laid out
                            then: every suite + ABI, semantic, leak, debugger guards
              │
stage 3   stage2 fly build  the compiler object again, compared byte for byte with stage 2's
```

### Stage 0 — provisioning

Downloads two things into `.fly/bootstrap/`, and needs no system package manager:

- **LLVM** 22.1.8 (upstream LLVM, built and released by `fly-lang/llvm`) → `.fly/bootstrap/llvm`: the LLVM
  shared library, `ld.lld`, `llvm-config`, the compiler-rt builtins that every
  Fly executable links, and the `lldb` debugger set. On Windows it also
  provides the llvm-mingw UCRT sysroot, so no Visual Studio is required.
  The tree moved from LLVM 20.1.8 to 22.1.8 in 0.18.0
  (fly-lang/fly#372). A seed runs on the LLVM its own archive carries: 20 for
  0.17.0, 22.1.8 for 0.18.0; stage 0 writes the LLVM version into
  `.fly/bootstrap/llvm/fly-llvm-version` and replaces a tree of another version.
- **The pinned seed** → `.fly/bootstrap/stage0`.

On macOS, from 0.21.0, it also compiles one file: `runtime/lib/cryptokit/bridge.swift`,
the only part of the runtime that is not written in Fly (fly-lang/fly#474). It needs
`swiftc`, part of Xcode and of the Command Line Tools. Building Fly there needs it;
using Fly does not.

### Stage 1 — the seed builds the self-host

`STAGE=1`. The seed builds the tree the way any Fly project is built:
`fly build` on the repository's workspace, the same command stage 2 runs, with
the profile `stage1` (`stage1-debug` when the build embeds DWARF; `-O0`, and
the seed's warnings are not errors):

```sh
.fly/bootstrap/stage1/bin/fly0 build --profile stage1 --out-dir .fly/bootstrap/stage1
```

It builds the targets of the root `Manifest.fly`, then the packages that
`Workspace.fly` lists, in order. Up to `release/0.17.X` the seed (0.16.0) knew no
workspace, so stage 1 ran it once per target, at the root and in `compiler/` and
`driver/`, and the tools waited for stage 2.

`fly0` is a hard link to the seed. A compiler reads headers from the `lib/`
next to its own directory, so the seed run as `fly0` reads
`.fly/bootstrap/stage1/lib`, the output directory, where each target finds the
headers of the ones before it, and never its own standard library, whose
headers would clash with the tree's. From the 0.17.0 seed `fly` loads the
compiler library and the shared runtime: as `fly0` it would find those of the
output, which this very build writes, so it is given the seed's own — its DLLs
hard-linked next to `fly0.exe` on Windows, the seed's `lib/` on the loader path
(`LD_LIBRARY_PATH`, `DYLD_LIBRARY_PATH`) on Linux and macOS. On Linux the seed
also links with the compiler-rt builtins of its own LLVM, which it looks for in
`lib/clang/<major>` next to it: stage 1 copies the seed's `lib/clang` into
`.fly/bootstrap/stage1/lib` before the build. The Windows
archive of 0.17.0 and later has no `bin/`: stage 0 moves its `fly.exe` and DLLs into
`.fly\bootstrap\stage0\bin`. Each target lands where its `dir` says
(`bin/`, `lib/`, `lib/compiler`), as at stage 2. From 0.17.0, on Windows,
the programs and their DLLs land in the stage's top directory
instead of `bin/`, the layout of a Windows release (fly-lang/fly#365): only
`fly0` stays in `bin/`. Building Fly writes nothing outside `.fly/` (from
0.16.0; up to 0.15.x the bootstrap wrote `build/`).

1. **runtime** — target `runtime-<os>`: `runtime/lib/Runtime<Platform>.fly`
   into `fly_runtime_lib`, then `tls-stub` and the real TLS backend
   (`tls-schannel` or `tls-openssl-<os>`) as separate archives.
2. **std** — target `std`: the whole `std/lib` directory as one library and
   one `.fly.h` header per public module.
3. **compiler** — package `compiler/`, target `compiler`: the compiler
   (`compiler/lib`) as the dynamic library `fly_compiler`, linked with LLVM,
   into `lib/compiler` with its headers; then the copy target that puts it where
   `fly` finds it at run time (next to `fly.exe` on Windows, `lib/` with the
   shared runtime on Linux and macOS).
4. **fly** — package `driver/`, target `fly-<os>` (`fly` on `release/0.16.X`;
   one target per system, each naming its program `fly`): the driver
   (`driver/lib`, whose `Driver.fly` holds the only `main()`) linked with the
   compiler library into `.fly/bootstrap/stage1/bin/fly`
   (`.fly\bootstrap\stage1\fly.exe` on Windows). It does not name LLVM: the
   library carries it.
5. **LLVM pieces** — the copy targets of `Manifest.fly`, built with the root's
   other targets, before the packages: the compiler-rt builtins on Linux, the
   LLVM shared library, the linker and `lldb` (`llvm-windows` on Windows,
   with the mingw sysroot every link needs).
6. **tools** — packages `tools/lsp` and `tools/registry`, as at stage 2.
7. **std again** — the `fly` just linked runs `fly build --target std` itself
   and replaces the std in `.fly/bootstrap/stage1/lib`. The seed's build only
   served to link that compiler.

Up to 0.15 the stage drove the seed with one hand-written compiler command per
artifact. On `release/0.16.X` the seed (0.15.2) had neither `--out-dir` nor
`dir`, `rpaths` and copy targets, and could not link `fly` against the compiler
library, so stage 1 ran it in a working copy of the sources, compiled the
driver and the compiler into one object, and laid the results out itself. From
the 0.16.0 seed none of that is left (fly-lang/fly#308), and from the 0.17.0 seed
not the visit of each target either (fly-lang/fly#375).

The compiler reads its version from the `fly.meta.package` module that
`fly build` generates from `Manifest.fly`; the seed writes the one of the
compiler to `.fly/bootstrap/stage1/.state/gen/fly`, where stage 2 keeps its
own, and the compiler suites compile the compiler sources with the copy that
belongs to the stage under test. The driver package writes no version: it takes
the root manifest's, which stage 1 checks (up to `release/0.17.X` the 0.16.0 seed
did not, and stage 1 wrote it in).

Only then do the suites run, and they are compiled and executed by the `fly`
that stage 1 just linked — never by the seed. `FLY_STAGE1_TESTS=0` skips them
for a fast local build.

### Stage 2 — the self-host builds what ships

`STAGE=2`. From 0.16 the stage is one command, run by the stage 1 `fly`:

```sh
.fly/bootstrap/stage1/bin/fly build --profile dist --out-dir .fly/bootstrap/stage2 --keep-objects
```

at the root of the repository. The root builds every target of its
`Manifest.fly` — runtime, TLS archives, standard library — then the packages
its `Workspace.fly` lists, each from its own directory with its own
`Manifest.fly`, into the same output directory: `compiler` (the compiler as
the dynamic library `fly_compiler`, linked with LLVM), `driver` (`fly`, the
driver linked with that library), `tools/lsp` (`fly-lsp`, linking it too) and
`tools/registry`. The compiler's sources are compiled once, for `fly` and
`fly-lsp` alike (from 0.16.0), and only the compiler library names LLVM
(from 0.17.0, fly-lang/fly#354; up to 0.16.0 it was a static archive, and
`fly` and `fly-lsp` named LLVM themselves). The packages take their version
from the root manifest. On `release/0.16.X` the command ran
three times, once in each tool's directory; from 0.17.0 one command
builds it all (a [workspace](@/docs/0.24.0/Fly-CLI.md#workspaces-workspace-fly),
fly-lang/fly#297). From 0.19.0 the targets that do not depend on each other are
built at the same time (fly-lang/fly#72).
The root build also copies the LLVM pieces stage
0 downloaded (the LLVM shared library, `ld.lld`, `lldb`, the compiler-rt
builtins, on Windows the mingw sysroot), laid out as a release: `bin/` and
`lib/` on Linux and macOS; on Windows, from 0.17.0, the programs
and their DLLs in the top directory next to `lib/` and `mingw/`
(fly-lang/fly#365). That is exactly what a release packages, `lib/compiler`
(the compiler library's build directory, with its headers) left out. Both `dist` profiles optimize at `-O2` (from 0.16.0). The profile is
`dist-debug` when the build embeds DWARF (CI on every push), `dist` for a
release; its prefix map writes the repository, the `lib/` of the compiling
`fly` and the output directory as `.`, `lib` and `out`, so nothing that ships
holds a path of the build machine. The objects of the executables and of the
compiler library are kept (`--keep-objects`) and set aside in
`.fly/bootstrap/stage2/obj` for stage 3. The
guards follow (below).

### Stage 3 — the fixpoint

`.fly/bootstrap/stage2/bin/fly` (`.fly\bootstrap\stage2\fly.exe` on Windows) builds the compiler library and the `fly` program once
more, with the same profile, into `.fly/bootstrap/stage3` (whose `lib/` starts as a copy
of stage 2's), from the `compiler/` and `driver/` packages. The objects of the library
(`fly_compiler.o`) and of the driver (`fly.o`) must be byte-identical to the
ones stage 2 produced; the objects, not the linked files, because a linked file records
what the linker saw (on macOS the path of its object). If they differ, the compiler's
output depends on which compiler built it: a defect no suite can see, because a
suite runs a single compiler. CI runs it on every build.

---

## What compiles what

The provenance of every shipped artifact, as of the next release (0.14.8):

| Artifact | Compiled by | Notes |
|---|---|---|
| `fly` (compiler + driver) | stage 1 `fly` | a self-host compiled by a self-host that the seed compiled |
| `fly-lsp`, `fly-registry` | stage 2 `fly` | the compiler that ships |
| standard library | stage 1 `fly` | built at stage 2 like the compiler; was the seed's build up to 0.14.7 |
| runtime | stage 1 `fly` | all Fly on every platform; on Linux it also carried C objects from the seed up to 0.14.7 |
| `lldb`, `ld.lld`, LLVM | fork LLVM release | provisioned, not compiled |

The seed still builds a standard library at stage 1, but only to link the
stage 1 compiler, which it also compiles. As soon as that compiler exists it
rebuilds the standard library in `.fly/bootstrap/stage1/lib`, and everything after it
— the stage 1 suites and all of stage 2 — uses a library laid out the way the
self-hosted compiler lays out classes.

Up to 0.14.7 the shipped standard library was the seed's build. The two
compilers disagreed on class layout, and the self-hosted compiler resolved an
interface call through a vtable slot computed for its whole module — so a
program and a library compiled separately would pick different slots. Every
class now carries one table of methods per interface it implements, found by
the interface's identity, which both sides of any boundary agree on.

Nothing that ships is compiled by the seed any more. The last piece was the
Linux runtime: up to 0.14.7 its archive kept the C primitives of the seed's
runtime (sources only in the 0.13.x repository) next to the Fly runtime, made
weak so the C definitions won. The Fly runtime defines every one of those
primitives, and the self-hosted compiler lowers the runtime's atomic operations
to LLVM atomic instructions instead of calls into a libatomic, so the stage 2
archive is the Fly runtime alone. Stage 1 still links the seed's C objects:
the seed compiles that runtime and cannot lower the atomics itself.

---

## Guards

Some defects are invisible to ordinary suites, which compile valid programs
with a single compiler and run their cases inside one process. Two kinds of
check cover them.

**The probe suites** (from 0.16.0). A probe is a whole program under
`compiler/probes/<family>/<name>/`, a directory no build reads. The suites of
`compiler/test/probes` compile each probe with the `fly` under test, as a
process of its own, run the program it makes, and check what only shows from
outside. They run with the compiler's suites, at stage 1 and at stage 2:

| Suite | Probes | What it catches |
|---|---|---|
| `SemaProbeSuite` | `sema/reject`, `sema/accept`, `sema/warn` | a compile-time check that went missing: a program that must be rejected with a specific diagnostic, an edge case that must keep compiling, the warnings a program must get. The seed judges the reject probes too; a probe it is known to accept carries a `seed-accepts.txt`. |
| `TrapProbeSuite` | `traps` | a run-time trap that went missing: the program must stop with its exit code, message and position. |
| `HeapProbeSuite` | `heap` | the object report at the end of `main`, compared exactly. |
| `LibProbeSuite` | `lib` | a function a library defines that a program cannot reach through its header: each probe has a library and a program compiled apart; several libraries (`lib_<x>/`) each get a directory and a `-L`; `dyn/` is built with `--lib-dyn` next to the program; `reject_<x>/` must not compile against the libraries; `suite/` runs against them. |

Up to 0.15.x these were the scripts `test_sema`, `test_traps`, `test_heap` and
part of `test_abi`, written twice, in PowerShell and in bash, over `ci/*_probes`.
The probes also hold the programs of the differential campaign that compared
the C++ compiler with the first self-host, once kept outside the repository: each
one is now an accept, reject or trap probe, and none of them still diverges
(fly-lang/fly#201).

**The fuzz suites** (from 0.23.0, fly-lang/fly#491). The modules of the
standard library that read data from outside the program (`fly.json`,
`fly.codec`, `fly.targz`, `fly.net.http`, `fly.csv`, `fly.regex`, the numbers
of `fly.str`, the dates and zones of `fly.os.time`) have a suite in
`std/test/fuzz/` that damages good inputs: cut short, bytes changed, pieces
repeated or moved, numbers out of range. The accepted answers are a right value
or a failure with a code of the module. The dice start from a fixed seed, so a
run can be repeated, and a failure prints the seed, the round and the input. They
run with the std suites, and on Linux once more under Valgrind memcheck
(`fuzz_valgrind`), which sees a read past the bytes that does not crash. How many
rounds run at each push is `FuzzBudget.PERCENT` in `std/test/fuzz/fuzz.fly`.

**The guards.** What a suite cannot drive stays a script, at the end of
stage 2, and stage 3 follows it:

| Guard | Script | What it catches |
|---|---|---|
| Fixpoint | `stage3` | the compiler generating different code depending on which compiler built it. |
| Seed library boundary | `test_abi` | a calling-convention mismatch between two releases: each probe under `ci/abi_probes` has a library compiled by the seed and a program compiled by the self-host. Suspended in the 0.16 series, whose seed (0.15.2) spelled the symbols differently; back with the 0.16.0 seed. |
| Leaks | `test_leaks` | an ownership defect in codegen. Each probe loops millions of times over one pattern and fails above a 20 MB peak, measured from outside the program. |
| Tools | `test_lsp`, `test_registry`, `test_tools` | the shipped companion binaries. `test_tools` is `fly test --out-dir .fly/bootstrap/stage2` in each tool's directory: the suites are compiled with the tool's own target settings (since 0.17.0, fly-lang/fly#297). |
| Debugger | `test_dbg` | the bundled `lldb` starts and drives a program. |
| Hardening | `test_hardening` | a program or a shipped tool that lost a protection of its system: the script reads their headers (ASLR, NX, CET compatibility and, since 0.17.0, Control Flow Guard on Windows (fly-lang/fly#357); PIE, full RELRO, a non-executable stack, the stack probes and, since 0.17.0, the CET property `IBT, SHSTK` on x86-64 Linux (fly-lang/fly#358), with a run under the enforced shadow stack where the machine supports it; PIE and a non-executable stack on macOS). From 0.16.0 (fly-lang/fly#320). |

Test order is always bottom-up — runtime, std, compiler — so a failure is
reported at the lowest broken layer.

---

## Building locally

**Linux**

```sh
. ./ci/linux/stage0.sh      # sourced: exports PATH / LIBRARY_PATH
./ci/linux/stage1.sh
./ci/linux/stage2.sh
```

Requires `libc6-dev` and `gcc` for the host C runtime start-up objects, plus
`ar` and `objcopy`.

**Windows** — PowerShell 7 (`pwsh`), not Windows PowerShell 5.1:

```powershell
. .\ci\windows\stage0.ps1
.\ci\windows\stage1.ps1
.\ci\windows\stage2.ps1
```

Useful switches, as environment variables:

| Variable | Effect |
|---|---|
| `FLY_VERSION` | override the seed pin |
| `FLY_BUNDLE_LLVM=1` | self-contained stage: LLVM, `ld.lld` and `lldb` copied next to `fly` (what CI and releases use) |
| `FLY_STAGE1_TESTS=0` | skip the stage 1 suites |
| `FLY_DEBUG_SYMBOLS=1` | DWARF in every stage: the seed emits it at stage 1, the self-host from stage 2 |
| `STAGE=1\|2` | select the stage for an individual `test_*` script |
| `FLY=<path>` | test another compiler binary with a `test_*` script |
| `FLY_FUZZ_PERCENT=<n>` | run `n`% of the rounds of the fuzz suites (100 by default; `fuzz_valgrind` runs 20) |
| `FLY_FUZZ_SEED=<n>` | another seed for the fuzz suites: other inputs, the same checks |
| `FLY_FUZZ_TRACE=1` | print each input of the fuzz suites before it is tried, for a run that crashes |

`ci/linux/test_coverage.sh` (`ci\windows\test_coverage.ps1`) says how much of the
standard library and of the compiler the suites run, line by line (from 0.24.0,
fly-lang/fly#223): it builds the toolchain again with `fly build --coverage`, in
`.fly/bootstrap/coverage`, and runs the suites of `std`, `compiler` and `driver`
on it. The CI runs it on Linux at every push, in a job of its own (`coverage-linux`)
that needs stage 1 alone: the numbers are in the summary of the run, the files for
`lcov` among its artifacts. A low number does not fail the job, a suite that fails does.

Each `test_*` script can be run on its own with `STAGE` set. There is no
per-artifact build script: a single target is `fly build --target <name>`.

### Layout

```text
.fly/bootstrap/
  llvm/            fork LLVM (stage 0)
  stage0/          the seed: bin/fly + lib/
  stage1/          bin/fly0 (the seed, hard-linked), bin/fly, lib/, lib/compiler/, .state/ (build state)
  stage2/          bin/, lib/   ← the release (Windows: fly.exe and the DLLs, lib/, mingw/);
                   obj/ (the objects stage 3 compares), .state/ (build state)
  stage3/          the compiler library and fly again, built by stage 2
  test/            suite binaries and probe output
  coverage/        the toolchain built with --coverage, and the reports (test_coverage)
```

The bootstrap lives in `.fly/bootstrap/`, beside what any `fly build` of the
repository writes in `.fly/<profile>` (the repository is a Fly project too), so
nothing else is written in the checkout and `.gitignore` names `.fly/` alone for
it (from 0.16.0; up to 0.15.x this was `build/`).

A `fly` binary finds its libraries at `<exe>/../lib`; from
0.17.0, at `<exe>/lib` first, then `<exe>/../lib` (fly-lang/fly#365).
That is why stage 1 hard links the seed as `.fly/bootstrap/stage1/bin/fly0`:
the seed then picks up `.fly/bootstrap/stage1/lib` rather than its own.

---

## Linux aarch64: the bridge (0.24.0)

The seed of a line is the release before it, and the first release with a Linux
aarch64 archive is 0.24.0: on the 0.24 line an aarch64 machine has no seed to
start from. Its stage 1 is a **bridge**, made on Linux x86_64
(`build-linux-aarch64.yml`, fly-lang/fly#227):

1. on x86_64, stage 0 and stage 1 as always, from the 0.23.0 seed;
2. `ci/linux/bridge_aarch64.sh`: the stage-1 `fly` builds the whole toolchain
   again, for aarch64 — `fly build --platform linux-aarch64` with the LLVM of
   aarch64 from `fly-lang/llvm` (pinned in `stage0.sh`) and the C library of the
   cross package `libc6-dev-arm64-cross` — and builds a program for aarch64 the
   way a user does, run once under qemu;
3. on an aarch64 machine (`ubuntu-24.04-arm`), stage 0 fetches LLVM alone
   (`FLY_STAGE0_NO_SEED=1`), `ci/linux/stage1_bridge.sh` puts the bridge where
   stage 1 goes, and stage 2, the suites and stage 3 run unchanged: stage 2 is
   built natively, and stage 3 checks the fixpoint byte for byte.

The bridge is the same tree compiled by the same stage-1 compiler, so it is as
rebuildable as any stage 1: from the 0.23.0 seed and the sources. From the 0.25
line, whose seed is 0.24.0, Linux aarch64 starts from the seed like the others.

---

## Releases

Every push to a `release/*` branch runs one workflow, `build.yml`, where each
platform is a switch (from 0.24.0). A push builds Linux x86_64 and Windows x64;
"Run workflow" can turn on macOS arm64, Linux aarch64 and the cross builds between
the platforms it builds (`cross.yml`, which tries only those pairs). The version
commit of a release — the push whose `Manifest.fly` version has no tag yet — builds
the four platforms without debug symbols and runs the cross builds, whatever the
switches.

`release.yml` runs on a push to `main`. It publishes the files that version commit
built and tested, when the merge changed nothing; otherwise it calls the four build
workflows without debug symbols and then the cross builds, which must pass before
anything is published. It takes the version from the root
`Manifest.fly` — the single source of truth since 0.15.2 (before, it was
`compiler/lib/basic/Version.fly`; the compiler now reads it through the
generated `fly.meta.package` module) — and publishes
`fly-<version>-linux-x86_64.tar.gz`, `fly-<version>-win-x64.zip`, from 0.14.9
`fly-<version>-macos-arm64.tar.gz` and from 0.24.0
`fly-<version>-linux-aarch64.tar.gz`.

---

## Known limits

These are properties of the bootstrap today, tracked in the
[roadmap](@/docs/0.24.0/Fly-Roadmap.md):

- **Platforms.** CI builds Linux x86_64, Windows x64, macOS arm64 (Apple
  Silicon, from 0.14.9) and Linux aarch64 (from 0.24.0), each through stage 3:
  the first two on every push, all four for a release (see Releases).
  Linux aarch64 starts from a bridge on the 0.24 line (below).
- **Debug information without class fields.** From 0.14.8 the self-host emits
  DWARF with `--debug-symbols`: functions, files, source lines, parameters and
  locals, enough for breakpoints, backtraces, stepping and `frame variable`. The
  fields of a class are not described yet.
