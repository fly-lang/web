+++
title = "Benchmarks"
description = "How fast Fly programs are: against the release of Fly before them, C++, Rust, Go, Java and Python on four programs of their own, and on the Benchmarks Game and Are We Fast Yet, measured on Linux and Windows at each release."
template = "docs-page.html"
weight = 9
+++

# Benchmarks

Fly is measured at each release, against the release before it, in three suites. The numbers inform: no
threshold blocks a release. Sources and method are in
[fly-lang/benchmarks](https://github.com/fly-lang/benchmarks); the tables of each version, with every run to
download, are its [releases](https://github.com/fly-lang/benchmarks/releases).

## Fly against other languages

Four programs, the same in Fly, C++, Rust, Go, Java and Python (and Swift, when macOS is measured):

| Program | What it does |
|---|---|
| `list` | 5 000 000 integers added to a list, sorted, folded into a checksum |
| `map` | 2 000 000 words counted in a hash map of strings |
| `strings` | a text of 1 000 000 lines built by appending, split back into lines, each line parsed |
| `objects` | binary trees of small objects created and released, about 15 000 000 nodes |

- **Same input, same result.** Each program makes its data with the same generator and prints one line;
  a measure counts only when every language prints the same line, so no program leaves work out.
- **Written the usual way of each language.** Fly's `List`, `Map` and classes; the C++ standard library;
  `Vec` and `HashMap` in Rust; slices and maps in Go; `ArrayList` and `HashMap` in Java; `list` and `dict` in
  Python. Nothing is tuned by hand.
- **Fly as it ships.** `fly -O2` with every run-time check on: array indexes, integer overflow, null
  references. C++ is built with `g++ -O2` on Linux and `cl /O2 /EHsc` on Windows, Rust with `rustc -O`, Go
  with `go build`; Java and Python run with their default options.
- **Time, memory, size.** The time of the whole process (start of the JVM or of the interpreter included) and
  how many times the C++ time it is; the median peak memory; the size of the executable of the compiled
  languages.

## The Benchmarks Game and Are We Fast Yet, Fly only

Two suites made to compare languages, written in Fly, to set beside the results published for other
languages:

- the programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/)
  (n-body, spectral-norm, fannkuch-redux, mandelbrot, fasta, k-nucleotide, regex-redux) at the sizes of its
  published results, one thread, each output checked against the published one;
- the fourteen benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), ported from their
  Java version with the same harness, which times each iteration and checks its result.

The published results come from other machines: they are a guide, not a measure taken beside Fly's.

## How it is measured

The GitHub runners measure, each suite on each system in a job of its own. A shared machine can only add time
to a run, so a table gives the shortest run (the median iteration for Are We Fast Yet), and says how far
apart two rounds are, against a margin of 10%. Compare the columns of one table, not tables of two releases.

The release workflow of Fly starts the measure of each version it publishes, and then publishes the docs of
the release on this site with its tables in place of the ones below.

<!-- The tables of the release: scripts/publish-release.sh replaces everything below this line. -->

## Fly 0.23.0 on Linux

### Fly against other languages

AMD EPYC 9V74 80-Core Processor, 4 cores, Linux-7.0.0-1020-azure-x86_64-with-glibc2.43; 2026-12-17 18:55 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 8.7% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|---:|
| list | 0.87 s (1.9×) | 0.87 s (1.9×) | 0.47 s | 0.16 s (0.3×) | 0.66 s (1.4×) | 2.17 s (4.6×) | 4.02 s (8.6×) |
| map | 0.31 s (1.2×) | 0.31 s (1.2×) | 0.25 s | 0.26 s (1.0×) | 0.24 s (1.0×) | 0.30 s (1.2×) | 1.01 s (4.0×) |
| strings | 0.23 s (1.4×) | 0.23 s (1.4×) | 0.17 s | 0.09 s (0.5×) | 0.18 s (1.1×) | 0.35 s (2.1×) | 0.88 s (5.3×) |
| objects | 1.00 s (2.3×) | 1.01 s (2.3×) | 0.44 s | 0.54 s (1.2×) | 0.38 s (0.9×) | 0.24 s (0.5×) | 3.72 s (8.4×) |

