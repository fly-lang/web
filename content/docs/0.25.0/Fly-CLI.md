+++
aliases = ["/docs/fly-cli/"]
title = "Command Line"
description = "The fly command: directory-based builds, the three option axes (format, stage, shape), test runs with --suite, projects with Manifest.fly, and the fly-lsp, fly-registry and lldb companion tools."
template = "docs-page.html"
weight = 5
+++

# The `fly` Command Line

`fly` compiles **a directory, not a list of files**. You never pass source
files on the command line: the compiler discovers the entry point from the
source root and pulls everything else in through the import graph.

```sh
fly                      # build the program rooted in the current directory
fly --src-dir src        # build the program rooted in ./src
fly --suite              # build ONE test binary with every suite, and run it
fly --lib                # the whole directory becomes a library
```

An **unknown option is an error** — `fly` never ignores a flag silently.
From 0.16.0 the same holds for everything else on the command line: a missing
or invalid value (`-O4`, `-j abc`, `--suite=`), a directory that does not exist
(`-L`, `--src-dir`), two output formats, an argument too many, an option
written before a subcommand (`fly -v build`) and an option a subcommand does
not take (`fly build --relase`) all stop `fly` with exit 1. Up to 0.15.x they
were ignored, clamped or taken as something else.

---

## Source discovery

The source root is the current directory, or `--src-dir <dir>`. What becomes
the entry depends on the build mode:

| Mode | Entry |
|---|---|
| default | the single file declaring a top-level `main()` (two mains = error) |
| `--suite` (test mode) | every file declaring a `suite` (see [Testing](@/docs/0.25.0/Fly-Testing.md)) |
| `--lib` / `--lib-dyn` | every source — the directory *is* the library |

The entry's import closure pulls the remaining sources automatically, and so
do the other files of each namespace it reaches — the files with no
`namespace` are one namespace, the default one, so a `main.fly` without a
namespace brings in every other file without one (from 0.16.0); std
namespaces resolve against the `.fly.h` headers next to the compiler (and any
`-L` package dir) and link from their archives.

A namespace a `-L` library provides may also have files in the program (from
0.19.0): they are read next to the library's header, one namespace over both,
so a program can add functions to its own library's namespace. A name both
define is a second definition, reported at the source with a note at the
header. Up to 0.18.x the program's files of that namespace were left out
without a word (`no function or method named 'two' matches this call`). The
namespaces of the toolchain (`fly`, `fly.*`) come from its headers alone.

The walk **never descends** into a directory whose name starts with a dot
(`.fly`, `.git`, …) — so what Fly writes cannot break discovery. Up to 0.15.x it
also skipped every directory named `build`, which the bootstrap of Fly used.

Nothing else is left out without a word (from 0.16.0): a directory the walk
cannot list, or an entry it cannot reach, stops the build with
`error: cannot read directory '<path>'` (`error: cannot read '<path>'`), and
`fly fmt` reports it and exits with 2. On Windows a source file may lie under
a path longer than 260 characters — the limit of the system calls the runtime
used up to 0.15.x, which went on without the file; no setting of the machine
is needed. Two limits of Windows itself remain: the current directory and the
executable a process is started from must stay within 260 characters.

`--src-dir` is **repeatable**. The **first** one is the discovery root; all of
them resolve imports. That is how a program links against a source tree it does
not live in:

```sh
fly --src-dir tools/admin --src-dir app
```

### `--entry`: a second executable from the same tree

`--entry <file>` names the file declaring `main()` outright, so discovery never
runs.

Without it, the command above fails when `app` also declares a `main()`: two
entry points in the discovery set is an error. With it, only the named file is
the entry; the rest of every source root is still reachable through its import
closure.

```sh
fly --entry tools/admin/Admin.fly --src-dir tools/admin --src-dir app -o admin
```

The named file holds the program's **only** `main()` (from 0.16.0): a file
that declares a top-level `main()` of its own is never part of the build, even
when it is in the entry's namespace. So the second program needs no
`namespace` of its own: with `Admin.fly` and `app/main.fly` both without one,
the build above takes `Admin.fly` and leaves `main.fly` out, where the
default namespace would otherwise hold two `main()`. A function the entry
needs must not live in a file with another `main()`.

`--entry` is incompatible with `--lib`/`--lib-dyn`: a library has no entry.

With `--test` or `--suite`, `--entry` names **one suite file**, built on its
own (from 0.16.0; up to 0.15.x the combination was refused). The executable
holds that suite alone, whatever other suites lie under the source roots:

```sh
fly --suite --entry test/MathSuite.fly --src-dir . -o math_suite
```

A suite built this way reads what it **imports**, looked for under every
source root, and nothing else: no other file declaring a suite is ever read,
and a suite file with no `namespace` does not bring in the other files with no
namespace. This is the build `fly test` runs for each suite of a project.

---

## The three option axes

Output is controlled by three **independent** axes. Combining them
incompatibly is a diagnosed error — no axis silently rewrites another.

**FORMAT — what artifact a compiled unit produces:**

| Option | Artifact |
|---|---|
| *(default)* | native object, then linked |
| `--emit-ll` | LLVM IR (`.ll`) |
| `--emit-bc` | LLVM bitcode (`.bc`) |
| `--emit-as`, `-S` | target assembly (`.s`) |

One format per build: two different ones (`--emit-ll --emit-bc`) are an error
(from 0.16.0; up to 0.15.x the last one won).

**STAGE — how far the pipeline runs:**

| Option | Effect |
|---|---|
| *(default)* | compile and link |
| `-c` | compile only, do not link |
| `--no-output` | parse and analyse only (type-check), produce nothing |

**SHAPE — what the link produces:**

| Option | Product |
|---|---|
| *(default)* | executable |
| `--lib`, `--lib-static` | one merged object + the declaration artifacts (see below); the archive is built on top. From 0.19.0 `-o mypkg` writes `mypkg.a` (`mypkg.lib` on Windows): the extension is added unless `-o` already carries it, so the archive never takes the name of a namespace's header directory (`mypkg/schema.fly.h`). Up to 0.18.x it was written under the bare name |
| `--lib-dyn`, `--lib-dynamic` | dynamic library + the declaration artifacts, implies PIC. `-o dyn` writes `dyn.so` (Linux), `dyn.dylib` (macOS) or `dyn.dll` (Windows): the system's extension is added unless `-o` already carries it. See [Dynamic libraries](#dynamic-libraries) |
| `--header` | only the declaration artifacts, no object |

### What a library ships

