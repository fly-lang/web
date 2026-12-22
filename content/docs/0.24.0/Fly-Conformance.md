+++
aliases = ["/docs/fly-conformance/"]
title = "Conformance"
description = "What this release of Fly conforms to: the conformance suite, the divergences still open, platforms and protections."
template = "docs-page.html"
weight = 6
+++

# Conformance

The [Language Reference](@/docs/0.24.0/Fly-Language-Reference.md) is the specification of Fly. The
conformance suite (`conformance/` in the fly repository) checks the compiler against it on every
build: every normative section of the specification is named by tests, every test names the
sections it checks, and every example of the specification compiles and behaves as shown.

## This release {#this-release}

| | |
|---|---|
| Sections of the specification | 179, 129 of them normative |
| Tests of the conformance suite | 741 (696 programs, 45 suites) |
| Examples of the specification checked | 129 |
| Divergences still open | 0 |

## Divergences still open {#divergences}

None: the compiler does what the specification says, as far as the suite checks it.

## Platforms {#platforms}

| Target | Status |
|---|---|
| Linux x86_64 | built and tested in CI on every push |
| Windows x64 (UCRT, no Visual Studio needed) | built and tested in CI on every push |
| macOS arm64 | built and tested in CI for every release |
| Linux aarch64 | built and tested in CI for every release |

`fly build --platform` builds a program for another platform from any of them (see the
[Command Line](@/docs/0.24.0/Fly-CLI.md)).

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