**Peak memory**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|---:|
| list | 23 MB | 23 MB | 35 MB | 23 MB | 121 MB | 242 MB | 229 MB |
| map | 23 MB | 23 MB | 23 MB | 23 MB | 23 MB | 114 MB | 23 MB |
| strings | 62 MB | 62 MB | 56 MB | 31 MB | 45 MB | 219 MB | 160 MB |
| objects | 23 MB | 23 MB | 23 MB | 23 MB | 23 MB | 194 MB | 23 MB |

**Executable size**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Rust | Go |
|---|---:|---:|---:|---:|---:|
| list | 83 KB | 74 KB | 17 KB | 4393 KB | 2322 KB |
| map | 118 KB | 109 KB | 18 KB | 4413 KB | 2309 KB |
| strings | 96 KB | 87 KB | 26 KB | 4396 KB | 2333 KB |
| objects | 60 KB | 51 KB | 24 KB | 4390 KB | 2309 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Fly 0.22.0 | fly 0.22.0 | -O2 (every run-time check on) |
| C++ | g++ (Ubuntu 15.2.0-16ubuntu1) 15.2.0 | -O2 -std=c++17 |
| Rust | rustc 1.100.1 (20ddd0171 2026-11-25) | rustc -O (opt-level 2: no overflow check) |
| Go | go version go1.27.5 linux/amd64 | go build, default options |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |
| Python | Python 3.13.18 | CPython, default options |

Every program printed the same line in every language:

- `list n=5000000 checksum=671401124`
- `map words=2000000 distinct=100000 squares=41998746`
- `strings bytes=13778402 lines=1000000 sum=500395200111`
- `objects depth=16 nodes=14985902`

### The Benchmarks Game, Fly only

The programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/) at the sizes of its published results, one thread; every output has a known SHA-256, checked against the published results. The published times come from another machine.

AMD EPYC 9V45 96-Core Processor, 4 cores, Linux-7.0.0-1020-azure-x86_64-with-glibc2.43; 2026-12-17 19:02 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 3.7% at most (margin 10.0%). Memory: median.

| Program | Size | Fly 0.23.0 time | Fly 0.22.0 time | Fly 0.23.0 memory | Fly 0.22.0 memory |
|---|---:|---:|---:|---:|---:|
| n-body | 50 000 000 | 2.95 s | 2.96 s (1.01×) | 25 MB | 25 MB |
| spectral-norm | 5 500 | 3.38 s | 3.41 s (1.01×) | 25 MB | 25 MB |
| fannkuch-redux | 12 | 29.94 s | 30.18 s (1.01×) | 25 MB | 25 MB |
| mandelbrot | 16 000 | 12.59 s | 12.49 s (0.99×) | 25 MB | 25 MB |
| fasta | 25 000 000 | 3.70 s | 3.64 s (0.99×) | 25 MB | 25 MB |
| k-nucleotide | fasta 25 000 000 | 17.42 s | 17.36 s (1.00×) | 364 MB | 364 MB |
| regex-redux | fasta 5 000 000 | 13.41 s | 13.17 s (0.98×) | 236 MB | 236 MB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Fly 0.22.0 | fly 0.22.0 | -O2 (every run-time check on) |

### Are We Fast Yet, Fly only

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet) run by their harness, at the sizes of its configuration: the median time of one iteration (the harness times each, and checks its result). The published results come from other machines.