From 0.19.0 each **namespace** of a library produces exactly one header, named
after the namespace's last segment, in the directories of the ones before it
(fly-lang/fly#411):

| Namespace | Header |
|---|---|
| `mypkg` | `<out>/mypkg.fly.h` |
| `app.mypkg` | `<out>/app/mypkg.fly.h` |
| `my.little.app` | `<out>/my/little/app.fly.h` |
| `fly.str` (the std) | `lib/fly/str.fly.h` |

A library directory holds those and the archive — no other textual file. Built
with `--lto` (from 0.24.0; from 0.25.0 at `-O2` or above without asking), the
archive also holds the library in the form a program is optimized with
([A program optimized with its libraries](#a-program-optimized-with-its-libraries)).

- **The files of a namespace share its header**, one part each. Each part keeps
  its own head (`// fly-abi`, the `// fly-file <tag>` line of the file's private
  symbols, the `// fly-start <symbol>` line of a library with static fields to set
  before `main`, the namespace, the file's imports), and the reader takes the parts
  apart again.
- **Libraries of one output directory that declare one namespace share its
  header too**: each part is marked `// fly-lib <library>`, and building a
  library again replaces its own parts and keeps the others'. Fly's runtime and
  TLS libraries, all `fly.runtime`, share `lib/fly/runtime.fly.h`.
- **Two namespaces that differ only in case** (`app.Util`, `app.util`) would
  write one file on Windows and macOS: an error names both files.
- **A file with no `namespace` is not exported**: the default namespace is the
  program's. It gets no header, and a warning names its first public
  declaration (`lib-default-namespace`, see [Warnings](#warnings)).
- A directory a library read with `-L` is walked into its subdirectories, but
  not into one that holds a library of its own. The flat headers 0.18.x wrote
  are still read in 0.19.x.

Up to 0.18.x each public module produced one `<module>.fly.h`, flat in the
output directory, named after the source file (`str.fly` gave `str.fly.h`). From
0.16.0, source files of one library that share a base name in different
directories put their namespace in the header's name: `a/p.fly` (`namespace a`)
and `b/p.fly` (`namespace b`) give `a.p.fly.h` and `b.p.fly.h`. From 0.18.0
names are compared without case (`Util.fly` and `util.fly` share a name: on
Windows and macOS their headers would be one file), and files that still share
a name in one namespace, or in none, add the directory that tells them apart:
`x/Util.fly` and `y/util.fly` of `namespace probe` give `probe.x.Util.fly.h` and
`probe.y.util.fly.h`. Such a header carries a second line, `// fly-file <tag>`,
naming the file its private symbols belong to. Up to 0.17.x two such files of
one namespace were an error, and names that differed only by case wrote one
header on Windows and macOS: the second replaced the first. Up to 0.15.x the
second header silently replaced the first.

Most of a header is declarations: signatures with no bodies, since the code lives
in the archive. The exception is a **generic** class or function, which the header
carries **as source, body included**. Monomorphization re-walks a template's
syntax with the type parameter bound to a concrete type, so — exactly as in C++
headers or Rust's rlib metadata — no compiled form of a template can be shipped
in its place.

A `public` class is declared with every field, since the layout of its objects
needs them all, and with every method and constructor that is not `private`,
in the order the class declares them. From 0.16.0 each member is written with
its modifiers (`private`, `protected`, `static`, `const`, `final`, `abstract`),
and the class with `abstract` or `final`: a program reading the header is held
to the same rules as one compiled with the library's source. `private` methods
and constructors are left out: they are called only from inside the class, and
never through its method table. A class whose constructors are all `private`
is given one line, `private Name()`, so that the reader does not take it for a
class with the default constructor.

From 0.21.0 a parameter is written with its default value (`const int factor = 10`),
as the constant it stands for: a `static const` field the reader could not name is
written as its value, also in the text of a generic. A program compiled against the
header carries that value until it is built again (see
[Default values](@/docs/0.25.0/Fly-Language-Reference.md#default-values)).

A header also declares, from 0.16.0, each type that is not `public` and that
one of its declarations names: the type of a field, a parameter or a return
type of a listed method or of a `public` function, a base class or an
interface, a type a template's text names — and the types those name in turn.
Such a type keeps the modifier it has (none, or `private`) and is written like
a `public` one, in the header of the file that declares it. The program needs
it to read the header at all, and to lay out an object that holds a struct of
that type; it still cannot write the type's name, which is refused with the
message of the source build. A non-public type that nothing in a header names
is not declared. Up to 0.15.x such a header could not be read (`unknown type`).

Only the templates travel that way; everything else in the module stays a
declaration, and no name is emitted twice. When a template's body calls a
non-public function of its own module, that function travels with it and
the compiler warns, naming it — it is private code becoming readable in a
shipped artifact.

---

## Output and paths

| Option | Meaning |
|---|---|
| `-o <file>` | output name (default: named after the entry — see below) |
| `--out-dir <dir>` | directory for the output *and* its intermediate objects |
| `--src-dir <dir>` | source root for discovery and import resolution (default: `.`). **Repeatable** — the first is the discovery root, all of them resolve imports. Each must be a directory that exists (from 0.16.0) |
| `--entry <file>` | the file declaring `main()`, instead of discovering it; with `--test`/`--suite`, the one suite file to build |
| `-L <dir>` | package dir: its `.fly.h` headers resolve imports, its `.a`/`.lib` archives and its dynamic libraries (`.so`, `.dylib` or `.dll`, the target system's) are linked; where the directory holds an archive and a dynamic library of one name, the archive is linked. **Repeatable** — one per library directory: every directory resolves imports and is linked, in the order given (up to 0.15.2 only the last one was read, and no dynamic library was linked). Each must be a directory that exists (from 0.16.0) |
| `--runtime-lib-dir <dir>` | dir holding `fly_std_lib.a` / `fly_runtime_lib.a` (default: `<exe>/../lib`). From 0.17.0 the default is the `lib/` of the installation `fly` belongs to, `<exe>/lib` (a Windows release) then `<exe>/../lib` (Linux and macOS); when neither exists, this directory also holds the standard library's headers (fly-lang/fly#365) |
| `--mingw-sysroot <dir>` | mingw/UCRT sysroot for Windows linking (default: `<exe>/mingw`) |
| `--sysroot <dir>` | the root of the target machine's C library, for a Linux link on another processor (`--target aarch64-unknown-linux-gnu` from an x86_64 machine, or the reverse): the start-up files and `libc.so` are looked for in `<dir>/usr/<target>/lib` (the layout of the Debian and Ubuntu cross packages, such as `libc6-dev-arm64-cross`), then `<dir>/lib/<target>`, `<dir>/usr/lib/<target>` and the plain `lib` directories. Without it, a link for another processor looks under `/`. From 0.24.0 |
| `--llvm-lib-dir <dir>` | dir holding `LLVM-22.lib` for programs using the LLVM-C API (default: `<exe>/llvm/lib`) |
| `--link-lib <name>` | link a native library (`-lname`) |
| `--keep-object` | keep the object of a linked build (`<output>.o`) next to the output instead of deleting it |
| `--rpath <dir>` | a run-time library search path of the executable, repeatable; `$ORIGIN` is the executable's directory (`@loader_path` on macOS), and is searched without asking when a dynamic library is linked. Windows has none: a DLL is found next to the executable |
| `--tls` | `https` and `fly.net.tls` on Linux and macOS, with OpenSSL. Windows has them always, with its own Schannel (from 0.21.0; up to 0.20.0 it needed `--tls` too) |

### Dynamic libraries

`--lib-dyn` builds a directory into a dynamic library and one `.fly.h` per
public module. A program uses it as it uses an archive: it names the directory
with `-L`, the headers resolve its imports and the library is linked.

```
fly --lib-dyn -o dyn --out-dir out --src-dir lib     # out/dyn.so (.dylib, .dll) + out/dyn.fly.h
fly --src-dir prog -o app --out-dir out -L out       # out/app, linked against out/dyn.so
```

- **At run time the library is found next to the executable**, on the three
  systems: Windows looks there by itself, and on Linux and macOS a program
  linked against a dynamic library searches its own directory (`$ORIGIN`,
  `@loader_path`). `--rpath` adds other directories — `--rpath '$ORIGIN/../lib'`
  for a `bin/` + `lib/` layout — and the system's own means still apply (`PATH`,
  `LD_LIBRARY_PATH`, `DYLD_LIBRARY_PATH`).
- The library is recorded under its file name (the `SONAME` on Linux,
  `@rpath/<name>` on macOS): it can be moved with the program, not renamed.
- On Windows no import library is written: the linker reads the `.dll`.
- **One runtime** (from 0.16.0). A dynamic library and a program that links one
  take the standard library and the runtime from one more dynamic library,
  `fly_runtime.dll` (`libfly_runtime.so`, `libfly_runtime.dylib`), which the
  compiler links from its own archives next to what it builds — when it is
  missing or older than them — and which is loaded once at run time. An object
  crosses the boundary like a value: created by the library, it is deleted by the
  program, and one nobody deletes is in the report at the end of `main`. Ship it
  with the program, next to the library. A program that links no dynamic library
  is built from the archives in one piece, as before. Up to 0.15.x each side had
  its own copy: on Windows an object created by the library and deleted by the
  program corrupted the heap (`0xC0000374`), and the library's objects were not
  reported. From 0.17.0 (fly-lang/fly#354), on Linux and macOS, a program
  that links a dynamic library whose directory already holds the shared runtime
  uses that one and writes no copy next to itself: at run time the loader finds
  the runtime where it finds the library. The shared runtime is linked from the
  archives alone, never with the native libraries the library's code asks for
  (`new CLang(…)`), which go into the library's own link. The shared runtime also makes the library small: it holds its own
  code alone (a one-class library: 67 KB instead of 1.5 MB on Windows).
  From 0.21.0 (fly-lang/fly#478) `--tls` on any of the targets that share it is
  enough: the runtime is linked again when it lacks the TLS backend, and keeps it
  when a target without `--tls` is built later. Up to 0.20.0 `--tls` did nothing,
  and said nothing, when the runtime was already there: give it to the library
  too, and delete the old runtime.

Up to 0.15.2 a program could not link what `--lib-dyn` built: `-L` linked
archives only, and on Linux and macOS the library was written without an
extension.

With no `-o`, the output is named after what the build starts from:

| The build | Default name |
|---|---|
| a program (one file declares `main()`) | that file's name without `.fly`, written next to the file; under `--out-dir`, the name alone — `src/main.fly` gives `<out-dir>/main` |
| `--suite=<Sel>` | the selector |
| `--suite` with one suite | the suite's name |
| `--suite` with several suites, `--lib`, `--lib-dyn`, a compile of a whole directory | the source directory's name: `--src-dir proj` gives `proj`, and `.` is the directory it is (in `myproj/`, `fly --suite` builds `myproj`) |

Under `--out-dir` a default name never carries a directory of the sources, so
the output lies directly in `<out-dir>`. From 0.16.0; up to 0.15.x the name
kept the path of the entry file below `--out-dir`, a directory that does not
exist there, and the build stopped with `error: object emission failed`. A
failed emission now names the path: `error: object emission failed: cannot
write 'out/missing/app.o'`.

`--tls` is opt-in for a reason: linking the real backend makes the program
depend on the platform's TLS library, so a build without it still links on a
machine that has none. On Windows the library is part of the system, and from
0.21.0 it is always linked. Elsewhere, without the flag,
[`fly.net.tls.available()`](@/docs/0.25.0/Fly-API-net-tls.md) returns `false` and every
connect attempt fails cleanly instead of pretending otherwise.

On Linux the encryption and the signatures of [`fly.crypto`](@/docs/0.25.0/Fly-API-crypto.md) (from 0.21.0) come from
the same library, so they need `--tls` too: without it creating a key fails with
`CryptoError.NOT_AVAILABLE`. Windows and macOS need no option for them.

---

## Test options

Covered in depth in [Testing](@/docs/0.25.0/Fly-Testing.md); the short version:

| Option | Meaning |
|---|---|
| `--suite` | build ONE test executable containing **every** discovered suite, run it, and exit with the run's code (0 = all passed, 1 = failures). From 0.16.0 the files of each directory are read sorted by name, so the suites run in the same order on every machine |
| `--suite=<Sel>` | run a subset. `Sel` is a **suite name** (`MathSuite`), a **qualified name** (`fly.math.test.MathSuite`), or a **namespace** — a namespace runs every suite declared under it, sub-namespaces included (`--suite=fly.compiler.target.test`) |
| `--test` | bare: compile in test mode (`test {}` blocks compiled in) without running anything — for library builds whose blocks a later suite activates |
| `--test=<Method>` | run only that test-method (`Prova` matches `Prova` or `ProvaTest`). A filter matching **zero** methods across the selected suites is a compile error — a typo cannot produce a green run |

A selector that matches no suite or namespace is an error, and so is an empty
one (`--suite=`, `--test=`). `--suite` builds the suites **and runs them**, so
it cannot be combined with an output that is not run: `--suite` with
`--no-output`, `-c`, `--emit-ll`/`--emit-bc`/`--emit-as`, `--lib` or `--lib-dyn`
is an error (from 0.16.0; up to 0.15.x such a build ran nothing and exited 0, a
green result for suites that never ran).

---

## Codegen and target

| Option | Meaning |
|---|---|
| `-O<n>`, `-O <n>` | optimisation level 0–3; any other value is an error (from 0.16.0; up to 0.15.x `-O4` was `-O3`, `-Ox` was `-O0` and a huge number stopped the driver). At 1–3, LLVM's optimization pipeline (`default<O1>` to `default<O3>`) runs before the module is written, whatever the output: object, assembly, `--emit-ll` or `--emit-bc`. At 0 none runs. From 0.16.0; up to 0.15.x every level wrote the code of `-O0`. |
| `--target <triple>` | target triple (default: the host; on Windows `x86_64-w64-windows-gnu` — Fly links UCRT-only through its bundled toolchain, no MSVC) |
| `--target-cpu <cpu>` | the CPU LLVM generates code for, e.g. `x86-64-v3` (default: generic); `native` is the processor of the machine that builds, see [below](#the-processor-a-program-is-built-for). A name LLVM does not know is reported by LLVM (`'…' is not a recognized processor for this target`) and the code is built for a generic CPU. From 0.16.0; up to 0.15.x the option was read and not used |
| `-j`, `--jobs <n>` | LLVM parallelism (0 = auto); anything but a number is an error (from 0.16.0) |
| `--mcmodel <m>` | the code model: `tiny`, `small`, `kernel`, `medium`, `large` or `default` (the target's). x86 builds `small`, `kernel`, `medium` and `large`; AArch64 `small` and `large`, and `tiny` on ELF; other targets `small`. Another name, or a model the target does not build, is an error. From 0.16.0; up to 0.15.x any value was taken and not used |
| `--mthread-model <m>` | `posix` (default) or `single` — validated, not yet applied by the backend (a warning says so; silent in 0.14.6) |
| `-pie` | link-mode flag (ELF/Linux targets; ignored by the Windows linker). From 0.16.0 a program is position independent (PIE) by default and `-pie` changes nothing. Up to 0.15.x a program was PIE only with `-pie`. The protections every link adds are listed in [Conformance](@/docs/0.25.0/Fly-Conformance.md#protections) |
| `-static` | removed in 0.24.0 (fly-lang/fly#542): an error that says why (`-static-pie`, never an option, gets the same). A static program with glibc did not link (no unwinder in the link), and once linked it still needs the system's libraries for name lookups; static programs are studied with musl (fly-lang/fly#540). Up to 0.23.0 `-static` linked at a fixed address on Linux and did nothing elsewhere |
| `--debug-symbols` | emit DWARF: functions, files, source lines, parameters and locals (from 0.14.8; ignored with a warning in 0.14.7, silently in 0.14.6) |
| `--debug-prefix-map=OLD=NEW` | write `NEW` instead of the directory prefix `OLD` in the DWARF file names and, from 0.15.0, in the source positions of run-time trap messages (repeatable; the last match wins; `/` and `\` compare equal). Keeps the build machine's paths out of the object (from 0.14.8) |
| `--trace-calls` | log every call of your code through [`fly.log`](@/docs/0.25.0/Fly-API-log.md): the values it takes, what it returns, the failure that leaves it (see below) |
| `--coverage[=<dir>]` | mark the lines and the functions that run (from 0.24.0); with `--suite`, report after the run those of the sources below the source directories, or below `<dir>` (repeatable), and write `lcov.info`; see [Testing](@/docs/0.25.0/Fly-Testing.md#coverage-coverage) |
| `--coverage-data <dir>` | the directory of the marks and of `lcov.info` (default: `coverage`, in `--out-dir`) |
| `--fuzz` | build code that tells the fuzzer which blocks run and what is compared (from 0.24.0); with `--suite`, fuzz the suites' fuzz methods, `FLY_FUZZ_TIME` seconds each (60 by default), instead of running their tests; see [Testing](@/docs/0.25.0/Fly-Testing.md#fuzzing-fuzz) |
| `--no-cf-protection` | build without the protection of the control flow the platform has, on by default ([Protections of the programs](@/docs/0.25.0/Fly-Conformance.md#protections)): on Windows Control Flow Guard, every indirect call (a virtual or interface method, a function pointer) checked against the table of valid targets, which costs up to +49% on a loop of virtual calls (fly-lang/fly#357); on x86-64 Linux Intel CET, an `endbr64` at the start of every function reachable through a pointer (IBT) and the hardware shadow stack (SHSTK), at no measurable cost (fly-lang/fly#358); on AArch64 Linux BTI, a `bti` at every place an indirect branch may land, and PAC, the return address signed and checked in every function that saves it (fly-lang/fly#538). Nothing on the other targets. From 0.24.0; it replaces `--no-guard-cf` and `--no-cet` (0.17.0 to 0.23.0), which are now unknown options |
| `--no-gc-sections` | keep the functions and the data nothing in the program reaches. They are left out by default since 0.22.0 (see [Only what the program reaches](#only-what-the-program-reaches)) |
| `--lto` | optimize the program together with the runtime, the standard library and the libraries that hold the form for it (from 0.24.0); it needs `-O1` or higher. With `--lib`, the archive holds the library in both forms. From 0.25.0 it is on by itself at `-O2` and above, except for a suite and with `--no-gc-sections` (see [A program optimized with its libraries](#a-program-optimized-with-its-libraries)) |
| `--no-lto` | build at `-O2` or above without `--lto` (from 0.25.0) |
| `--no-error-trace` | build without the trace of failures (from 0.20.0). A program is built with it by default: an unhandled failure prints where it was raised and the calls it went through, and `error.trace` gives the same text (see [Where a failure comes from](@/docs/0.25.0/Fly-Language-Reference.md#error-trace)). Without it the program holds no origin, no call positions and none of the names of files and functions the trace needs; `error.trace` is `""`, and from 0.21.0 the lines of [`fly.log`](@/docs/0.25.0/Fly-API-log.md) name no file and line. It costs size only (about +6% on the compiler library), nothing at run time while nothing fails |
| `--no-wipe-check` | build without the check that no object outlives the `wipe` call that created it. It is on by default since 0.19.0 in a program that has a `wipe` function and in every library: a store of an object reference that would outlive its call stops the program with `error 134` (fly-lang/fly#431) |

### The processor a program is built for

A program is built for a generic processor of its architecture, optimized or not: on x86-64 it runs on
every 64-bit PC, on AArch64 on every ARMv8 machine. `--target-cpu` asks for more, and a program built
for a newer processor stops with an illegal instruction on an older one:

| `--target-cpu` | Runs on |
|---|---|
| none, or `generic` | every processor of the architecture |
| `x86-64-v2` | x86-64 with SSE4.2 and POPCNT (Intel from 2008, AMD from 2011) |
| `x86-64-v3` | x86-64 with AVX2, FMA and BMI2 (Intel Haswell from 2013, AMD Excavator from 2015) |
| `native` | the processor of the machine that builds, and those with the same features (from 0.24.0) |

`native` takes the name and the features LLVM reads from the machine that runs `fly`, as clang's
`-march=native` does. It means nothing for code built for another machine: with a `--target` that is not
the machine's own it is an error. Up to 0.23.0 `native` was
not recognized and stopped the compiler. `fly build` takes the option from a target's `flags`, e.g.
`flags = { "--target-cpu", "x86-64-v3" }`.

The default stays generic (fly-lang/fly#548), because the gain does not pay for programs that no longer
start. Measured in 0.24.0 on an Intel i7-8750H, `-O2`, Benchmarks Game programs, time with
`x86-64-v3` against generic: spectral-norm −8%, n-body −2% to −5%, mandelbrot unchanged, fannkuch-redux
+10% (slower). The run-time checks keep most loops from using the wider instructions; the release
of Fly itself is built for a generic processor.

### Only what the program reaches

Since 0.22.0 a program holds only the functions and the data it can reach from
`main`, at every `-O` level. The rest of the standard library, of the runtime and
of your own code stays out:

```fly
void main() {
}
```

| This program, `-O2` | Windows | Linux x86-64 | macOS arm64 |
|---|---|---|---|
| 0.21.0 | 1,302,528 bytes | 1,424,208 bytes | 1,441,392 bytes |
| 0.22.0 | 47,616 bytes | 27,472 bytes | 72,184 bytes |

What no call names but the program can still reach stays: the methods of an object
used through an interface or a base class, and the initializer of a static field. A
dynamic library (`--lib-dyn`) keeps everything it exports.

`--no-gc-sections` keeps it all, as before 0.22.0. It is for a program that links a C
library whose parts register themselves and are never called by name.

On Windows, a program built without `--debug-symbols` also leaves out the debug
information of the C runtime it is linked with. The names of the functions stay, for
debuggers and profilers.

### A program optimized with its libraries

The runtime, the standard library and the libraries of a project reach a program
already compiled. A call into them is a real call, even when the function called is
one line long:

```fly
for i in 0..n - 1 {
    total = total + str.byteAt(text, i)     // one call into the library per turn
}
```

From 0.24.0 `--lto` builds the program together with them: the optimizer sees the
function called, and can fuse it into the loop. From 0.25.0 a build at `-O2` or
above does it without being asked:

```sh
fly --src-dir app -O2 -o app            # optimized together with its libraries
fly --src-dir app -O2 --no-lto -o app   # at -O2 without it
fly --src-dir app -O1 --lto -o app      # at -O1 with it: the link optimizes at that level
```

In 0.24.0 it was on request only, with `--lto` or `lto = true`.

With `fly build` the profile decides. Without an `lto` entry it is on from
`optLevel` 2; `lto = false` turns it off, `lto = true` turns it on at `optLevel` 1.
`--lto` and `--no-lto` on the command line of `fly build`, `fly run` and `fly test`
go over the profile:

```fly
Profile[] profiles = {
    { name = "release", optLevel = 2, debugInfo = false },              // with it
    { name = "quick", optLevel = 2, debugInfo = false, lto = false }    // without
}
```

A suite is built to be run once: `fly test` and `--suite` take it only with `--lto`
or `lto = true`. So does a link with `--no-gc-sections`, which keeps the code
nothing reaches: optimized together with its libraries, the program would lose it.

What it opens:

- **the runtime and the standard library**: the archives of a release hold both
  forms, the machine code and the form the optimizer reads;
- **the dependencies `fly build` compiles from their sources**: in a build with it
  they are built with both forms too;
- **a library built with `--lib` at `-O2` or above**, or with `--lib --lto`. A
  library built with `--no-lto`, or below `-O2`, is linked as it is, and stays
  closed.

A library with both forms is still one file. The second form is in a section of
it that the linker leaves out (`.llvm.lto` on Linux, `.flylto` on Windows,
`__LLVM,__bitcode` on macOS): no program has any of it. In a link with `--lto`,
`fly` takes that section out of the file and gives it to the linker in
place of the machine code.

It is LLVM bitcode, which a later LLVM reads and an earlier one does not. So a
library also says which LLVM wrote it, in a second section left out the same way
(`.flylto.v`, `.flyltv`, `__LLVM,__flyltov`), as the text `fly-lto-llvm=22`. A
library built by a Fly with a later LLVM than the one that links the program is
linked as machine code, as one without the second form is, and a warning names it:

```
warning[lto-library-newer]: 'lib/geo.a' was built with '--lto' by a newer Fly (LLVM 23, this one has LLVM 22): it is linked as machine code
```

The program is the same program; that library alone stays closed to the
optimizer. Building the library again with the Fly that links opens it.

The source does not change, every run-time check stays, and the program prints what
it prints with `--no-lto`.

It costs build time, for a gain that depends on the program: a build that has to
be quick is one without optimization, or with `--no-lto`. On the benchmark programs
of 0.24.0, on Windows and on Linux x86-64:

| | without | with `--lto` |
|---|---|---|
| building a small program | 0.3 to 1.7 s | 1.6 to 6.2 s |
| run time, on average | 1 | about 0.95 |
| run time, one program | 1 | from 0.8 to 1.08 |

`--lto` without optimization would only make the build slower, so it is an error:

```
error[lto-without-optimization]: cannot use '--lto' without optimization: add '-O1' or higher
error[lto-profile-unoptimized]: profile 'debug' has 'lto' and 'optLevel' 0: 'lto' needs 'optLevel' 1 or higher
```

With `-c`, `--no-output` or `--emit-ll`/`--emit-bc`/`--emit-as` there is nothing to
link or to archive, and it is an error too.

### `--trace-calls`: function-call tracing

`--trace-calls` makes the compiler log every call of your code through
`fly.log`: when a function is entered, with the values of its parameters; when
it returns, with the values it returns; and when a failure leaves it, with that
failure. It is Fly's `-finstrument-functions`: no source change, no import (the
std archive is linked into every program anyway).

What gets instrumented: every function, method and constructor **of your
code**. The `fly.*` namespaces (std, runtime, the compiler) are excluded, both
to keep the trace readable and because the hooks themselves live in `fly.log`.
A `fail` caught by an enclosing `handle` branches to the handle block — that is
not a function exit, and correctly logs nothing.

The instrumented binary is **silent by default**: the hooks print at `TRACE`,
and the logger's threshold defaults to `INFO`. Tracing is switched on at *run*
time:

```sh
fly --trace-calls -o app
FLY_LOG_LEVEL=trace ./app
```

```text
2026-12-12 17:42:29 [TRACE] #0 main.fly:40 > app.main()
2026-12-12 17:42:29 [TRACE] #0 main.fly:8 > app.add(a=1, b=2)
2026-12-12 17:42:29 [TRACE] #0 main.fly:9 < app.add = 3
2026-12-12 17:42:29 [TRACE] #0 main.fly:12 > app.greet(who="Marco", loud=true)
2026-12-12 17:42:29 [TRACE] #0 main.fly:16 < app.greet = "HELLO Marco"
2026-12-12 17:42:29 [TRACE] #0 main.fly:28 > app.User.isAdult(this=User@0x16809ac0280)
2026-12-12 17:42:29 [TRACE] #0 main.fly:29 < app.User.isAdult = true
2026-12-12 17:42:29 [TRACE] #0 main.fly:36 > app.load(name="")
2026-12-12 17:42:29 [TRACE] #0 main.fly:32 > app.find(name="")
2026-12-12 17:42:29 [TRACE] #0 main.fly:33 <! app.find fail AppError.NO_USER (1): no user with an empty name
2026-12-12 17:42:29 [TRACE] #0 main.fly:37 <! app.load fail AppError.NO_USER (1): no user with an empty name
2026-12-12 17:42:29 [TRACE] #0 main.fly:46 < app.main
```

Like every line of [`fly.log`](@/docs/0.25.0/Fly-API-log.md), from 0.21.0 a trace
line names its thread and its place (fly-lang/fly#468): `#0` is the thread of
`main`, `#1`, `#2`, … the threads the program starts, in the order of the
starts; then the file, without its directory, and the line. The lines are not
indented: `>` and `<` with the same thread number follow one thread, also when
the lines of several threads interleave.

```text
[TRACE] #1 main.fly:6 > app.work(n=1)
[TRACE] #2 main.fly:6 > app.work(n=2)
[TRACE] #1 main.fly:11 > app.step(n=1)
[TRACE] #2 main.fly:11 > app.step(n=2)
[TRACE] #1 main.fly:13 < app.step = 2
[TRACE] #2 main.fly:13 < app.step = 4
```

Up to 0.20.0 a line was indented by its call depth, one counter for the whole
program: with two threads the indentation was wrong and no line said whose it
was. A program built with `--no-error-trace` holds no file names, and its lines
have no place: `[TRACE] #1 > app.work(n=1)`.

A line is one of (the values from 0.20.0; up to 0.19.x a line held the
function's name alone), each with the line it names:

| Line | When |
|---|---|
| `> name(a=1, b=2)` | the function is entered: each parameter and its value; in a method, `this` first. The line where the function is declared |
| `< name = 3` | it returns: the returned values, separated by `, `; `< name` when it returns none. The line of the `return`, or of the closing brace when the body runs to its end |
| `<! name fail AppError.NO_USER (1): message` | a failure leaves it: the constant of its enum and its number (the number alone for a failure that comes from no enum), then its message, as the report of an unhandled failure names it. The line of the `fail`, or of the call that failed |

How a value is written:

| Type | Written as |
|---|---|
| integers, `float`, `double`, `bool`, an enum value | as in an interpolated string: `42`, `2.5`, `true`, `SLOW` |
| `string` | between quotes, with `"`, `\` and control characters as escapes (`\n`, `\t`, `\x07`); beyond 64 bytes the rest is left out and `…` says so |
| a struct | its fields: `{x=4, y=5}` |
| an array | its element type and its length: `int[3]` |
| an object (class or interface) | its type and its address, `User@0x16809ac0280`, so the same object is recognized from call to call; `null` when there is none. Its fields are not written |
| a function value | `fn` |

The values are put in a text only when the line is going to be printed: at any
other level an instrumented program asks `fly.log` once per entry and once per
exit, and formats nothing. Each hook call carries its own zeroed error slot and
the failure that leaves a function is only read, so tracing never disturbs it:
exit codes, the report of an unhandled failure and `error.trace` are identical
with and without the flag.

With `fly build`, a profile turns it on: `traceCalls = true` (see
[the profile fields](#manifest-schema)).

---

## Diagnostics and introspection

| Option | Meaning |
|---|---|
| `-v`, `--verbose` | log each compilation phase to stderr |
| `--debug` | verbose logging (also requests DWARF) |
| `--print-stats` | compilation statistics to stderr (files parsed, deps pulled, headers loaded, dirs scanned) |
| `--stats-file <f>` | write the statistics as JSON to `<f>` |
| `--log-file <f>` | log every diagnostic to `<f>` |
| `--log-format <fmt>` | diagnostics log format: `txt` (default) or `json` |
| `--ftime-report` | no effect yet (a warning says so; silent in 0.14.6) — use `--print-stats` |
| `-w`, `--no-warning` | report no warning (the compiler's and the driver's "no effect yet" notes) |
| `--warnings-as-errors` | a warning fails the build like an error (from 0.15.0) |
| `--no-warn=<name>` | switch off one warning, by the name shown after its message: `unused-variable`, `unused-import`, `shadow`, `lossy-conversion`, `header-private`, `missing-const`, `free-not-destructor`, `module-name`, `lib-default-namespace` (repeatable; from 0.15.0; `non-exhaustive-switch` up to 0.17.0) |
| `--version` | print the version |
| `--help` | full usage |

### Warnings

From 0.15.0 the compiler reports code that is valid but probably not what was
meant. A warning never stops the build (unless `--warnings-as-errors`), and its
message ends with its name in brackets:

```
main.fly:8:9: warning: unused variable 'count' [unused-variable]
main.fly:5:13: warning: 'total' shadows the local variable of the same name declared in an enclosing scope [shadow]
```

| Name | Reported when |
|---|---|
| `unused-variable` | a local variable that no name ever refers to, at the end of its block. Not reported for a name starting with `_` (unused on purpose: `bool _ok = table.insert(x)`) |
| `shadow` | a local variable that hides a local variable or a parameter of an enclosing scope |
| `unused-import` | an `import` none of whose names the file writes: the prefix of `import fly.str` (`str.`), the symbol of `import fly.data.List`, any name of `import fly.str.*`. Checked on the source text, so it can only miss a case, never report a used import |
| `lossy-conversion` | an integer converted implicitly to a floating type that cannot hold all its digits: `int`, `uint`, `long`, `ulong` into `float` (24-bit mantissa); `long`, `ulong` into `double` (53). Not for a literal, nor with an explicit cast |
| `non-exhaustive-switch` | up to 0.17.0 only: a `switch` over an enum, with no `default`, that does not handle every value of the enum. From 0.18.0 it is an error ([Language Reference 9.4](@/docs/0.25.0/Fly-Language-Reference.md#switch-statement)), and the name is no longer accepted by `--no-warn` |
| `header-private` | a private declaration shipped as readable source in a `.fly.h` because a generic template uses it |
| `missing-const` | a parameter without `const` that the body never writes (from 0.16.0). A non-`const` parameter is an output: the callee may write the caller's variable, so one never written belongs as `const`. Written means the parameter itself: an assignment, `++`/`--`, a receiver of a multi-assignment, a variable passed to a non-`const` parameter, `delete`; a field or an element written through it (`p.x = 1`, `p[i] = 1`) does not count, as `const` protects the variable only. Not reported for a name starting with `_`, a generic function or class, `fly.runtime` and `fly.llvm` (where `const` decides the C signature), and a method with a slot in the method table, whose parameters must declare `const` as the method it overrides |
| `module-name` | a source file whose name is not the last segment of its namespace, nor a class, struct, interface, enum, suite or function it declares (from 0.19.0; [Language Reference 10.1](@/docs/0.25.0/Fly-Language-Reference.md#namespace-declaration)). Not reported for a header, nor for a file with no namespace and no declaration |
| `lib-default-namespace` | a file of a library with no `namespace` that declares something public: a library does not export the default namespace, which is the program's, so the file gets no header (from 0.19.0). The message names the first public declaration: give the file a namespace |
| `free-not-destructor` | a class that declares `free()` with no parameters and has no destructor in its hierarchy (not static, not in a header). Up to 0.16.0 `delete` called such a `free()`; now it is an ordinary method, so what it releases would stay: move its body into the destructor `delete() { … }` |

Warnings are about the code being compiled: none is reported inside a shipped
`.fly.h` header, including the generic code instantiated from one. The Fly tree
builds its own libraries and tools with `--warnings-as-errors`.

---

## Exit codes

| Situation | Exit |
|---|---|
| build succeeded | 0 |
| compile/link error | 1 |
| command-line error: unknown option, missing or invalid value, argument too many, options that cannot go together | 1 |
| a project command (`fly build`, `run`, `test`, `lock`, …) run where there is no `Manifest.fly` | 2 |
| `fly init` where a manifest or `src/main.fly` already exists, or with a `--name` or `--version` the manifest refuses | 3 |
| `Manifest.fly` does not parse (each error is printed with its place, from 0.16.0) | 210 |
| `Manifest.fly` declares no class extending `fly.meta.Manifest` | 211 |
| `Manifest.fly` does not respect the schema (each issue is printed with its place) | 212 |
| `fly fmt`: a path that does not exist or is not a `.fly` file, a file that does not parse, a directory that cannot be read | 2 |
| `fly fmt --check`: a file would change | 1 |
| `fly doc`: a path that does not exist or is not a `.fly` file, a file that does not parse or cannot be read (a missing comment is a warning, exit 0) | 2 |
| `--suite` run | the **run's** code: 0 = every case passed, 1 = any failure |
| running a built program | `main()`'s error protocol: 0 clean, otherwise the code of the last unhandled failure (printed as `error <code>: <message>`) |

---

## Projects — `Manifest.fly`

Everything above is the **unitary** mode: one directory, one artifact, no
configuration. A project adds a `Manifest.fly` in the working directory (only
that name, from 0.18.0: a project command run where there is a `manifest.fly`
and no `Manifest.fly` stops with `error: 'manifest.fly' is not a project
manifest: a manifest is named 'Manifest.fly', rename it`, on every system; a
`manifest.fly` next to a `Manifest.fly` is a source file like any other. Up to
0.17.x the lowercase name was read too, and ignored without a word next to
`Manifest.fly`) and a set of subcommands that manage
multiple targets, dependencies, a lockfile, the local registry and an incremental cache.

**There is no TOML.** The manifest *is* Fly source — a class extending
`fly.meta.Manifest`, with literal field initialisers — and the package manager
reads it with **the compiler's own parser**, walking the AST. One language, one
parser, and a manifest your editor already understands. The read is parse-only:
no semantic analysis, no codegen.

### `fly init`

```sh
fly init --name hello --version 0.1.0
```

writes `src/main.fly` and this `Manifest.fly`:

```fly
namespace pkg.manifest
import fly.meta.*

class Manifest : fly.meta.Manifest {
    string name = "hello"
    string version = "0.1.0"
    string flyVersion = "0.14.4"
    Target[] targets = { new Target("hello", "src/main.fly", "") }
}
```

Both flags are optional (`my-project` and `0.1.0` by default). `fly init`
writes over nothing: an existing manifest or `src/main.fly` stops it, with
exit 3 (up to 0.15.x it replaced an existing `src/main.fly` with the
template). The name and the version must be ones the manifest accepts (see
the schema below): `fly init --name "Bad Name"` prints why and writes nothing
(up to 0.15.x it wrote a manifest no command could read).

### Manifest schema

The fields are those of `fly.meta.Manifest`, and every one is optional. From
0.16.0 `fly.meta` is a module of the standard library (`std/lib/meta.fly`), so
the toolchain ships its header in `lib/` ([API](@/docs/0.25.0/Fly-API-meta.md)). Object
collections are array literals of `new T(...)` with **positional** arguments,
and trailing arguments may be omitted.

| Field | Type | Meaning |
|---|---|---|
| `name` | `string` | package name: lower-case letters, digits, `-` and `_` |
| `version` | `string` | the package's version, in the form its author chooses: letters, digits, `.`, `-` and `_` (`1.2.3`, `2026.11`, `1.0.0.RC1-SNAPSHOT_linux`) |
| `description`, `license`, `homepage`, `repository` | `string` | metadata |
| `flyVersion` | `string` | the toolchain version the project expects |
| `registries` | `Registry[]` | the registries dependencies are fetched from, each `{ name = "...", url = "..." }` (from 0.16.0, see [Dependencies](#dependencies)) |
| `registry` | `string` | the registry of a dependency that names none: the name of one of `registries`; not written, it is `local`, the registry of the machine (from 0.23.0) |
| `authors` | `string[]` | |
| `publisher`, `copyright` | `string` | the company and the copyright line a Windows program shows (from 0.22.0, see [below](#what-a-windows-program-says-0-22-0)) |
| `linkLibs` | `string[]` | native libraries to link (`-lname`) |
| `release` | `string[]` | the directories and files of the project a release holds, next to `Manifest.fly` and `Lock.fly`; not written, it is `{ "src" }` (from 0.23.0, see [`fly release`](#fly-release)) |
| `targets` | `Target[]` | `new Target(name, path, lib)` — `lib` is `""` for an executable, else `"static"`, `"dynamic"` or `"both"`; or the named form below. See [the path of a target](#the-path-of-a-target) |
| `profiles` | `Profile[]` | build profiles, named form (from 0.15.2) |
| `dependencies`, `devDependencies` | `Dependency[]` | see below |

#### The path of a target

In the positional form the `path` names a source file, relative to the
project. For an executable it is the **entry**, the file whose `main()` the
program runs (built as with `--entry`), and its directory is the source
directory; for a library its directory is the library. From 0.16.0 the path
must name a `.fly` file that exists, inside the project:

```text
error: target 'x': path 'src/nothere.fly' does not exist
error: target 'x': no path (the source file to build)
error: target 'x': path '../a.fly' is outside the project
```

Two programs may then live in one directory, one target each:

```fly
Target[] targets = { new Target("a", "src/a.fly", ""), new Target("b", "src/b.fly", "") }
```

Up to 0.15.x only the directory of the path counted: a path naming a missing
file built the directory's program anyway, two programs in one directory
stopped with `multiple main() functions`, and an empty path built the
directory **above** the project. A build announces each target by its name
(`  fly a`), not by its path.

#### A manifest is checked against the schema (0.16.0)

`fly build`, `fly run`, `fly test` and every other command that reads the
manifest check what it writes against `fly.meta`, and stop on the first
manifest that does not respect it, naming each place:

```text
Manifest.fly:7:28: error: unknown field 'srcDir' in a target
error: Manifest.fly is not valid
```

A manifest that does not parse names its place the same way (from 0.16.0; up
to 0.15.x it said only that there was no valid manifest):

```text
Manifest.fly:4:54: error: unclosed '(': missing ')' to match the opening parenthesis
```

- **A field the schema does not declare** — in the manifest, in a target or in
  a profile — is an error. Before 0.16.0 it was left out without a word: a
  mistyped `srcDir` built a project that was not the one written.
- **A value has the shape of its field**: a string, a list of strings
  (`{ "a", "b" }`), `true` or `false`, and `0` to `3` for `optLevel`.
- **`lib` and `os` take their own values** (`"static"`, `"dynamic"`, `"both"`;
  `"linux"`, `"windows"`, `"macos"`): `os = "window"` used to skip the target on
  every host.
- **A name is written once**: a field of the manifest, of a target or of a
  profile; and two targets, two profiles or two dependencies do not share a
  name. Each of them needs one.
- **`name` and `version`**, when written, hold the characters the table above
  gives.

The manifest of a dependency is read by the same rules: a fetched package whose
manifest is not valid stops the resolution, with its first issue.
[`fly-lsp`](#fly-lsp-the-language-server) publishes the same errors on the
manifest while it is edited.

The schema holds what Fly reads and nothing else: `repositories`, `tst`,
`workspace` and `hooks`, which `fly.meta` declared before 0.16.0 and no command
read, are no longer part of it (registries are declared with `registries`; the
packages built together are listed in a file of their own,
[`Workspace.fly`](#workspaces-workspace-fly)).

#### Targets and profiles, named form (0.15.2)

A target or a profile can also be a **struct literal** with named fields, which
is how a target says more than a name, a path and a library kind:

```fly
Profile[] profiles = {
    { name = "dist", optLevel = 2, debugInfo = false, warningsAsErrors = true }
}

Target[] targets = {
    { name = "std", lib = "static", artifact = "fly_std_lib", srcDirs = { "std/lib" }, libDirs = { "@out" } },
    { name = "runtime", os = "linux", lib = "static", artifact = "fly_runtime_lib",
      files = { "runtime/lib/RuntimeLinux.fly" } },
    { name = "admin", srcDirs = { "tools/admin", "app" }, entry = "tools/admin/Admin.fly",
      libDirs = { "@out" }, flags = { "--runtime-lib-dir", "@out" } }
}
```

| Target field | Type | Meaning |
|---|---|---|
| `name`, `path`, `lib` | `string` | as in the positional form (`path` is ignored when `srcDirs` or `files` is set) |
| `srcDirs` | `string[]` | source roots (`--src-dir`); the first is where `main()` is discovered, the others resolve imports |
| `files` | `string[]` | compile exactly these files, copied into a directory of their own (for example one per-platform source out of several in the same directory) |
| `entry` | `string` | the file declaring `main()` (`--entry`), when the tree has more than one |
| `os` | `string` | `"linux"`, `"windows"` or `"macos"`: the target is built only on that host (`skipped` elsewhere) |
| `artifact` | `string` | the exact output name: a static library becomes `<artifact>.a` (`.lib` on Windows) with no `lib` prefix, and its `.fly.h` headers land next to it |
| `libDirs` | `string[]` | package directories (`-L`): their headers resolve imports and their archives and dynamic libraries are linked |
| `linkLibs` | `string[]` | native libraries for this target only |
| `flags` | `string[]` | further compiler arguments, one per element, passed as they are |
| `dir` | `string` | the subdirectory of the output directory the artifact lands in (a library's headers too), e.g. `"bin"` or `"lib"` for an installable layout |
| `copy` | `string[]` | files or directories copied into the target's directory: a file under its own name (a symbolic link is followed), a directory as a whole tree, `dir/prefix*suffix` for the matching files — possibly none, which is how an optional file is listed. A target with only `copy` compiles nothing; a copy is skipped when it already has the source's size and is not older |
| `rpaths` | `string[]` | where the executable finds its shared libraries at run time (`--rpath`), e.g. `"$ORIGIN/../lib"` |

In `libDirs`, `flags`, `copy`, `rpaths` and a profile's `debugPrefixMap`,
**`@out`** stands for the output directory (`@out/lib` for a library with
`dir = "lib"`): a later target finds the libraries an earlier one put there.
Up to 0.18.x the targets were built one after the other, in the order listed;
from 0.19.0 the ones that do not depend on each other are built at the same
time ([Parallel builds](#parallel-builds)). **`@root`** is the package
root (the directory `fly build` runs in) and **`@fly`** the installation of the
`fly` that compiles (the directory above its `bin/`, so `@fly/lib` is where it
reads the standard library's headers; on Windows, from 0.17.0,
the directory of `fly.exe` itself, which holds `lib/`).

| Profile field | Type | Meaning |
|---|---|---|
| `name` | `string` | the profile (`fly build --profile <name>`; `--release` is `release`) |
| `optLevel` | `int` | `-O<n>` |
| `debugInfo` | `bool` | `--debug-symbols` |
| `warningsAsErrors` | `bool` | `--warnings-as-errors` |
| `errorTrace` | `bool` | `false` is `--no-error-trace` (from 0.20.0); left out, the trace is on |
| `traceCalls` | `bool` | `true` is [`--trace-calls`](#trace-calls-function-call-tracing) (from 0.20.0): every call of the package's code is logged at `FLY_LOG_LEVEL=trace` |
| `debugPrefixMap` | `string` | `OLD=NEW` for `--debug-prefix-map`, or several pairs separated by `;` (the last one that matches a path wins), e.g. `"@root=.;@fly/lib=lib;@out=out"`: the objects then hold no path of the machine that built them |
| `lto` | `bool` | `true` is [`--lto`](#a-program-optimized-with-its-libraries) (from 0.24.0; recorded and not applied before): each program is optimized together with the runtime, the standard library and the dependencies of the project. `optLevel` must be 1 or higher. From 0.25.0, left out it is on from `optLevel` 2, and `false` is `--no-lto` |
| `assertions`, `strip` | `bool` | recorded, not applied yet |

A field left out keeps the built-in value of that profile name: `release` is
`-O3` with no debug info and assertions off, any other name `-O0` with debug
info and assertions on. Without a declared profile the built-in one applies.

The profile is the project's: from 0.24.0 its dependencies are built with it too
([Building with dependencies](#building-with-dependencies-0-16-0)).

#### A program reads its own manifest: `fly.meta.package`

Every executable `fly build` builds gets a generated module, `fly.meta.package`,
with the manifest's `name()`, `version()` and `description()` — the equivalent
of Cargo's `CARGO_PKG_VERSION`:

```fly
import fly.meta.package
import fly.os.io

void main() {
    io.printLn(package.version())   // the version Manifest.fly declares
}
```

Libraries do not get one (two libraries would define it twice).

#### What a Windows program says (0.22.0)

`fly build` writes what the manifest says in the `.exe` and `.dll` files it
builds for Windows. Windows shows it in the **Details** tab of a file's
Properties, and Task Manager shows the description:

```fly
class Manifest : fly.meta.Manifest {
    string name = "coffee"
    string version = "1.4.0-RC1"
    string description = "Counts coffees"
    string publisher = "Rossi Srl"
    string copyright = "© 2026 Rossi Srl"
}
```

| Details | Comes from |
|---|---|
| File description | `description`, or `name` when there is none |
| Product name | `name`; in a [workspace](#workspaces-workspace-fly), the workspace's |
| Product version | `version`, as written |
| File version | the numbers `version` starts with: `1.4.0.0` |
| Company | `publisher`; empty when not written (`authors` is not used) |
| Copyright | `copyright`; empty when not written |

Windows also keeps the version as four numbers, each up to 65535. They are the
ones `version` starts with, then zeros: `2026.11-beta` gives `2026.11.0.0`. With
no number at the start (`nightly`), or one that is too large, all four are zero.

Nothing else is written: no date, no name of a machine or a user, so the same
sources still give the same file. A program built by the plain `fly` command, with
no manifest, says nothing, and so do the programs of `fly test`. On Linux and macOS
nothing changes. A text longer than 2048 characters is cut.

Up to 0.21.x these fields were empty. This does not sign the program: a warning of
SmartScreen about an unknown publisher stays.

**Every `.exe` also carries an application manifest**, whichever way Fly builds it.
It asks for no administrator rights, declares Windows 10 and 11, and sets **UTF-8 as
the code page of the process**: the text a program passes to a
[C function](@/docs/0.25.0/Fly-API-bridge-c.md) arrives as it is, as on Linux and macOS.
Up to 0.21.x it was read in the code page of the computer, so a C function did not find
a file named `caffè.txt`. It takes Windows 10 1903 or later; an older one ignores it.
A C library that counts on the code page of the computer has to convert its own text.

#### Fly builds itself with `fly build`

The Fly repository has its own `Manifest.fly`: `fly build --profile dist` builds
runtime, TLS archives, standard library and compiler,
laid out as a release: `bin/` with the executables, the
linker, the debugger and (on Windows) the mingw sysroot, `lib/` with the
archives, their headers and the LLVM shared libraries, copied from the LLVM the
bootstrap downloads. From 0.17.0 a Windows build has no `bin/`: the
executables, the linker, the debugger and every DLL they load sit in the top
directory, next to `lib/` and `mingw/` (fly-lang/fly#365); its manifests give
each program one target per system (`fly-windows`, `fly-linux`, `fly-macos`),
each naming its program `fly` with `artifact`. From 0.16.0 the two tools are packages of their own inside
the repository - `tools/lsp` and `tools/registry`, each with its `Manifest.fly` -
built after the root into the same output directory: on `release/0.16.X` by the
same command run in each tool's directory, from 0.17.0 by the same
`fly build` at the root, the tools being the packages of the repository's
[workspace](#workspaces-workspace-fly). They link what the root built instead of compiling it again:
the standard library and, for `fly-lsp`, the compiler's front end, which the
root manifest also builds as a library (`lib/compiler`, a directory no build
reads unless it names it, and which a release leaves out). From 0.17.0
(fly-lang/fly#354) the compiler and the driver are packages of the workspace
too, `compiler/` and `driver/`, built after the root and before the tools: the
compiler is the dynamic library `fly_compiler`, linked with LLVM, built into
`lib/compiler` with its headers and copied where the programs load it (next to
`fly.exe` on Windows, `lib/` with the shared runtime on Linux and macOS); `fly` and
`fly-lsp` link it through `lib/compiler` and never name LLVM. A `-L` directory
that holds the standard library's archive is the toolchain's own `lib/`: none
of its dynamic libraries is linked by being there. The executables find `lib/` through `$ORIGIN/../lib`
(on Windows the DLLs sit next to them), so the result is a toolchain of its own. From 0.16 that is how Fly is built: stage 2
of the bootstrap is `fly build --profile dist --out-dir .fly/bootstrap/stage2` and stage 3
the compiler once more with the result, compared byte for byte; the CI checks at
every build (`test_fly_build`) that the stage-2 `fly` starts and compiles a
program with nothing on `PATH` or in the loader path and no option. Since 0.15.2 that `Manifest.fly` is
the only place the version is written: `fly --version` reads it through
`fly.meta.package`.

#### Workspaces: `Workspace.fly`

A project made of several packages - a library and the programs that link it,
say - lists them in a `Workspace.fly` next to its `Manifest.fly` (since
0.17.0, fly-lang/fly#297):

```fly
import fly.meta.*

class Workspace : fly.meta.Workspace {
    string[] packages = { "compiler", "driver", "tools/lsp", "tools/registry" }
}
```

`packages` are directories below the workspace, written with `/` (no `.`, `..`
or absolute path), each holding a `Manifest.fly`; a field the schema does not
have, a package written twice or a directory with no manifest is an error with
its place, as in a manifest. The workspace's own `Manifest.fly` is optional.

- **`fly build`** at the workspace builds its own package, then each package
  in the order written, from the package's directory, into **one output
  directory**: the workspace's `.fly/<profile>`, or the `--out-dir` given.
  `@out` names that directory in every package, so a package links what the
  ones before it built (`libDirs = { "@out/lib" }`); from 0.19.0 packages that
  do not depend on each other are built at the same time
  ([Parallel builds](#parallel-builds)). `--target` names a target
  of the workspace's own package and builds nothing else.
- **A package built in its own directory** (`fly build`, `fly run`, `fly test`)
  is still a package of its workspace - the nearest directory above it whose
  `Workspace.fly` lists it: it writes into the workspace's output directory, so
  it finds what the workspace built.
- **Versions**: a package that writes no `version` or `flyVersion` takes those
  of the workspace's `Manifest.fly` (its `fly.meta.package` reports them too).
  Fly's own tools write none: the root manifest is the one place the version
  of a release is written. From 0.22.0 `publisher` and `copyright` work the same
  way, and every [Windows program](#what-a-windows-program-says-0-22-0) of the
  workspace shows the workspace's `name` as its product. A workspace manifest that
  is not valid stops the build of each package, also of one that writes its own
  `version` and `flyVersion`, which was built before.
- **`fly test`** at the workspace runs its own suites (those of its packages
  left out), then each package's from the package's directory; **`fly clean`**
  cleans the workspace's `.fly/` and each package's.

```text
my-app/
  Workspace.fly            packages = { "apps/cli" }
  Manifest.fly             target `core`: lib = "static", dir = "lib"
  core/
  apps/cli/
    Manifest.fly           target `cli`: dir = "bin", libDirs = { "@out/lib" }; no version
    src/
  .fly/debug/              one output: lib/core.a (+ headers), bin/cli
```

### Dependencies

A `Dependency` is `new Dependency(name, version, registry, git, path)`. It
comes from one place, and the arguments say which:

```fly
Registry[] registries = {
    { name = "corp", url = "https://fly.corp.example" }
}

Dependency[] dependencies = {
    new Dependency("mylib", "^0.3"),                                         // the local registry
    new Dependency("billing", "2.4.1", "corp"),                              // the registry it names
    new Dependency("util", "v1.0.0", "", "https://github.com/acme/util"),    // a git tag
    new Dependency("local", "", "", "", "../local")                          // a directory
}
```

Naming more than one of a registry, a git repository and a path is an error.

Up to 0.22.0 a dependency had eight arguments: `tag`, `branch` and `rev` came
after `git`, and `path` was the eighth. A manifest written so is refused
(`a dependency is written 'new Dependency(name, version, ...)', from 1 to 5
strings`).

#### Registries

A dependency that names neither a git repository nor a path comes from a
**registry**.

- **`local`** is the [local registry](#the-local-registry) of the machine: the
  releases made on it with [`fly release`](#fly-release). It is the registry of
  a dependency when nothing names another (from 0.23.0), and no manifest may
  define a registry of that name.
- `registries` lists the others, each under a short name:
  `{ name = "corp", url = "https://..." }`. Each is a
  [`fly-registry`](#fly-registry-the-local-registry) that someone started on an
  address of a network.
- A dependency names its registry in its third argument; `registry`, a field
  of the manifest, names the one of every dependency that names none.

A dependency is looked for in its registry alone. One that `corp` does not have
is an error: it is never taken from a release of the same name made on the
machine, nor the other way round.

```text
Manifest.fly:7:9: error: registry 'corp' is not one of 'registries'
Manifest.fly:4:31: error: registry 'local' is the local registry of the machine: a manifest cannot define it
error: registry 'corp' has no version of 'mylib' that satisfies ^0.3
```

Every dependency of a build, also those of its dependencies, is fetched from the
registries of the project being built.

Up to 0.22.0 a manifest with a registry dependency had to name a default
`registry`, and `local` was a name like any other.

#### Git repositories (0.23.0)

A git dependency names **a tag**, in its version, and nothing else:

```fly
new Dependency("util", "v1.0.0", "", "https://github.com/acme/util")
```

- **Its version is the tag**: `v1.0.0` is `util 1.0.0`. The version written in
  the `Manifest.fly` of the repository is not looked at.
- The tag is written in full. An operator (`^1.0`), a branch and a commit are
  errors: `'main' is not a tag of '…': a git dependency names a tag`.
- A repository of this machine is named by its path (`../util`, `C:/src/util`)
  or a `file:` URL. A relative path is relative to the project.
- git is run directly, never through a shell, and only over `https`, `http`,
  `ssh`, `git` and `file`.

Git is a way to get a package while there is no server for it. A tag that was
moved is the same version with another content: `Lock.fly` no longer matches,
and the build says so (see [The lockfile](#the-lockfile)).

Up to 0.22.0 a git dependency could name a branch or a commit, and had the
version `0.0.0`.

#### Building with dependencies (0.16.0)

`fly build`, `fly run` and `fly test` build the dependencies of the project
before its targets, and give them to every compile: a source imports the
namespaces of a dependency as it imports those of the standard library.

```fly
// Manifest.fly
Dependency[] dependencies = { new Dependency("json", "^1.0") }
Target[] targets = { { name = "app", srcDirs = { "src" } } }
```

```fly
// src/main.fly
import json.parser

void main() {
    parser.parse("{}")
}
```

```text
$ fly build
  wrote Lock.fly
  dependency json 1.0.3
  fly json
  fly app
```

- **A dependency is a library.** Each package is built from its own manifest:
  its library targets (`lib = "static"`, `"dynamic"` or `"both"`), all of them,
  and none of its executables. A package with no library target stops the build:
  `error: dependency 'json' has no library target`.
- **With the profile of the project** (from 0.24.0): `fly build --profile fast`
  builds every dependency with the values `fast` has in the project, the
  built-in ones when the project declares no such profile. The profiles in a
  dependency's manifest count only when that package is built on its own.
  One field stays with the project: under `warningsAsErrors` a warning in a
  dependency is still printed as a warning, since the project cannot correct
  that code. Before 0.24.0 each dependency read the profile of that name in its
  own manifest, and without one got the built-in values of the name: `-O0`
  with debug info for any name but `release`, whatever the project asked for.
- **Under the project's output**: `.fly/<profile>/deps/<name>/` holds the
  headers and the archive of each dependency, per project and per profile.
  `fly clean` removes them.
- **In order**: a package is built after the ones it depends on, and is given
  their libraries. The dev-dependencies of the project take part in `fly test`
  alone; those of a dependency are never built.
- **Where a package is read from**: a path dependency where it is (a path is
  relative to the manifest that writes it), any other in the
  [local registry](#the-local-registry).
- **Incremental**: a dependency is built again when its sources change, and the
  targets of the project with it; with nothing changed everything is
  `up-to-date`.
- **A namespace belongs to one package** (from 0.19.0). Of the project and the
  packages it builds, one only declares a namespace; its name is free. Two that
  declare it stop the build before anything is compiled, and a dependency may
  not declare `fly` or a namespace below it, which are the Fly toolchain's:

  ```text
  error: namespace 'util' is declared by package 'json' and by package 'yaml'
    json: …/json/src/util.fly
    yaml: …/yaml/src/util.fly
  error: package 'json' declares namespace 'fly.str': 'fly.*' belongs to the Fly toolchain
    …/json/src/strx.fly
  ```

  The sources read are those the build compiles: every target of the project,
  the library targets of a dependency. A file with no `namespace` is not
  counted: the default namespace is the project's. Up to 0.18.x two packages
  could fill one namespace: a name both declared was a duplicate symbol at link,
  or one of the two was dropped without a word, and a dependency could add
  functions to `fly.str`.
- **Only direct dependencies are importable** (from 0.19.0). A package imports
  the standard library and the namespaces of the packages its own
  `Manifest.fly` lists. A package it reaches only through another one is built
  and linked, not importable: with `app` → `greet` → `hello`, `greet` imports
  `hello`, and `app` does so only once its manifest lists it:

  ```text
  src/main.fly:3:8: error: namespace 'hello' belongs to package 'hello', which is not a dependency of 'app': add it to the dependencies in Manifest.fly
  ```

  Up to 0.18.x every namespace of the graph was importable.
- **A function defined in the sources and in a dependency's header** (from
  0.19.0) is a second definition, reported at the source with a note at the
  header. Up to 0.18.x it compiled and failed at link.

Before 0.16.0 the build did not look at the dependencies: they were resolved
and nothing built them.

#### Versions and requirements (0.16.0)

A version is of one of two kinds:

| Kind | Form | Examples |
|---|---|---|
| **canonical** | numbers and dots alone | `1`, `1.2`, `1.2.3`, `1.2.3.4` (a leading `v` is dropped: `v1.2.3`) |
| **free** | anything else its author writes | `1.0.0-RC1`, `2026.11-beta`, `nightly` |

A canonical version has an order, number by number, a missing number counting
0: `1.2.3.4` is higher than `1.2.3`, which is `1.2.3.0`. A free version has
none: it is equal to the same text and to nothing else.

The version requirement of a registry dependency is:

| Requirement | Takes |
|---|---|
| `*`, or left out | the highest canonical version |
| `1.2.3` | that version |
| `^1.2.3` | the highest canonical version from 1.2.3 up to, not including, 2.0.0 (`^0.2.3`: below 0.3.0; `^0.0.3`: 0.0.3 alone; `^0.0`: below 0.1.0; `^0`: below 1.0.0) |
| `~1.2.3` | from 1.2.3 up to, not including, 1.3.0 |
| `>=1.0`, `>1.0`, `<=2.0`, `<2.0`, joined by `,` | the highest canonical version in the interval (`>=1.0,<2.0`) |
| `1.x`, `1.*` | the highest 1.something |
| `1.2.x`, `1.2.*` | the highest 1.2.something, below 1.3.0 |
| a free version, in full: `1.0.0-RC1`, `nightly` | that very version |

Up to 0.23.0 `1.2.x` took any version below 2.0.0, and `^0` and `^0.0` took 0.0.0
alone (fly-lang/fly#522). A version that `Lock.fly` holds and that such a range no
longer takes is chosen again by the next `fly build`.

**No operator selects a free version.** With `1.0.0-RC1`, `1.0.0`, `1.0.0.1`
and `nightly` in the registry:

```fly
new Dependency("json", "^1.0")         // 1.0.0.1: the highest compatible canonical one
new Dependency("json", "1.0.0-RC1")    // exactly 1.0.0-RC1
new Dependency("json", "nightly")      // exactly nightly
new Dependency("json", "^1.0.0-RC1")   // error: an operator on a version that is not numbers and dots
```

An operator works on the order of versions, and a free version has none: this
is how Cargo and pip treat pre-releases, extended to any free form.

**One version per package** (from 0.19.0, fly-lang/fly#417). The graph holds
one version of each package, and it must satisfy every requirement on it:

- from a registry, the version `Lock.fly` holds while it is within every range
  (from 0.23.0), else the highest the registry has within them (`^1.0` and
  `~1.1` give 1.1.x);
- from git tags, the highest tag asked for, when every other tag reaches it
  within its major: `v1.0.0` and `v1.2.0` give `v1.2.0`, `v1.0.0` and `v2.0.0`
  are a conflict;
- a free version (`nightly`, `1.0.0-RC1`) agrees only with itself.

The version chosen decides what a package requires in its turn, so the graph is
read again with the manifests of the chosen versions until no choice changes.
When no version satisfies everyone, the build
stops before anything is built, naming each requirement and who asks for it:

```text
error: no version of 'json' satisfies every requirement:
  app  requires ^2.0
  yaml requires ^1.0  (yaml 1.3.0)
```

Two major versions never coexist in one program: a namespace means one thing.
An author who publishes a new major side by side gives it a new package and
namespace (`json2`). Up to 0.18.x each requirement was resolved alone and the
first one fetched won: `yaml` could be built against a `json` it never asked
for.

### Building for another platform (0.24.0)

`fly build --platform <platform>` builds the project for another machine, named
like the release archives: `linux-x86_64`, `linux-aarch64` or `win-x64` from any
machine Fly runs on, and `macos-arm64` from a Mac. The platform of the machine
itself is a plain build. Nothing has to be installed beyond Fly:

```text
> fly build --platform linux-aarch64
Downloading Fly 0.24.0 for linux-aarch64 ...
Checked the SHA-256 and the attestation.
Fly 0.24.0 for linux-aarch64 is in C:\Users\me\.flylang\platforms\0.24.0\linux-aarch64.
  fly hello
> dir .fly\linux-aarch64\debug
hello
```

What the link needs from the other platform comes from its release, downloaded
the first time and checked against the release's `SHA256SUMS` (and its
attestation, with a signed-in `gh`) like an install, into
`~/.flylang/platforms/<version>/<platform>/` (`FLYLANG_HOME` names another
directory):

- **Fly's runtime and standard library** for that platform, with its compiler-rt
  builtins: the `lib/` of the release archive of the same version for that
  platform.
- **The system files of the link.** For Windows, the mingw/UCRT files the
  Windows release carries in its `mingw/`. For Linux, the files of the C library
  (glibc: start files, `libc`, `libm`, the loader) and OpenSSL's `libssl` and
  `libcrypto` for `--tls`, without headers: a separate download of a few MB,
  `fly-<version>-sysroot-<platform>.tar.gz`, unpacked into the platform's
  `sysroot/`. They come from the Ubuntu the release is built on, so a program
  needs that glibc or a later one, as a program built there; their licenses and
  the address of their sources are in `sysroot/licenses/`.

`--platform-dir <dir>` names a release directory instead: for a machine without
network, or a version of Fly that was never released; a Linux platform's C
library is then its `sysroot/`, or on Linux the system's cross package
(`libc6-dev-arm64-cross`, `libc6-dev-amd64-cross` on Debian and Ubuntu).
`--sysroot <dir>` names another root for the C library of a Linux platform, such
as a copy of the target machine's own disk.

The linker is Fly's own: the release of macOS, which ships it as `ld64.lld`, runs
the same program for an ELF or a Windows link.

A program for macOS is built on a Mac only: the SDK of macOS, whose files the
link reads, may be used on a Mac only, so Fly neither ships it nor reads one on
another system.

A program for another platform is built, never run: `fly run` and `fly test`
refuse `--platform`. Copy the program to its platform to run it.

The output goes to `.fly/<platform>/<profile>` (or `--out-dir`), the
dependencies included, so it never mixes with the build for the machine itself.
The `fly uninstall` of a version removes the platforms downloaded for it.


Run from the directory holding the manifest.

| Command | Meaning |
|---|---|
| `fly init [--name N] [--version V]` | scaffold `Manifest.fly` + `src/main.fly` |
| `fly build [--target N] [--out-dir D] [--keep-objects] [--coverage] [--lto \| --no-lto] [-j N] [--platform P [--platform-dir R] [--sysroot S]]` | build every target, or one (a name no target has is an error); from 0.24.0 `--lto` builds as a profile with `lto = true` does, and from 0.25.0 `--no-lto` as one with `lto = false`, as they do for `fly run` and `fly test` ([A program optimized with its libraries](#a-program-optimized-with-its-libraries)); `--out-dir` writes the output to `D` instead of `.fly/<profile>`, `--keep-objects` leaves the object (`<name>.o`) of each executable and, from 0.17.0, of each dynamic library next to it. From 0.19.0 `-j N` (or `--jobs N`) is how many compiler runs go at once, by default one per processor, at most 64 ([Parallel builds](#parallel-builds)). From 0.24.0 `--coverage` builds programs that mark what they run, into `.fly/coverage/<profile>` ([Testing](@/docs/0.25.0/Fly-Testing.md#coverage-coverage)). From 0.24.0 `--platform P` builds for another platform, `linux-x86_64`, `linux-aarch64`, `win-x64` or (on a Mac) `macos-arm64`, into `.fly/<P>/<profile>` ([Building for another platform](#building-for-another-platform-0-24-0)) |
| `fly run [--bin N]` | build, then run the (named) executable target. It takes no other argument: `fly run a b` is an error (up to 0.15.x `a` and `b` were dropped) |
| `fly test [--target N] [--out-dir D] [--coverage] [--fuzz [--fuzz-time S]]` | build and run the project's suites (the `*Suite.fly` files), each on its own, into `.fly/test/<its path below the project>`; a `*Suite.fly` that declares no `suite` is left out, with a `skip` line. A case with an `expect` runs in a process of its own ([Testing](@/docs/0.25.0/Fly-Testing.md)). A suite is compiled like the package's program: with the `linkLibs`, `libDirs`, `flags` and `rpaths` of its first executable target built on this system, or of target `N`, `@out` being the output of the package's builds - `D` when given, the suites then going to `D/test/<package name>` (since 0.17.0, fly-lang/fly#297; before, a suite got no setting of a target). From 0.24.0 `--coverage` reports the lines and the functions of the project the suites run, and writes `.fly/coverage/lcov.info` (with `--out-dir D`, `D/test/<package name>/lcov.info`); in a workspace, one report for each package ([Testing](@/docs/0.25.0/Fly-Testing.md#coverage-coverage)). From 0.24.0 `--fuzz` fuzzes the fuzz methods of the suites (a method `…Fuzz(const string data)`), `S` seconds each (60 by default), builds them into `.fly/fuzz-build/test`, keeps its inputs in `.fly/fuzz` and saves the input of a finding next to the suite, in `fuzz/<suite>/<method>/`, which a plain `fly test` runs again ([Testing](@/docs/0.25.0/Fly-Testing.md#fuzzing-fuzz)) |
| `fly clean [--profile P]` | remove `.fly/`, or `.fly/P` alone; `Lock.fly` stays. In a workspace, each package's too |
| `fly verify` | check every package `Lock.fly` holds against the files it has now (from 0.23.0; see [The lockfile](#the-lockfile)) |
| `fly release [--override]` | make a release of the project in the local registry (from 0.23.0; see [`fly release`](#fly-release)) |
| `fly registry start [<address>:<port>]`, `stop`, `list [<name>]`, `clean [<name> <version>]` | the local registry of the machine, in any directory (from 0.23.0; see [The local registry](#the-local-registry)) |
| `fly why <name>` | explain why a package is in the graph |
| `fly version` | the toolchain version |
| `fly fmt [--check] <path>...` | lay out the `.fly` files under each path in the house style (from 0.14.9; see below) |
| `fly doc [--out-dir <dir>] [<path>...]` | write the documentation of the project, or of the paths given, as Markdown files (from 0.24.0; see [`fly doc`](#fly-doc)) |
| `fly upgrade`, `fly versions`, `fly use <version>`, `fly uninstall <version> \| --all` | the versions of Fly itself, in any directory (from 0.22.0; see [The versions of Fly](#the-versions-of-fly)) |

No command changes a `Manifest.fly` that is already there: dependencies are
written and deleted in it by hand, and the next `fly build` brings `Lock.fly`
in step with them. Up to
0.21.0 `fly add` and `fly remove` rewrote the whole file, and lost its comments;
0.22.0 removes them (fly-lang/fly#499). `fly fmt` lays the file out, only when it
is among the paths given.

Shared flags: `--release` (or `--profile <name>`) selects the profile of
`build`, `run`, `test` and `clean`, and `--force` bypasses the incremental cache
of `build`, `run` and `test`. From 0.23.0 `build`, `run` and `test` also take
`--update`, which takes the newest versions the manifest allows, and
`--refresh`, which downloads again the versions the project has
([The lockfile](#the-lockfile)).

`fly lock` is gone from 0.23.0: `fly build` writes `Lock.fly`, and
`fly build --update` takes the new versions. The command says so and exits 1.

#### Parallel builds

From 0.19.0 `fly build` runs the targets that do not depend on each other at
the same time, those of every package of a workspace together, each compiler
run as a process of its own. `-j N` (or `--jobs N`) sets how many runs go at
once; the default is one per processor this process may use, and `-j 1` builds
one target after the other as up to 0.18.x. The compiler's own `-j`/`--jobs`
(LLVM's parallelism) is another option and is not passed on.

No target declares its dependencies: the order comes from the output
directories. A target waits for every target listed before it that

- writes a directory it reads: an `@out` directory in its `libDirs` or `flags`,
  or the directory an `@out` file of its `copy` comes from;
- reads, the same way, the directory it writes.

A target writes its `dir` (the output directory when it has none). The
directories are compared as they are: `@out/lib` in `libDirs` does not wait for
a target that writes `lib/plugins`, while a `copy` of a whole `@out` directory
waits for whatever writes below it. Two targets that write the same directory
and read nothing of each other run together:

```fly
Target[] targets = {
    { name = "alpha", lib = "static", artifact = "alpha", dir = "lib", srcDirs = { "a" } },
    { name = "beta", lib = "static", artifact = "beta", dir = "lib", srcDirs = { "b" } },
    { name = "app", srcDirs = { "app" }, libDirs = { "@out/lib" } }
}
```

`alpha` and `beta` start together; `app` reads `lib/`, so it starts when both
are built.

What each target prints - its `fly`, `copy`, `up-to-date` or `skipped` line,
then the compiler's messages - comes out as one block, in the order the targets
are listed, whatever ran at the same time: the output is the same at every run.
When a target fails, the ones that read its output are skipped, with a line
naming it, and the others are still built; the exit code is 1:

```
  fly alpha
  fly beta
b/beta.fly:4:5: error: cannot find 'retrn' in this scope
    retrn 2
    ^~~~~
  skipped app (needs beta)
```

Up to 0.18.x a package of a workspace that failed stopped the build at that
package; a target after a failed one was built against whatever was there.

Each command takes exactly the options listed for it, the value after the
option or after `=` (`--profile release`, `--profile=release`); `fly <command>
--help` prints them. From 0.16.0 anything else is an error with exit 1 and the
command's usage: an unknown option (`fly build --relase` used to build the
debug profile), an option without its value, a value option given twice,
`--release` with `--profile`, an argument too many. The command comes first:
`fly -v build` is an error.

> The table is the complete set. `update`, `vendor`, `search`,
> `publish`, `workspace`, `deploy`, `cache` and `doctor` are **not implemented**
> in the self-hosted driver: `fly` rejects them as an unknown argument and exits
> 1, rather than pretending to do something.

### The versions of Fly

`fly upgrade`, `fly use` and `fly uninstall` stop the local registry first (from 0.23.0):
it is a program of the release that goes. The install script does the same when it is run by
itself. The next command that needs the registry starts it again.

From 0.22.0, a Fly that [the installer](https://flylang.org/install) put in `~/.flylang` manages
its own versions. The commands need no project:

| Command | Meaning |
|---|---|
| `fly upgrade` | install the latest release and make it the current version; the one before stays. It never goes back to an older version, and leaves `PATH` alone |
| `fly versions` | list the installed versions, the current one marked with `*` |
| `fly use <version>` | make an installed version the current one, without a download |
| `fly uninstall <version>` | remove one version; the current one is refused, and on Windows one whose programs are running |
| `fly uninstall --all` | remove every version and the `PATH` entry; the local registry stays |

```text
$ fly versions
  0.21.0
* 0.22.0 (current)
```

They run the install script the release ships (`lib/install.sh`, `lib\install.ps1`), so an
upgrade makes the same checks as an install. An archive whose checksum or attestation is wrong
is not installed, and the version in use goes on working. A `fly` the installer did not
install says so, changes nothing and exits with 1.

Versions before 0.22.0 do not have these commands. After `fly use 0.21.0`, run the install
command again to change version: it finds the ones already installed.

`fly remove` is another command: it drops a dependency of the project.

### `fly fmt`

`fly fmt` rewrites the layout of Fly sources and nothing else. It needs no
manifest: give it files or directories (every `.fly` below a directory; never a
`.fly.h`).

- Every statement of a block starts on a line of its own and the closing `}`
  stands alone, so one-line bodies are expanded, one level deeper than the line
  of the block's `{`. An empty body (`{}`, an extern) is left as it is.
- A parameter list on a line longer than 120 columns is broken after a comma,
  continuation indented 8 more; when two lines are not enough, one parameter per
  line.
- A `switch` is laid out like a block (from 0.16.0): each `case`/`default`
  label on a line of its own, one level deeper than the `switch`, its
  statements one level deeper still. A label whose body opens with a block on
  its own line (`case 1: {`) keeps it there.
- The comment that ends a one-line block (`if c { a }  // why`) moves to the
  end of the `{` line when the block is expanded. The comment after the `}` of
  a block that already spans lines stays where it is (up to 0.15.x it was
  moved to the `{` line too).
- No trailing whitespace, never two blank lines in a row, exactly one final
  newline. A file keeps its line endings (LF or CRLF).

```fly
switch x { case 1: a() default: b() }
```

becomes

```fly
switch x {
    case 1:
        a()
    default:
        b()
}
```

Statement boundaries come from the parser, never from guessing: Fly needs no
separator between two statements, so only the grammar can split `a()  b = 1`. A
file that does not parse is left untouched, its errors are printed with the
file's name (`bad.fly:1:12: error: …`), and the exit code is 2. `--check` writes
nothing: it lists the files that would change and exits 1 if there is any.

A path that does not exist, or a file that is not a `.fly` source, is an error
with exit 2 (from 0.16.0; up to 0.15.x it succeeded with `0 file(s)
reformatted`). Below a directory, `fly fmt` never enters one whose name starts
with a dot — `.fly/` holds what builds write, generated sources among them —
like every source walk of Fly.

Long calls, long conditions and long string literals are not broken: where to
break them is a judgement call.

### `fly doc`

`fly doc` (from 0.24.0) writes the documentation of Fly sources as Markdown: what
they declare `public`, each declaration with its signature and the comment above
it ([documentation comments](@/docs/0.25.0/Fly-Language-Reference.md#documentation-comments)).

```fly
// src/shop.fly

// Sells things.
namespace shop

// The price of `n` pieces, in cents. From 10 pieces on, each costs 10% less.
public long price(const int n, const long each) {
```

```
$ fly doc
doc: 1 file(s) written to .fly/doc, 0 declaration(s) without a comment
```

There is one file for each namespace, `.fly/doc/shop.md`:

````markdown
## shop

Sells things.

### `price`

```fly
public long price(const int n, const long each)
```

The price of `n` pieces, in cents. From 10 pieces on, each costs 10% less.
````

With no path it reads the sources of the project's targets, and, in a workspace,
those of every package. With paths it reads those files, and every `.fly` file
below those directories; then no `Manifest.fly` is needed. `--out-dir` names
another directory for the files.

The declarations keep the order of the source. Under a type come its fields or
constants, as a list, then its constructors and methods; overloads that follow
each other share a heading. A file with no `namespace` has no page: nothing
outside the program can use what it declares.

A public declaration with no comment is on the page with its signature alone, and
a warning names it. The exit code stays 0:

```
src/shop.fly:9:13: warning: 'discount' is public and has no comment
```

The text is copied as it is. An example in a comment is text too: `fly doc` does
not compile it.

### The lockfile

`Lock.fly` is what makes a build tomorrow use the packages of today. Like the
manifest it is Fly source (a class extending `fly.meta.Lockfile`), read back
with the same parser. It is machine-generated: commit it, do not edit it.

```fly
class Lockfile : fly.meta.Lockfile {
  string format = "2"
  string flyVersion = "0.23.0"
  LockedPackage[] packages = {
    new LockedPackage("json", "1.2.0", "sha256:9f2c…"),
    new LockedPackage("util", "1.0.0", "sha256:41ab…")
  }
}
```

Each package is locked by **its name, its version and the checksum of its
files**, a line each. Where it comes from is in the manifest that asks for it:
a package that moves from a git repository to a registry keeps its lock, and
the checksum says it is the same package. The dev-dependencies are locked too.
A path dependency has no checksum: it is the directory it names.

**`fly build` writes it** (and `fly run`, `fly test`): there is no command for
it alone.

| | What the build does |
|---|---|
| no `Lock.fly` | chooses a version of every package and writes it |
| `Lock.fly` is there | follows it: no package takes a newer version by itself |
| the manifest has gained a dependency | adds that one, and leaves the others where they are |
| the manifest has lost a dependency | takes it out |
| `--update` | chooses every version anew: the highest the manifest allows |
| `--refresh` | downloads every package again, at the version it has |

The file is written only when what it holds changes, with a line for each
package that did:

```text
$ fly build --update
  updated json 1.2.0 -> 1.3.0
  wrote Lock.fly
```

**The checksum** covers the files of the package as they are unpacked: the path
of each and the SHA-256 of its bytes. It is the same on every system, whatever
the package came from. It is worked out again from the files at every build, so
a file changed on the disk later shows too. A package that is not the one that
was locked stops the build:

```text
$ fly build
error: 'util' 1.0.0 is not the package Lock.fly holds:
    Lock.fly  sha256:41ab…
    registry  sha256:7c03…
  'fly build --refresh' downloads it again and takes it as it is now
```

`--refresh` is for a version its author may replace (a git tag that was moved,
a release made again with `fly release --override`): it downloads the same
version again, takes its checksum as it is now and says which packages changed
(`refreshed util 1.0.0`). It chooses no new version, and never touches a
release made on the machine.

**`fly verify`** checks every package of the project at once, without
downloading or writing anything:

```text
$ fly verify
  ok         json 1.2.0
  CHANGED    util 1.0.0
      Lock.fly  sha256:41ab…
      registry  sha256:7c03…
error: 1 package is not what Lock.fly holds ('fly build --refresh' downloads them again)
```

A `Lock.fly` written by a release up to 0.22.0 stops the build:
`fly build --update` writes it again.

Up to 0.22.0 `fly lock` wrote the file, a build wrote it again whenever the
manifest changed, each package recorded its source and its commit, and the
checksum was of the `Manifest.fly` of the package alone, and was not compared.

### Where Fly writes

Everything `fly build`, `fly run` and `fly test` write for a
project goes into **one directory, `.fly/`**, next to `Manifest.fly` — the one
directory a project's `.gitignore` needs (`.fly/`). The one exception is
`Lock.fly`, which stays next to the manifest because it is committed: it is
what makes a build tomorrow use the versions of today.

```text
my-project/
  Manifest.fly
  Lock.fly                 written by fly build; committed
  src/
  .fly/                    everything else; ignore it
    debug/                 the output of a profile (--profile, --release → release/)
      app                  an executable target (app.exe on Windows)
      lib/  bin/           a target's `dir`
      deps/json/           the dependencies, built as libraries
      .state/              the build's own state: fingerprints, staged files, generated sources
    release/
    test/                  fly test: one executable per suite, by its path
      x/FooSuite
      .state/
    coverage/              --coverage: the same directories again, for the builds that mark what they run
      debug/  test/
      data/                the marks
      lcov.info            the report of fly test --coverage
    fuzz/                  fly test --fuzz: the inputs kept, one directory per suite and method
    fuzz-build/test/       fly test --fuzz: the suites built for the fuzzer
~/.flylang/                shared by every project of the user; FLYLANG_HOME moves it
  registry/                the local registry: releases made here, packages downloaded
  versions/  current       Fly itself, when the installer put it there
```

- **`--out-dir D`** writes a build's output to `D` instead of `.fly/<profile>`,
  anywhere — the project's own directory included; its state goes to
  `D/.state`.
- **`fly clean`** removes `.fly/` (`fly clean --profile P`: `.fly/P` alone).
  `Lock.fly` and the shared `~/.flylang` stay.
- **The source walk** never enters a directory whose name starts with a dot —
  so neither `.fly/` nor a `.state/` below an `--out-dir`. The fingerprint of a
  build reads the same sources.

Before 0.16.0 the output went to `target/<profile>` and `target/test`, and a
build's state to `<output>/.fly`. A `target/` left by an older Fly is no longer
written nor read.

### Build layout and incremental builds

Output goes to `.fly/<profile>` (plus `/<triple>` when cross-compiling), and
`.fly/test` for test binaries.

`fly test` names each suite by the path of its file below the project, without
`.fly`, and `.fly/test` mirrors the project's directories: `x/FooSuite.fly`
builds `.fly/test/x/FooSuite` (`FooSuite.exe` on Windows), a suite file next
to the manifest builds `.fly/test/<name>`. The result lines carry the same
name:

```text
  up-to-date x/FooSuite
  PASS  x/FooSuite
  PASS  y/FooSuite
```

A file whose name ends in `Suite.fly` but that declares no `suite` is not
built nor run (from 0.16.0):

```text
  skip  src/HelperSuite (no suite)
```

Up to 0.15.x it was built as the program it is, run, and reported `PASS` when
it exited with 0.

So two suite files with one name in two directories each keep their own
executable and their own fingerprint (from 0.16.0; up to 0.15.x every suite was
named by its file name alone, and two such suites replaced each other's
executable and were compiled again at every run).

Each suite is a build of its own: its file is the only entry, so its
executable holds, and runs, that suite alone. What the suite imports is looked
for in the whole project, from the manifest's directory down — a suite in
`tests/` imports the namespaces of `src/` — and no other suite's file is read.
A suite needs no `namespace`: it sees what it imports, and a suite file
without one does not bring in the project's other files with no namespace. So
a suite builds and runs the same whatever suites lie next to it or below it.
(From 0.16.0. Up to 0.15.x a suite was compiled with its own directory as the
source directory and every suite file below it: its executable also ran its
neighbours and the suites of the directories below, it could not import a
namespace from a directory beside its own, and a suite above two suite files
of one name did not compile.)

Each target, and each suite of `fly test`, gets a **fingerprint** under
`<outdir>/.state/<key>.fp` (`.fly/test/.state/x/FooSuite.fp` for a suite): a hash of
its sources (every source root, staged files and the package module included;
for a suite, every source of the project),
its flags, the package's name and version, the lockfile, the compiler's own
identity (its version, size and modification time) and, from 0.16.0, the files of
its `libDirs` (fly-lang/fly#310): each file there (archives, libraries, headers) with its size and
modification time, as the build left them. A library
rebuilt since — by another target of the manifest, built alone with `--target` —
links the target again; a file that appeared later does not, and neither does what
the manifest's `copy` targets put there. Up to 0.15.x only the directory names
counted, and the target kept the old library. The sources count by their content
hash. A target whose fingerprint is unchanged is skipped;
`--force` rebuilds regardless. Because debug and release have separate output
directories, their fingerprints cannot collide.

### The local registry

From 0.23.0 the Fly code of a machine is in one place, as `~/.m2` is for Maven:
**the local registry**, `~/.flylang/registry` (`%USERPROFILE%\.flylang\registry`
on Windows). It holds the releases made on the machine and every package that
was downloaded, direct dependency or not. `FLYLANG_HOME` names another
directory in place of `~/.flylang`; the registry is always inside it, and no
variable names the registry alone.

- **One package per name and version**, whatever its origin. The same name and
  version with another content is an error: to have two side by side, one of
  them takes another version.
- **One program writes it**: [`fly-registry`](#fly-registry-the-local-registry).
  `fly` downloads nothing and writes nothing there: it asks `fly-registry`, so
  two builds that need the same package never overlap. A package is in the
  registry only once it is whole: a download that fails leaves nothing.
- **`fly` starts it by itself**, on `127.0.0.1` and a free port, when a command
  needs it and it is not running. It then stops after ten minutes with no
  request. A project whose dependencies are all directories does not need it.

| Command | Meaning |
|---|---|
| `fly registry start` | start it, to run until it is stopped, and print the address of its page |
| `fly registry start 0.0.0.0:4567` | the same on that address and port: the only way to open it to a network |
| `fly registry stop` | stop it |
| `fly registry list` | the packages and their versions, the releases made here told from what was downloaded |
| `fly registry list <name>` | the details of a package: where each version came from, its commit, its checksum |
| `fly registry clean` | remove everything that was downloaded |
| `fly registry clean <name> <version>` | remove that one |

```text
$ fly registry list
json   1.2.0         downloaded
mylib  0.3.0         released here
$ fly registry list json
json  1.2.0         downloaded
    repository   https://github.com/acme/json (git)
    head         492e83919cdd371d3b162d6ddd9e525e9cf11b4c
    hash         sha256:9f2c…
```

Cleaning never removes a release made on the machine: asked for by name it is
an error, and `fly release --override` makes it again.

Up to 0.22.0 the packages downloaded were in `~/.flylang/cache`, which every
`fly` wrote by itself, and a `fly-registry` kept its packages elsewhere.
Neither is read, moved or deleted: the registry starts empty, and the old
directories can be removed by hand. `FLYLANG_CACHE` and `FLY_HOME` are read no
more.

### `fly release`

From 0.23.0, `fly release` makes a release of the project, with the name and
the version of its `Manifest.fly`, in the local registry. The other projects
of the machine can use it at once:

```text
mylib$ fly release
released mylib 0.3.0 in the local registry
```

```fly
// another project
Dependency[] dependencies = { new Dependency("mylib", "^0.3") }
```

**What a release holds.** `Manifest.fly`, `Lock.fly` when the project has one,
and `src/`: sources alone, the tests among them, and no built program, so one
release serves every system.

```text
mylib/
  Manifest.fly
  Lock.fly
  src/
    main/    the code
    test/    the tests
```

A project that keeps its files elsewhere says in its manifest what a release
holds, directories and files of the project; `Manifest.fly` and `Lock.fly` are
always in it:

```fly
string[] release = { "lib", "gen", "docs/guide.md" }
```

A path that leaves the project (`../other`), or that the project does not
have, stops the release. Nothing about the layout is asked of a project to
build it.

**What stops a release**, with nothing written: the project does not build, a
test fails, or a dependency is a directory of this machine, which another
machine does not have. Changes that are not committed in git give a warning.

**A version is released once.** A second `fly release` of the same version is
an error; `fly release --override` replaces it, with a warning. A project that
had locked the earlier content then stops, and `fly build --refresh` takes the
new one.

`fly release` is not `fly build --release`, which builds with the release
profile.

---

## Companion binaries

The toolchain ships three more executables next to `fly`, built or bundled by
the same pipeline and covered by the same test suites: `fly-lsp` and
`fly-registry` are Fly packages of the repository (`tools/lsp`,
`tools/registry`), compiled by the self-hosted compiler; `lldb` (with
`lldb-dap`) comes from the project's own LLVM build.

### `fly-lsp` — the language server

Speaks the Language Server Protocol over **stdio**. Point
your editor's Fly client at the binary:

```sh
<install>/bin/fly-lsp
```

From 0.17.0 it takes `--lib-dir <dir>`: the `lib/`
of a Fly installation, read only when `fly-lsp` finds none of its own
(`<exe>/lib`, then `<exe>/../lib`, fly-lang/fly#365); the VS Code extension
passes its `fly.libPath` setting there. On Windows it is then
`<install>\fly-lsp.exe`, in the installation's top directory.

From 0.21.0 `--help` (`-h`) prints the options, and `--stdio` and
`--clientProcessId=<n>`, which editors add by themselves, are accepted and not
used. An option it does not know, a missing value or a stray argument stops it
with exit code 1.

Diagnostics come from the real compiler pipeline — the same parser and semantic
analysis `fly` itself runs — so what the editor underlines is what the build
will report.

| Capability | Method |
|---|---|
| Diagnostics | `textDocument/publishDiagnostics` (on open and save) |
| Go to definition | `textDocument/definition` |
| Go to type definition | `textDocument/typeDefinition` |
| Go to implementation | `textDocument/implementation` |
| Hover | `textDocument/hover` |
| References | `textDocument/references` |
| Highlight | `textDocument/documentHighlight` |
| Document outline | `textDocument/documentSymbol` |
| Folding | `textDocument/foldingRange` |
| Completion | `textDocument/completion` |
| Signature help | `textDocument/signatureHelp` |
| Semantic tokens | `textDocument/semanticTokens/full` |
| Inlay hints | `textDocument/inlayHint` |
| Workspace symbols | `workspace/symbol` |

Method calls resolve through the receiver's static type, so `p.getX()`, `p.x`,
`this.x` and static access all navigate — including members inherited from a
base class.

From 0.16.0:

- **Positions in UTF-16.** LSP counts a line's characters in UTF-16 units, the
  compiler in bytes. The server converts every column in both directions, so a
  position after an accented letter or an emoji lands where the editor shows it.
- **Completion.**
  - After `name.` it offers the members of the class of `name`, and of a chain
    of fields such as `this.cg.`. Visibility follows the compiler's rules: a
    `private` member from its own class only, a `protected` one from that class
    and its subclasses. After a namespace prefix (`str.`) it offers the names of
    the namespace.
  - Elsewhere it offers the names in scope, then the keywords that start a
    statement (in a function body) or a declaration (outside one).
  - The text before the cursor is read from the editor, so it does not need to be
    saved.
- **Hover** shows a declaration's modifiers, as in `public static int f(const int n)`,
  `(field) protected int x` or `(param) const int n`. The slot the compiler adds
  for a function's result is not shown.
- **Implementation:**
  - of a class or an interface: the classes derived from it;
  - of a method: its own body and the overrides;
  - of anything else: its declaration.
- **References** honour `includeDeclaration`: the declaration is listed once,
  only when asked for. The object of a `delete` is one of the uses of its name.
  A name in a field initializer navigates like any other.
- **Errors and lifecycle:**
  - A request whose analysis fails (a half-typed file that trips the compiler)
    is answered with error `-32603`, and the server keeps running.
  - A body that is not JSON is answered with `-32700`.
  - After `shutdown`, every request gets `-32600`.
  - The process exits 0 after `shutdown` + `exit`, and 1 on an `exit` without
    a `shutdown`.
  - The `Content-Length` header is read whatever its case.

A file is compiled with the **project** it belongs to: the directory of the
nearest `Manifest.fly` above it, else the workspace folder the editor
announced, else the file's own directory. From 0.16.0, under a manifest, the
server compiles a file with what the toolchain would be given to build it —
the files with no `namespace` being one namespace, read together, a single root
for every file made each program of a tree meet the `main` of all the others:

| The file | Is compiled with |
|---|---|
| is under a source directory of one of the manifest's targets (`srcDirs`, the directory of its `files` or of its `path`) | the project; its default namespace is taken from that target's directories alone |
| declares a `suite` | the project, on its own and in test mode, as `fly test` builds a suite: it reads what it imports and never another suite's file |
| any other file — an example, a probe | the directory of its program: the nearest directory, from the file's own up to the project's, that holds a file declaring `main()`; when none does, the file's own directory |

The project's `Manifest.fly` itself is read, not compiled: opened in the editor
it is checked as `fly build` reads it — its syntax, and its fields against the
[schema](#a-manifest-is-checked-against-the-schema-0-16-0) — and a valid
manifest reports nothing (before 0.16.0 the server analysed it as a source, and
a manifest was reported as errors).

A manifest that names no target says nothing about where the sources are: every
file below it is compiled with the project. The answer depends on the files
alone, never on which one was opened first. From 0.16.0 the server also reads the
library directories the project's manifest gives its targets (`libDirs`), as a
build passes them with `-L`: a relative entry is taken from the manifest's
directory; `@out/…` and `@fly/…` are looked for in the toolchain `fly-lsp` runs
from, since the output directory of a build is known to the build alone (which
is where the tools of the Fly repository find the compiler library they link).

**Current limits**, stated rather than hidden:

- The server compiles from **disk**: unsaved edits are analysed only after a
  save. Only completion reads the editor's text.
- A receiver that is itself a call (`f().m()`) is not typed.
- An overloaded name resolves to the first declaration.
- References and highlights cover the **open file**, and match a name rather
  than a declaration: an `n` of another function is listed with the uses of
  this `n`.

### `fly-registry` — the local registry

The program that serves [the local registry](#the-local-registry) of a
machine. `fly` starts and stops it (`fly registry start`, `fly registry stop`),
and starts it by itself when a build needs it: it is seldom run by hand.

```sh
fly-registry [<address>:<port>] [--idle <seconds>]
```

| Argument | Default | Meaning |
|---|---|---|
| `<address>:<port>` | `127.0.0.1`, a free port | where it listens. An address of the network is the only way to open it |
| `--idle <seconds>` | `0` | stop after that time with no request; `0` for never |
| `--help`, `-h` | | print the options and exit |

It serves the registry of the directory of Fly: `registry` in `FLYLANG_HOME`,
else in `~/.flylang`. An argument it cannot read stops it with exit code 1
before it listens.

**One at a time.** One `fly-registry` serves a registry. It writes its address
in the file `server` of the registry, where every `fly` finds it; a second one
started on the same registry says so and ends. Two directories of Fly have two
registries, which can run at once.

**For `fly`, on this machine.** What `fly` asks (download a package, make a
release, clean) carries a token that `fly-registry` writes next to its address,
readable by the user alone: a page open in a browser can reach `127.0.0.1`
too, and must not be able to make the registry download.

**A page, to read only.** Its address shows what the registry holds, as
`fly registry list` does. Nothing on the page changes the registry, and it runs
no script.

**For another machine, to read only.** A `fly-registry` started on an address
of a network serves the releases made on its machine, and those alone, to the
projects that name it among their `registries`:

| Endpoint | Meaning |
|---|---|
| `GET /packages/{name}` | JSON array of the released versions, in their order: `1.0.2` before `1.0.10`, the [free](#dependencies) ones such as `nightly` last |
| `GET /packages/{name}/{version}` | the checksum of the release and the paths of its files |
| `GET /packages/{name}/{version}/files/{path}` | one file |

Nothing can be written through them. Whoever downloads a release works out the
checksum of its files again and compares it with the one it was told.

A name is made of ASCII letters, digits, `-`, `_` and `.`, 64 at most, with a
letter or a digit at both ends (a version may have `+` too); a name Windows
keeps for a device (`nul`, `com1`) is refused, and so is `Foo` when there is a
`foo`: the two are one directory on Windows and macOS.

Up to 0.22.0 `fly-registry` was a server with upload rules: `--storage`,
`--host`, `--port`, `--token`, `--max-upload`, `--once`, and the `/v1` routes,
with packages published as archives. None of it is kept. A server for many
people, with users and permissions, is a project of its own.

### `lldb` — the debugger

The LLDB driver from the project's own LLVM build, shipped under its original
name next to `fly` — fully **self-contained**: no Python, no libedit, no
curses, no system LLDB. On Windows `liblldb.dll` sits beside it (from
0.17.0, all of them in the installation's top directory:
`<install>\lldb.exe`, fly-lang/fly#365); on Linux `liblldb` lives in `lib/` and
`lldb-server` (which lldb launches local processes through) in `bin/`.

```sh
<install>/bin/lldb ./myprog
```

Batch mode drives the built-in command interpreter — scripting is via `-o`
commands (Python scripting is intentionally off):

```sh
lldb -b -o 'breakpoint set -f main.fly -l 3' -o run -o bt -o continue -- ./myprog
```

**What the debug information covers**, from 0.14.8. A program compiled with
`--debug-symbols` describes every function and method body, its file and the
line of each statement, plus its parameters, its local variables and `this`.
That gives breakpoints by `file.fly:line` or by function name, backtraces with
file, line and argument values, `next`/`step`, and `frame variable`:

| Fly type | Shown as |
|---|---|
| `bool`, integers, `float`, `double` | their value (`long` reads as `long long`: the info is tagged as C) |
| `pointer` | an address |
| `string` | `(data = "…", size = n)` |
| arrays | `(data = 0x…, len = n)` |
| enums | the entry index |
| classes and structs | a pointer to the class (`Box *`) |

**Current limits**, stated rather than hidden: the **fields** of a class are not
described yet, so `p *this` shows nothing useful; and a string's bytes are not
NUL-terminated, so a debugger prints `data` past its end — trust `size`
(`p s.size`). A method is named by its own name, without its class. At `-O0` the
back end runs without optimization so every statement keeps its own line. In
0.14.7 and earlier the self-host emitted no debug information at all.

#### `lldb-dap` — IDE debugging

`lldb-dap` (same engine, Debug Adapter Protocol over stdio) ships alongside for
editor integration. Any DAP-capable editor can point at it; in VS Code (with
the *LLDB DAP* extension):

```json
{
  "type": "lldb-dap",
  "request": "launch",
  "name": "Debug (fly)",
  "program": "${workspaceFolder}/out/myprog",
  "debugAdapterExecutable": "<install>/bin/lldb-dap"
}
```
