+++
aliases = ["/docs/fly-roadmap/"]
title = "Roadmap"
description = "Where Fly stands and the ordered plan to maturity — a truthful compiler, a sound bootstrap, a safe language, expressive power, a coherent standard library and the criteria for 1.0 — tracked phase by phase in milestones and issues on GitHub."
template = "docs-page.html"
weight = 8
+++

# Roadmap to maturity

Fly compiles itself. The compiler, the runtime and the standard library are
written in Fly, and the toolchain ships a language server, a package registry
and a debugger. What separates the current release from a language people can
depend on is not a list of missing features — it is **trust**: that the compiler
enforces what the specification says, that the released binaries are built
entirely by Fly, and that a program which compiles cannot fail silently.

Four principles decide every item below and settle conflicts in this order:

1. **Simplicity** — one way to do a thing; no rule that surprises.
2. **Reliability** — an error is never ignored by default.
3. **Security** — unsafe operations are visible, bounded and opt-in.
4. **Power** — added only once the first three hold.

The [Language Reference](@/docs/0.24.0/Fly-Language-Reference.md) is the specification; the divergences
still open between it and the compiler are listed in [Conformance](@/docs/0.24.0/Fly-Conformance.md).

## Where to follow it

The plan is tracked on GitHub, in the [fly-lang/fly](https://github.com/fly-lang/fly)
repository: one **milestone per phase**, one **epic issue** per phase with the
checklist of its issues, and one issue per piece of work — done or to do. A
closed issue carries the `release:*` label of the first release that contains
it; the `area:*` labels say which part of the toolchain it touches.

| Phase | Status | Milestone | Epic |
|---|---|---|---|
| 0 — Foundations | done (v0.13.19) | [Phase 0](https://github.com/fly-lang/fly/milestone/15?closed=1) | [#241](https://github.com/fly-lang/fly/issues/241) |
| 1 — Bootstrapping | done (v0.14.9) | [Phase 1](https://github.com/fly-lang/fly/milestone/7?closed=1) | [#242](https://github.com/fly-lang/fly/issues/242) |
| 2 — Truth | done (v0.14.9) | [Phase 2](https://github.com/fly-lang/fly/milestone/9?closed=1) | [#229](https://github.com/fly-lang/fly/issues/229) |
| 3 — Sound bootstrap | done (v0.14.9 – v0.15.2) | [Phase 3](https://github.com/fly-lang/fly/milestone/10?closed=1) | [#230](https://github.com/fly-lang/fly/issues/230) |
| 4 — Safe language | done (v0.16.0) | [Phase 4](https://github.com/fly-lang/fly/milestone/11?closed=1) | [#231](https://github.com/fly-lang/fly/issues/231) |
| 4b — Power | in progress (v0.18.0 – v0.22.0) | [Phase 4b](https://github.com/fly-lang/fly/milestone/12) | [#232](https://github.com/fly-lang/fly/issues/232) |
| 5 — Coherent std | in progress (v0.21.0 – v0.23.0) | [Phase 5](https://github.com/fly-lang/fly/milestone/13) | [#233](https://github.com/fly-lang/fly/issues/233) |
| 6 — Ecosystem and 1.0 | in progress (v0.22.0 – v0.23.0) | [Phase 6](https://github.com/fly-lang/fly/milestone/14) | [#234](https://github.com/fly-lang/fly/issues/234) |

Releases: [v0.13.19](https://github.com/fly-lang/fly/releases/tag/v0.13.19) (the
last C++ seed), [v0.14.9](https://github.com/fly-lang/fly/releases/tag/v0.14.9),
[v0.15.0](https://github.com/fly-lang/fly/releases/tag/v0.15.0),
[v0.15.2](https://github.com/fly-lang/fly/releases/tag/v0.15.2),
[v0.16.0](https://github.com/fly-lang/fly/releases/tag/v0.16.0),
[v0.17.0](https://github.com/fly-lang/fly/releases/tag/v0.17.0),
[v0.18.0](https://github.com/fly-lang/fly/releases/tag/v0.18.0),
[v0.19.0](https://github.com/fly-lang/fly/releases/tag/v0.19.0),
[v0.20.0](https://github.com/fly-lang/fly/releases/tag/v0.20.0),
[v0.21.0](https://github.com/fly-lang/fly/releases/tag/v0.21.0),
[v0.22.0](https://github.com/fly-lang/fly/releases/tag/v0.22.0),
[v0.23.0](https://github.com/fly-lang/fly/releases/tag/v0.23.0).

---

## The chain of seeds

Fly has two compilers in its history: the C++ **seed**, frozen at v0.13.19, and
the **self-host** written in Fly — see [Building Fly](@/docs/0.24.0/Fly-Bootstrap.md).
The end state the plan set out to reach is the one Rust and Go reached, and it
is reached: **the seed of a release line is the previous self-host release**.
v0.13.19 built the 0.14 line, v0.14.9 built the 0.15 line, v0.15.2 built the
0.16 line, v0.16.0 built the 0.17 line, v0.17.0 built the 0.18 line, v0.18.0 built the 0.19 line, v0.19.0 built the 0.20 line, v0.20.0 built the 0.21 line, v0.21.0 built the 0.22 line, and v0.22.0 built the 0.23 line (`release/0.23.X`). Each line lives on its own `release/<version>.X` branch, so the whole
chain can be rebuilt in order from the C++ compiler. A change that needs a
different seed opens the next line; every new feature, check and library goes
into the self-host only.

---

## Phase 0 — Foundations

*A language and a compiler for it.* **Done — shipped in v0.13.19.**

From 2021 the language takes shape in the C++ reference compiler, built on LLVM:

- **Syntax**: namespaces and imports, functions, braces for blocks, `//` and
  `/* */` comments, no statement terminator, the operators, `if`/`else`,
  `switch`, `while` and `for` loops.
- **Types**: a static, strong type system; booleans, integers of every width,
  `float` and `double`, strings and arrays; classes with methods, structs as
  value types.
- **Errors and debugging**: diagnostics instead of internal asserts, DWARF debug
  symbols.
- **The first standard library**: raw memory, `List`, `Map` and `Queue`, math,
  threads and synchronisation — the modules the compiler needed to be
  rewritten in Fly. They first ship, compiled by the self-host, in v0.14.9.

Some ideas of the time did not stay: namespace-level variables were built and
later removed, and variadic functions were left out. Each issue of this phase
records what was really done and where the code lives today.

## Phase 1 — Bootstrapping

*Fly written in Fly.* **Done — shipped in v0.14.9.**

The compiler, the runtime and the standard library are rewritten in Fly, with
the LLVM C API bound directly from Fly. A staged bootstrap builds them: the C++
compiler, frozen at v0.13.19, compiles the self-host, which then rebuilds
itself; making that chain sound on every platform is the work of phase 3.

## Phase 2 — Truth

*The compiler does what the documentation says.* **Done — shipped in v0.14.9.**

- **Semantic parity**: the self-host rejects what the C++ seed rejected —
  implicit narrowing, `private` access, instantiating an `abstract` class,
  overriding a `final` method, `break` outside a loop, redeclarations,
  `string + int` — and also enforces `const`, `private` methods and unique
  signatures.
- **A blocking semantic guard** (`test_sema`): every rule has a probe, judged by
  both compilers on every build.
- **No internal errors, no silent options**: a non-`bool` condition or code after
  a `return` gets a diagnostic; an option with no effect says so.
- **The CI tells the truth**: the seed is pinned in one place and verified by
  SHA-256 before use, a failed stage 2 is fatal, releases publish `SHA256SUMS`.
- **Documentation** realigned with the compiler.

## Phase 3 — A sound bootstrap

*Everything that ships is built by Fly, and the build proves it.* **Done —
shipped in v0.14.9, v0.15.0 and v0.15.2.**

- One class layout and interface dispatch through per-class tables, so the
  standard library and the runtime that ship are compiled by the self-host —
  no object file comes from the seed.
- **Stage 3** on every build: the released compiler recompiles itself and the
  object is compared byte for byte, on Linux x86_64, Windows x64 and macOS arm64.
- **Reproducible builds**, checked in CI: two clean builds give the same bytes.
- **Debug information** from the self-host — lines, parameters, locals, types,
  class fields — so the bundled `lldb` resolves source lines.
- A bootstrap without privileges, the LLVM archives verified by SHA-256, and
  **macOS arm64** as a supported platform.
- The seed becomes the previous self-host release.

## Phase 4 — A safe language

*A program that compiles does not fail silently.* **Done in v0.16.0.**

Done:

- **Errors cannot be ignored**: a failure in a called function stops the caller
  too, up to a `handle` or `main` — always, with no switch and no annotation.
- **Diagnosed run-time faults**, in every build: a division by zero and an
  integer overflow stop the program with a message and a source position; an
  index out of range and a null reference fail with their position; an access through a
  raw pointer that points nowhere and a stack overflow print what happened
  before the system ends the program.
- **Deterministic release**: `new` requires `delete`, written by the program;
  nothing is released at the end of a scope or on a failure, and a class's
  destructor `delete()` releases its fields. `new unique`, `new shared` and `weak` were removed
  (fly-lang/fly#321): they cost at run time in every program.
- **Warnings** (`unused-variable`, `unused-import`, `shadow`, `lossy-conversion`,
  `missing-const`, `free-not-destructor`; `non-exhaustive-switch` became an error) with `--warnings-as-errors`; the tree
  builds with it.
- **Conversions**: narrowing and signed-to-unsigned need a cast, also for
  arguments; mixed signed/unsigned comparisons are errors.
- **No `switch` fall-through**; **unambiguous precedence** — mixing `&&` with
  `||`, or bitwise with comparison operators, needs parentheses.
- **Strings**: escapes in ordinary literals, raw `"""…"""` literals, a UTF-8
  character API; no `char` type.
- **Privileged namespaces** instead of an `unsafe` keyword: `fly.llvm` and
  `fly.runtime` are reserved to the standard library and the toolchain; user
  code reaches raw memory through `fly.mem`.
- **Fly builds itself with `fly build`**: the version lives in `Manifest.fly`,
  every program can read its own manifest (`fly.meta.package`), and all three
  bootstrap stages are `fly build` on the repository's own manifest — the
  result is a self-contained toolchain.
- **`void` is only a return type**: a variable, a parameter, a field, an array
  element or a generic argument declared `void` is an error.
- **The probes are suites**: the programs that check what the compiler must
  refuse, the run-time traps, the object report and the library boundary live
  in `compiler/probes`, and the suites of `compiler/test/probes` run them on
  every system alike, in place of a PowerShell and a bash script each.
- **The driver is a package beside the compiler**: `driver/lib` and
  `driver/test` next to `compiler/lib` and `compiler/test`; `fly` is the driver
  linked with the compiler library, the same library `fly-lsp` links, so the
  compiler's sources are compiled once per build.
- **`fly.meta` ships with the standard library**: the manifest schema is a
  module of `std/lib` like `fly.str`, so `import fly.meta.*` names a module the
  installed toolchain has.
- **`protected` is checked**: a protected member is reachable from its class and
  every class derived from it, and is written only on class methods and
  attributes; `private` and `protected` also guard static members.
- **`const` fields are read-only**: a `static const` keeps its initializer, an
  instance `const` is set once by its own class's constructor; a receiver of a
  multi-assignment is checked like any other write.
- **Field initializers run**: an instance field's when the object is created,
  before any constructor; a struct's wherever a value of it is made; a static
  field's is a constant folded into its initial value, or runs before `main`
  (from 0.24.0; before, on the first use of the class's static fields).

To do: no implicit conversion to `bool`, constant overflow as a
compile-time error, and the remaining clean-ups — see the
[milestone](https://github.com/fly-lang/fly/milestone/11).

**Exit:** no undefined or unchecked behaviour is reachable from user code except
through `fly.mem`.

## Phase 4b — Power

*Expressive power, once safety holds.* **In progress:** functions as values, complete generics, exhaustive `switch`, iteration and the first ergonomics shipped in 0.18.0; concurrency, modules and packages, and functions that free what they create in 0.19.0; the error model of the language (enum codes, `error.code`, `fail error`, the trace of a failure) in 0.20.0; default values that a library keeps in 0.21.0; programs that hold only the code they reach, and values released exactly once, in 0.22.0. Every item the compiler's
own sources want to use goes through a new seed release line.

1. **Functions as values**: function types, lambdas and closures, with capture
   rules tied to the memory model — the prerequisite for sorting with a
   comparator, callbacks and threads. Function types and named functions as
   values landed in 0.18.0 (fly-lang/fly#376), lambdas without captures
   (fly-lang/fly#377), closures with read-only captures in a reference-counted
   environment (fly-lang/fly#378), environments on the stack for lambdas whose
   value never leaves (fly-lang/fly#379), and no failure check after a call
   through a value when no function of its shape in the program can fail
   (fly-lang/fly#389). `List` and `Deque` sort by a comparator from 0.19.0
   (fly-lang/fly#380).
2. **Complete generics**: generic methods, explicit type arguments
   `f<int>(x)`, constraints (`T : Comparable`), generic interfaces, `this.m()`
   inside templates. Constraints checked at the instance (one per type parameter) and `fly.data`'s
   `Equatable`/`Comparable`/`Hashable` landed in 0.18.0 (fly-lang/fly#382), with
   template bodies checked at the definition (fly-lang/fly#383), explicit type
   arguments (fly-lang/fly#384), generic methods (fly-lang/fly#385) and methods
   that restrict the class's type parameter (fly-lang/fly#386). The containers of
   `fly.data` use them from 0.19.0, with `List.map` and `filter`
   (fly-lang/fly#387).
3. **Exhaustive `switch` over enums** (fly-lang/fly#205): an enum stays a set
   of integer constants; a switch with no `default` handles all of them and then
   counts as returning. "No value" is a multiple return (`Map.find`,
   fly-lang/fly#388), not an `Option`; errors stay `fail`.
4. **Iteration**: `Iterable`/`Iterator` for `for x in coll` over user types and
   every std container; ranges `0..n`. Landed in 0.18.0 (fly-lang/fly#394,
   fly-lang/fly#395, fly-lang/fly#396, fly-lang/fly#397).
5. **Ergonomics**: string interpolation, destructuring of multiple returns,
   compile-time constants. String interpolation `"n={n}"`, with `\{` and `\}`
   for braces, landed in 0.18.0 (fly-lang/fly#390), with `_` to discard a
   return value (fly-lang/fly#391) and a local `const` as a `case` label
   (fly-lang/fly#392).
6. **Concurrency**: threads and channels in the standard library
   (fly-lang/fly#208). `sync.spawn` starts a function value in a thread,
   `join` waits for it and takes its failure; `Group`, `Mutex`, `RWMutex`,
   `Channel<T>`, `Once`, `Semaphore`, `Condition` and the atomics are classes;
   a function marked `wait` ends when the threads started during the call
   have ended, and so does `main`. Anything may be passed to a thread: the
   counts of strings, arrays and closures become atomic at the first thread,
   the rest is the program's to lock. No async. Landed in 0.19.0
   (fly-lang/fly#414, fly-lang/fly#432, fly-lang/fly#433, fly-lang/fly#434,
   fly-lang/fly#435, fly-lang/fly#436, fly-lang/fly#217).
7. **Modules and packages** (fly-lang/fly#209): a namespace belongs to one
   package, and `fly.*` to the toolchain (fly-lang/fly#415); only direct
   dependencies can be imported (fly-lang/fly#416); one version per package
   satisfies every requirement (fly-lang/fly#417); a library has one header per
   namespace (fly-lang/fly#411). Landed in 0.19.0.
8. **Module names** (fly-lang/fly#210): a file is named after what it holds, its
   namespace's last segment or something it declares; any other name is a
   warning, never an error. Landed in 0.19.0 (fly-lang/fly#408).
9. **Functions that free what they create** (fly-lang/fly#323): a function or
   method marked `wipe` frees, when a call returns or fails, every object the
   call created, its destructors run, a whole span at a time where nothing is
   to release; a store that would let such an object outlive its call stops
   the program (`--no-wipe-check` turns that off). Landed in 0.19.0
   (fly-lang/fly#429, fly-lang/fly#430, fly-lang/fly#431), with arrays that
   know the call they were made by (fly-lang/fly#437).

Left out on purpose, for simplicity: operator overloading, reflection, multiple
inheritance, macros.

## Phase 5 — A coherent standard library

*One model, applied everywhere.* **In progress:** one error model, typed values
instead of handles, networking, processes, time zones and cryptography shipped in
0.21.0.

1. **One error model**: every module fails with a constant of its own enum; no
   sentinel values, `errOut` parameters or silent defaults. Done in 0.21.0
   (fly-lang/fly#211).
2. **Typed values**: files, sockets, TLS connections, archives, processes and
   JSON values are objects that `delete` closes, instead of opaque `pointer` and
   `long` values. Done in 0.21.0 (fly-lang/fly#212).
3. **Collections**: a balanced `Tree` and seeded hashing (done in 0.16.0);
   `sort`, `has`, `insert` and `keys()`/`values()` (done in 0.17.0,
   fly-lang/fly#213); iteration over every container (done in 0.18.0,
   fly-lang/fly#395).
4. **Text**: a format in the braces of a string (done in 0.20.0); numbers in any
   base, `str.format`, `str.nextCode`, upper and lower case in every script
   (done in 0.21.0, fly-lang/fly#214).
5. **Networking**: IPv6, typed HTTP with size limits, one client for `http` and
   `https`, a server. Done in 0.21.0 (fly-lang/fly#215).
6. **Security**: a cryptographic random source, HMAC, SHA-512 and constant-time
   comparison (done in 0.17.0); encryption and signatures (done in 0.21.0,
   fly-lang/fly#453); limits in the decoders.
7. **Concurrency**: `join`, condition variables, public atomics, channels (done
   in 0.19.0, fly-lang/fly#217).
8. **Processes and time**: pipes, capture in memory, the environment of a child
   and time limits; time zones. Done in 0.21.0 (fly-lang/fly#218).
9. **New modules**: `fly.args`, `fly.uuid`, `fly.csv` (done in 0.21.0); regular
   expressions, `fly.regex` (done in 0.22.0, fly-lang/fly#219).
10. **Quality**: fuzz suites for every module that reads outside data (done in
    0.23.0, fly-lang/fly#491); a warning for a public declaration with no
    documentation (planned for 0.24.0, fly-lang/fly#222), and a comment on every
    public declaration, from which the API pages are generated (planned for 0.24.0,
    fly-lang/fly#512); reference benchmarks are next (fly-lang/fly#492).

**Exit:** no public function reports failure by a sentinel or a silent default.

## Phase 6 — Ecosystem and 1.0

**In progress:** an installer and `fly upgrade` in 0.22.0; the local registry,
`fly release` and packages checked against `Lock.fly` in 0.23.0.

- A documentation generator, `fly doc` (planned for 0.24.0, fly-lang/fly#222), and
  test coverage, `fly test --coverage` (planned for 0.24.0, fly-lang/fly#223) (the formatter, `fly fmt`, already ships). `fly build` builds the targets that do not depend on each other at the
  same time from 0.19.0.
- A registry server for many people, with signed packages (fly-lang/fly#493), and audited dependencies.
- A normative **specification with a conformance suite** as the source of truth.
- A stability policy: semantic versioning, editions for incompatible changes,
  deprecation with one release of notice.
- More platforms: Linux aarch64 is planned for 0.24.0 (fly-lang/fly#227), with
  `fly build --platform` to build for Linux on the other processor.

### Criteria for 1.0

- The stage 3 fixpoint holds on every supported target.
- The specification, the conformance suite and the compiler agree, with no
  undocumented divergence.
- No unchecked behaviour is reachable from user code except through `fly.mem`.
- The standard library uses a single error model.
- The documentation is generated from, and verified against, the sources.