INTEL(R) XEON(R) PLATINUM 8573C, 4 cores, Linux-7.0.0-1020-azure-x86_64-with-glibc2.43; 2026-12-17 18:52 UTC.
Median of 2 runs of 10 iterations; the medians of two runs differ by 3.4% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly 0.23.0 per iteration | Fly 0.22.0 per iteration | Fly 0.23.0 memory | Fly 0.22.0 memory |
|---|---:|---:|---:|---:|---:|
| Bounce | 1500 | 99.2 ms | 97.6 ms (0.98×) | 22 MB | 22 MB |
| CD | 250 | 84.2 ms | 84.0 ms (1.00×) | 22 MB | 22 MB |
| DeltaBlue | 12000 | 42.4 ms | 41.1 ms (0.97×) | 22 MB | 22 MB |
| Havlak | 1500 | 443.9 ms | 438.3 ms (0.99×) | 22 MB | 22 MB |
| Json | 100 | 96.6 ms | 98.9 ms (1.02×) | 22 MB | 22 MB |
| List | 1500 | 36.0 ms | 41.2 ms (1.15×) | 22 MB | 22 MB |
| Mandelbrot | 500 | 43.1 ms | 43.2 ms (1.00×) | 22 MB | 22 MB |
| NBody | 250000 | 17.9 ms | 17.9 ms (1.00×) | 22 MB | 22 MB |
| Permute | 1000 | 57.3 ms | 55.3 ms (0.96×) | 22 MB | 22 MB |
| Queens | 1000 | 31.6 ms | 33.7 ms (1.07×) | 22 MB | 22 MB |
| Richards | 100 | 114.8 ms | 119.2 ms (1.04×) | 22 MB | 22 MB |
| Sieve | 3000 | 52.6 ms | 54.5 ms (1.04×) | 22 MB | 22 MB |
| Storage | 1000 | 502.8 ms | 501.7 ms (1.00×) | 22 MB | 22 MB |
| Towers | 600 | 45.4 ms | 47.5 ms (1.04×) | 22 MB | 22 MB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Fly 0.22.0 | fly 0.22.0 | -O2 (every run-time check on) |

## Fly 0.23.0 on Windows

### Fly against other languages

Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 18:56 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 24.4% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|---:|
| list | 0.77 s (1.5×) | 0.78 s (1.5×) | 0.52 s | 0.16 s (0.3×) | 0.56 s (1.1×) | 2.56 s (4.9×) | 3.83 s (7.4×) |
| map | 0.44 s (1.7×) | 0.42 s (1.6×) | 0.26 s | 0.49 s (1.9×) | 0.33 s (1.3×) | 0.38 s (1.5×) | 1.07 s (4.1×) |
| strings | 0.36 s (1.8×) | 0.36 s (1.8×) | 0.20 s | 0.10 s (0.5×) | 0.14 s (0.7×) | 0.38 s (1.9×) | 0.81 s (4.0×) |
| objects | 0.91 s (1.3×) | 0.93 s (1.3×) | 0.71 s | 0.74 s (1.1×) | 0.45 s (0.6×) | 0.22 s (0.3×) | 3.65 s (5.2×) |

**Peak memory**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|---:|
| list | 37 MB | 37 MB | 32 MB | 36 MB | 88 MB | 239 MB | 237 MB |
| map | 16 MB | 16 MB | 12 MB | 11 MB | 18 MB | 94 MB | 20 MB |
| strings | 63 MB | 63 MB | 60 MB | 33 MB | 50 MB | 223 MB | 165 MB |
| objects | 12 MB | 12 MB | 11 MB | 12 MB | 22 MB | 195 MB | 23 MB |

**Executable size**

| Program | Fly 0.23.0 | Fly 0.22.0 | C++ | Rust | Go |
|---|---:|---:|---:|---:|---:|
| list | 96 KB | 90 KB | 262 KB | 132 KB | 2470 KB |
| map | 126 KB | 118 KB | 265 KB | 134 KB | 2458 KB |
| strings | 109 KB | 102 KB | 268 KB | 134 KB | 2482 KB |
| objects | 77 KB | 70 KB | 261 KB | 130 KB | 2457 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Fly 0.22.0 | fly 0.22.0 | -O2 (every run-time check on) |
| C++ | Microsoft (R) C/C++ Optimizing Compiler Version 19.52.37032 for x64 | /O2 /EHsc |
| Rust | rustc 1.100.1 (20ddd0171 2026-11-25) | rustc -O (opt-level 2: no overflow check) |
| Go | go version go1.27.5 windows/amd64 | go build, default options |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |
| Python | Python 3.13.17 | CPython, default options |

