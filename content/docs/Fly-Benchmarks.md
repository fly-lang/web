+++
title = "Benchmarks"
description = "How fast Fly programs are against the release of Fly before them, C++, Java and Python: four programs on lists, maps, strings and objects, measured on Linux and Windows at each release."
template = "docs-page.html"
weight = 9
+++

# Benchmarks

Four programs, written in Fly, C++, Java and Python, measured at each release of Fly against the release
before it. The numbers inform: no threshold blocks a release. Sources and method are in
[fly-lang/benchmarks](https://github.com/fly-lang/benchmarks); the tables of each version, with every run to
download, are its [releases](https://github.com/fly-lang/benchmarks/releases).

| Program | What it does |
|---|---|
| `list` | 5 000 000 integers added to a list, sorted, folded into a checksum |
| `map` | 2 000 000 words counted in a hash map of strings |
| `strings` | a text of 1 000 000 lines built by appending, split back into lines, each line parsed |
| `objects` | binary trees of small objects created and released, about 15 000 000 nodes |

## Method

- **Same input, same result.** Each program makes its data with the same generator and prints one line;
  a measure counts only when every language prints the same line, so no program leaves work out.
- **Written the usual way of each language.** Fly's `List`, `Map` and classes; the C++ standard library;
  `ArrayList` and `HashMap` in Java; `list` and `dict` in Python. Nothing is tuned by hand.
- **Fly as it ships.** `fly -O2` with every run-time check on: array indexes, integer overflow, null
  references. C++ is built with `g++ -O2` on Linux and `cl /O2 /EHsc` on Windows; Java runs with its default
  options; Python is CPython.
- **Shared machines.** The GitHub runners measure, 2 rounds of 5 runs, the languages in turn. A shared
  machine can only add time to a run, so the table gives the shortest; it also says how far apart the two
  rounds are, against a margin of 10%. Compare the columns of one table, not tables of two releases.
- **Time, memory, size.** The time of the whole process (start of the JVM or of the interpreter included) and
  how many times the C++ time it is; the median peak memory; the size of the executable for Fly and C++.

The release workflow of Fly starts the measure of each version it publishes, and then publishes the docs of
the release on this site with its tables in place of the ones below.

<!-- The tables of the release: scripts/publish-release.sh replaces everything below this line. -->

## Fly 0.23.0 on Linux

INTEL(R) XEON(R) PLATINUM 8573C, 4 cores, Linux-7.0.0-1020-azure-x86_64-with-glibc2.43; 2026-12-17 16:34 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 5.2% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Java | Python |
|---|---:|---:|---:|---:|---:|
| list | 0.84 s (1.8×) | 0.85 s (1.8×) | 0.47 s | 2.23 s (4.8×) | 3.07 s (6.6×) |
| map | 0.30 s (1.0×) | 0.30 s (1.0×) | 0.29 s | 0.31 s (1.1×) | 0.90 s (3.1×) |
| strings | 0.17 s (1.2×) | 0.17 s (1.1×) | 0.15 s | 0.32 s (2.2×) | 0.76 s (5.2×) |
| objects | 0.78 s (2.0×) | 0.77 s (2.0×) | 0.39 s | 0.21 s (0.5×) | 3.26 s (8.3×) |

**Peak memory**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Java | Python |
|---|---:|---:|---:|---:|---:|
| list | 22 MB | 22 MB | 35 MB | 241 MB | 229 MB |
| map | 17 MB | 17 MB | 17 MB | 114 MB | 19 MB |
| strings | 62 MB | 62 MB | 56 MB | 219 MB | 160 MB |
| objects | 17 MB | 17 MB | 17 MB | 194 MB | 21 MB |

**Executable size**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ |
|---|---:|---:|---:|
| list | 83 KB | 74 KB | 17 KB |
| map | 118 KB | 109 KB | 18 KB |
| strings | 96 KB | 87 KB | 26 KB |
| objects | 60 KB | 51 KB | 24 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Fly 0.22.0 | fly 0.22.0 | -O2 (every run-time check on) |
| C++ | g++ (Ubuntu 15.2.0-16ubuntu1) 15.2.0 | -O2 -std=c++17 |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |
| Python | Python 3.13.18 | CPython, default options |

Every program printed the same line in every language:

- `list n=5000000 checksum=671401124`
- `map words=2000000 distinct=100000 squares=41998746`
- `strings bytes=13778402 lines=1000000 sum=500395200111`
- `objects depth=16 nodes=14985902`

## Fly 0.23.0 on Windows

INTEL(R) XEON(R) PLATINUM 8573C, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 16:36 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 6.8% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Java | Python |
|---|---:|---:|---:|---:|---:|
| list | 0.88 s (1.5×) | 0.88 s (1.5×) | 0.59 s | 2.82 s (4.8×) | 3.05 s (5.2×) |
| map | 0.38 s (1.4×) | 0.37 s (1.4×) | 0.26 s | 0.36 s (1.4×) | 0.87 s (3.3×) |
| strings | 0.32 s (1.6×) | 0.32 s (1.6×) | 0.20 s | 0.36 s (1.8×) | 0.69 s (3.4×) |
| objects | 0.81 s (1.2×) | 0.81 s (1.2×) | 0.68 s | 0.23 s (0.3×) | 3.18 s (4.7×) |

**Peak memory**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Java | Python |
|---|---:|---:|---:|---:|---:|
| list | 37 MB | 37 MB | 32 MB | 240 MB | 237 MB |
| map | 16 MB | 16 MB | 11 MB | 112 MB | 20 MB |
| strings | 63 MB | 63 MB | 60 MB | 223 MB | 165 MB |
| objects | 12 MB | 12 MB | 11 MB | 195 MB | 23 MB |

**Executable size**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ |
|---|---:|---:|---:|
| list | 96 KB | 90 KB | 262 KB |
| map | 126 KB | 118 KB | 265 KB |
| strings | 109 KB | 102 KB | 268 KB |
| objects | 77 KB | 70 KB | 261 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Fly 0.22.0 | fly 0.22.0 | -O2 (every run-time check on) |
| C++ | Microsoft (R) C/C++ Optimizing Compiler Version 19.52.37032 for x64 | /O2 /EHsc |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |
| Python | Python 3.13.17 | CPython, default options |

Every program printed the same line in every language:

- `list n=5000000 checksum=671401124`
- `map words=2000000 distinct=100000 squares=41998746`
- `strings bytes=13778402 lines=1000000 sum=500395200111`
- `objects depth=16 nodes=14985902`
