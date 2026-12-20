+++
title = "Conformance"
description = "What this release of Fly conforms to: the conformance suite, the divergences still open, platforms and protections."
template = "docs-page.html"
weight = 6
+++

# Conformance

The [Language Reference](@/docs/Fly-Language-Reference.md) is the specification of Fly. The
conformance suite (`conformance/` in the fly repository) checks the compiler against it on every
build: every normative section of the specification is named by tests, every test names the
sections it checks, and every example of the specification compiles and behaves as shown.

## This release {#this-release}

| | |
|---|---|
| Sections of the specification | 179, 129 of them normative |
| Tests of the conformance suite | 696 (651 programs, 45 suites) |
| Examples of the specification checked | 129 |
| Divergences still open | 8 |

## Divergences still open {#divergences}

Each is a program of the conformance suite that the compiler does not handle yet as the
specification says. It runs on every build and must still fail; the issue fixes the compiler.

| Test | Difference | Issue |
|---|---|---|
| `errors/raised_at_first_line` | the report of a failure lacks the line of the function that raised it when that function starts on the first line of its file | [fly-lang/fly#560](https://github.com/fly-lang/fly/issues/560), point 8 |
| `sema/reject/alias_with_wildcard` | an alias with a wildcard only gets the unused-import warning | [fly-lang/fly#560](https://github.com/fly-lang/fly/issues/560), point 5 |
| `sema/reject/bodiless_function` | a free function without a body compiles and its call returns 0 | [fly-lang/fly#560](https://github.com/fly-lang/fly/issues/560), point 2 |
| `sema/reject/fail_too_many_args` | the error still names a 'cause', which fail no longer takes | [fly-lang/fly#560](https://github.com/fly-lang/fly/issues/560), point 7 |
| `sema/reject/missing_return_type` | a function without a return type compiles as void | [fly-lang/fly#560](https://github.com/fly-lang/fly/issues/560), point 1 |
| `sema/reject/namespace_after_import` | a namespace after an import is accepted | [fly-lang/fly#560](https://github.com/fly-lang/fly/issues/560), point 3 |
| `sema/reject/suite_constructor` | a suite with a constructor compiles and the constructor never runs | [fly-lang/fly#560](https://github.com/fly-lang/fly/issues/560), point 6 |
| `sema/reject/wildcard_on_class` | a wildcard on a class is accepted silently | [fly-lang/fly#560](https://github.com/fly-lang/fly/issues/560), point 4 |

## Platforms {#platforms}

| Target | Status |
|---|---|
| Linux x86_64 | built and tested in CI on every push |
| Windows x64 (UCRT, no Visual Studio needed) | built and tested in CI on every push |
| macOS arm64 | built and tested in CI for every release |
| Linux aarch64 | built and tested in CI for every release |

`fly build --platform` builds a program for another platform from any of them (see the
[Command Line](@/docs/Fly-CLI.md)).

### Protections of the programs {#protections}

Every program Fly links carries the protections of its system. `--no-cf-protection` turns the
protection of the control flow off on every platform. A guard of the bootstrap reads the headers of a
built program and of the shipped tools and fails the build when one is missing.

| Protection | Windows | Linux | macOS |
|---|---|---|---|
| Address randomization (ASLR) of the program itself | on, 64-bit range (high entropy) | on: the program is position independent (PIE) | on (PIE) |
| Data and stack never executable (NX) | on | on | on |
| Relocated data read-only after start-up (full RELRO) | — | on | — |
| Hardware shadow stack (CET) | compatible: the CPU checks every return, where it can | on, x86-64: every program and the shipped tools carry the `IBT, SHSTK` property, so where the CPU, kernel and glibc support it the CPU checks every return against its shadow stack. The program keeps the property only when every object linked in has it: a C archive built without `-fcf-protection` drops it, silently, as with gcc and clang | — |
| Indirect branch tracking (CET IBT) | — | marked, x86-64: every function that can be reached through a pointer starts with `endbr64`; Linux does not enforce IBT for programs yet | — |
| Branch target identification (BTI), AArch64 | — | on: an indirect branch may land only on a `bti` instruction; where the CPU has BTI the loader maps the code as guarded pages and a jump elsewhere stops the program (SIGILL) | — |
| Return address signing (PAC), AArch64 | — | on: a function that saves its return address on the stack signs it on entry and checks it before returning; a forged return address stops the program where the CPU has PAC | — |
| A frame larger than a page touches each page (stack-clash probes) | on (`__chkstk`) | on | on |
| Control Flow Guard | on, in every program and in the shipped tools: each indirect call (a virtual or interface method, a function value) is checked against the table of valid targets. It costs: about +49% on a loop of virtual calls, +20% on interface calls, +2% on the compiler building itself, +1.5–3% of code | — | — |

**No stack canaries.** Arrays live on the heap and every subscript is checked, so a local buffer
cannot overflow into the return address; the canaries would run in nearly every function and
protect little.

## Reporting a difference {#reporting}

If the compiler accepts or rejects something in a way the specification does not describe, and the
difference is not listed above, that is a bug in one of the two. Please report it at
<https://github.com/fly-lang/fly/issues> with the smallest program that shows it and the output of
`fly --version`.