Every program printed the same line in every language:

- `list n=5000000 checksum=671401124`
- `map words=2000000 distinct=100000 squares=41998746`
- `strings bytes=13778402 lines=1000000 sum=500395200111`
- `objects depth=16 nodes=14985902`

### The Benchmarks Game, Fly only

The programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/) at the sizes of its published results, one thread; every output has a known SHA-256, checked against the published results. The published times come from another machine.

AMD EPYC 9V74 80-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 19:08 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 0.8% at most (margin 10.0%). Memory: median.

| Program | Size | Fly 0.23.0 time | Fly 0.22.0 time | Fly 0.23.0 memory | Fly 0.22.0 memory |
|---|---:|---:|---:|---:|---:|
| n-body | 50 000 000 | 9.09 s | 8.97 s (0.99×) | 4 MB | 4 MB |
| spectral-norm | 5 500 | 3.69 s | 3.68 s (1.00×) | 4 MB | 4 MB |
| fannkuch-redux | 12 | 30.33 s | 30.28 s (1.00×) | 4 MB | 4 MB |
| mandelbrot | 16 000 | 15.21 s | 15.20 s (1.00×) | 4 MB | 4 MB |
| fasta | 25 000 000 | 4.63 s | 4.75 s (1.03×) | 4 MB | 4 MB |
| k-nucleotide | fasta 25 000 000 | 37.12 s | 37.23 s (1.00×) | 380 MB | 380 MB |
| regex-redux | fasta 5 000 000 | 23.43 s | 24.07 s (1.03×) | 245 MB | 245 MB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Fly 0.22.0 | fly 0.22.0 | -O2 (every run-time check on) |

### Are We Fast Yet, Fly only

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet) run by their harness, at the sizes of its configuration: the median time of one iteration (the harness times each, and checks its result). The published results come from other machines.

AMD EPYC 7763 64-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 18:53 UTC.
Median of 2 runs of 10 iterations; the medians of two runs differ by 3.2% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly 0.23.0 per iteration | Fly 0.22.0 per iteration | Fly 0.23.0 memory | Fly 0.22.0 memory |
|---|---:|---:|---:|---:|---:|
| Bounce | 1500 | 149.6 ms | 150.9 ms (1.01×) | 5 MB | 5 MB |
| CD | 250 | 132.2 ms | 131.6 ms (1.00×) | 5 MB | 5 MB |
| DeltaBlue | 12000 | 87.2 ms | 84.7 ms (0.97×) | 13 MB | 13 MB |
| Havlak | 1500 | 843.8 ms | 788.8 ms (0.93×) | 13 MB | 13 MB |
| Json | 100 | 273.6 ms | 272.0 ms (0.99×) | 5 MB | 5 MB |
| List | 1500 | 58.1 ms | 57.7 ms (0.99×) | 5 MB | 5 MB |
| Mandelbrot | 500 | 43.2 ms | 43.2 ms (1.00×) | 4 MB | 4 MB |
| NBody | 250000 | 26.4 ms | 26.5 ms (1.00×) | 4 MB | 5 MB |
| Permute | 1000 | 98.2 ms | 97.3 ms (0.99×) | 5 MB | 5 MB |
| Queens | 1000 | 63.6 ms | 63.9 ms (1.01×) | 5 MB | 5 MB |
| Richards | 100 | 218.6 ms | 206.6 ms (0.95×) | 4 MB | 4 MB |
| Sieve | 3000 | 47.6 ms | 52.4 ms (1.10×) | 5 MB | 5 MB |
| Storage | 1000 | 863.6 ms | 856.9 ms (0.99×) | 5 MB | 5 MB |
| Towers | 600 | 88.1 ms | 88.1 ms (1.00×) | 4 MB | 4 MB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Fly 0.22.0 | fly 0.22.0 | -O2 (every run-time check on) |
