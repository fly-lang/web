+++
aliases = ["/docs/fly-benchmarks/"]
title = "Benchmarks"
description = "How fast Fly programs are: against C++, Rust, Go, Java and Python on four programs, and on the Benchmarks Game and Are We Fast Yet beside their C and Java programs and against their published results, measured on Linux and Windows at each release."
template = "docs-page.html"
weight = 9
+++

# Benchmarks

Each release of Fly is measured in three suites. The numbers inform: no threshold blocks a release. Sources
and method are in [fly-lang/benchmarks](https://github.com/fly-lang/benchmarks); the tables of each version,
with every run to download, are its [releases](https://github.com/fly-lang/benchmarks/releases).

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

## The Benchmarks Game

The programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/)
(n-body, spectral-norm, fannkuch-redux, mandelbrot, fasta, k-nucleotide, regex-redux) written in Fly, at the
sizes of its published results, each output checked against the published one. On Linux the C and the Java
program of the Benchmarks Game run beside them, copied unchanged: the fastest of each language that ran on
one core there, every program bound to one core. Fly ÷ C is then measured on one machine; and since the C
program also ran on the Benchmarks Game's machine, its two times give the factor between the machines and an
estimate of Fly beside every published result.

## Are We Fast Yet

The fourteen benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), made to compare
compilers across languages, ported to Fly from their Java version with the same harness, each result checked.
The Java version runs beside them, after warmup as in the published results: Fly ÷ Java is set beside the
factors over Java that Are We Fast Yet published for Crystal, Node.js, Ruby and others.

## How it is measured

The GitHub runners measure, each suite on each system in a job of its own. A shared machine can only add time
to a run, so a table gives the shortest run (the median iteration for Are We Fast Yet), and says how far
apart two rounds are, against a margin of 10%. Compare the columns of one table, not tables of two releases.

The release workflow of Fly starts the measure of each version it publishes, and then publishes the docs of
the release on this site with its tables in place of the ones below.

<!-- The tables of the release: scripts/publish-release.sh replaces everything below this line. -->

## Fly 0.25.0 on Linux

### Fly against other languages

Intel(R) Xeon(R) 6975P-C, 4 cores, Linux-7.0.0-1021-aws-x86_64-with-glibc2.43; 2026-12-29 11:47 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 2.6% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.25.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 0.17 s (0.5×) | 0.37 s | 0.12 s (0.3×) | 0.49 s (1.3×) | 1.64 s (4.4×) | 2.22 s (6.0×) |
| map | 0.12 s (0.4×) | 0.28 s | 0.22 s (0.8×) | 0.25 s (0.9×) | 0.24 s (0.9×) | 0.71 s (2.6×) |
| strings | 0.10 s (0.9×) | 0.11 s | 0.06 s (0.6×) | 0.11 s (1.0×) | 0.24 s (2.3×) | 0.59 s (5.6×) |
| objects | 0.23 s (0.7×) | 0.31 s | 0.35 s (1.1×) | 0.26 s (0.8×) | 0.16 s (0.5×) | 2.50 s (8.0×) |

**Peak memory**

| Program | Fly 0.25.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 24 MB | 35 MB | 24 MB | 97 MB | 243 MB | 229 MB |
| map | 24 MB | 24 MB | 24 MB | 24 MB | 114 MB | 24 MB |
| strings | 62 MB | 56 MB | 31 MB | 45 MB | 215 MB | 160 MB |
| objects | 24 MB | 24 MB | 24 MB | 24 MB | 191 MB | 24 MB |

**Executable size**

| Program | Fly 0.25.0 | C++ | Rust | Go |
|---|---:|---:|---:|---:|
| list | 71 KB | 17 KB | 4505 KB | 2322 KB |
| map | 104 KB | 18 KB | 4526 KB | 2309 KB |
| strings | 86 KB | 26 KB | 4509 KB | 2333 KB |
| objects | 53 KB | 24 KB | 4502 KB | 2309 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.25.0 | fly 0.25.0 | -O2 (every run-time check on) |
| C++ | g++ (Ubuntu 15.2.0-16ubuntu1) 15.2.0 | -O2 -std=c++17 -pthread |
| Rust | rustc 1.101.0 (4fe83d837 2026-12-22) | rustc -O (opt-level 2: no overflow check) |
| Go | go version go1.27.5 linux/amd64 | go build, default options |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |
| Python | Python 3.13.18 | CPython, default options |

Every program printed the same line in every language:

- `list n=5000000 checksum=671401124`
- `map words=2000000 distinct=100000 squares=41998746`
- `strings bytes=13778402 lines=1000000 sum=500395200111`
- `objects depth=16 nodes=14985902`

### Larger programs

Programs that do several things at once, on several threads: the time is the one of the clock, with every core of the machine free to work.

Intel(R) Xeon(R) 6975P-C, 4 cores, Linux-7.0.0-1021-aws-x86_64-with-glibc2.43; 2026-12-29 11:46 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 3.2% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.25.0 | C++ | Rust | Go | Java |
|---|---:|---:|---:|---:|---:|
| words | 0.52 s (1.2×) | 0.44 s | 0.44 s (1.0×) | 0.42 s (0.9×) | 0.77 s (1.7×) |
| rows | 0.32 s (0.9×) | 0.35 s | 0.39 s (1.1×) | 0.44 s (1.2×) | 0.70 s (2.0×) |

**Peak memory**

| Program | Fly 0.25.0 | C++ | Rust | Go | Java |
|---|---:|---:|---:|---:|---:|
| words | 81 MB | 80 MB | 77 MB | 181 MB | 573 MB |
| rows | 34 MB | 34 MB | 34 MB | 34 MB | 252 MB |

**Executable size**

| Program | Fly 0.25.0 | C++ | Rust | Go |
|---|---:|---:|---:|---:|
| words | 202 KB | 33 KB | 4633 KB | 2338 KB |
| rows | 213 KB | 54 KB | 4600 KB | 2473 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.25.0 | fly 0.25.0 | -O2 (every run-time check on) |
| C++ | g++ (Ubuntu 15.2.0-16ubuntu1) 15.2.0 | -O2 -std=c++17 -pthread |
| Rust | rustc 1.101.0 (4fe83d837 2026-12-22) | rustc -O (opt-level 2: no overflow check) |
| Go | go version go1.27.5 linux/amd64 | go build, default options |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |

Every program printed the same line in every language:

- `words texts=400 words=8000000 distinct=200000 squares=327992998`
- `{Station 000=-99.9/0.1/99.9, Station 001=-99.9/-0.5/99.9, Station 002=-99.9/0.2/99.9, Station 003=-9… (11729 characters, SHA-256 302116a7f4b418c5…)`

### The Benchmarks Game

The programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/) at the sizes of its published results: Fly beside the C and Java programs of the Benchmarks Game that ran fastest there on one core, every output checked by its SHA-256. Every program is bound to one core (`taskset`).

Intel(R) Xeon(R) Platinum 8370C CPU @ 2.80GHz, 4 cores, Linux-7.0.0-1024-azure-x86_64-with-glibc2.43; 2026-12-29 12:04 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 12.2% at most (margin 10.0%). Memory: median.

| Program | Size | Fly | C gcc | Java | Fly ÷ C | Fly ÷ Java | Fly memory |
|---|---:|---:|---:|---:|---:|---:|
| n-body | 50 000 000 | 2.00 s | 1.91 s | 3.41 s | 1.05 | 0.59 | 25 MB |
| spectral-norm | 5 500 | 2.34 s | 1.41 s | 2.57 s | 1.66 | 0.91 | 25 MB |
| fannkuch-redux | 12 | 33.27 s | 13.41 s | 29.87 s | 2.48 | 1.11 | 25 MB |
| mandelbrot | 16 000 | 22.64 s | 21.32 s | 23.22 s | 1.06 | 0.97 | 25 MB |
| fasta | 25 000 000 | 1.29 s | 0.97 s | 3.11 s | 1.34 | 0.42 | 25 MB |
| k-nucleotide | fasta 25 000 000 | 15.67 s | 6.22 s | 73.62 s | 2.52 | 0.21 | 364 MB |
| regex-redux | fasta 5 000 000 | 4.94 s | 2.63 s | 11.85 s | 1.88 | 0.42 | 222 MB |

**Against the published results.** The Benchmarks Game measures on Intel i5-3330, 4 cores at 3.0 GHz, Ubuntu 24.04. The C program of each row ran there and here: published CPU time ÷ time here is how much slower that machine is, and Fly's time times that factor is an estimate of Fly there. Programs that use several cores there are compared by their CPU time.

| Program | C published | C here | Machine factor | Fly here | Fly estimated there | Java published | Fly there ÷ C there | Fly there ÷ Java there |
|---|---|---:|---:|---:|---:|---|---:|---:|
| n-body | C gcc #9: 2.10 s (CPU 2.10 s) | 1.91 s | 1.10 | 2.00 s | 2.20 s | Java naot #4: 6.02 s (CPU 6.02 s) | 1.05 | 0.37 |
| spectral-norm | C gcc #8: 5.41 s (CPU 5.40 s) | 1.41 s | 3.82 | 2.34 s | 8.94 s | Java naot #8: 5.35 s (CPU 5.34 s) | 1.66 | 1.67 |
| fannkuch-redux | C gcc #4: 14.05 s (CPU 14.04 s) | 13.41 s | 1.05 | 33.27 s | 34.84 s | Java naot #3: 34.41 s (CPU 34.40 s) | 2.48 | 1.01 |
| mandelbrot | C gcc #8: 25.17 s (CPU 25.16 s) | 21.32 s | 1.18 | 22.64 s | 26.72 s | Java naot #8: 28.57 s (CPU 28.56 s) | 1.06 | 0.94 |
| fasta | C gcc #3: 0.79 s (CPU 0.78 s) | 0.97 s | 0.81 | 1.29 s | 1.04 s | Java naot #4: 3.26 s (CPU 3.26 s) | 1.34 | 0.32 |
| k-nucleotide | C gcc: 3.58 s (CPU 11.88 s) | 6.22 s | 1.91 | 15.67 s | 29.95 s | Java naot #8: 85.57 s (CPU 86.86 s) | 2.52 | 0.34 |
| regex-redux | C gcc #5: 0.81 s (CPU 2.04 s) | 2.63 s | 0.78 | 4.94 s | 3.83 s | Java naot #6: 7.66 s (CPU 21.92 s) | 1.88 | 0.17 |

Geometric mean of the machine factors: 1.30. Published results read on 2026-12-17.

| Language | Version | Options |
|---|---|---|
| Fly 0.25.0 | fly 0.25.0 | -O2 (every run-time check on) |
| C gcc | gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0 | the published make line, -O3 -march=ivybridge |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options (HotSpot) |

### Are We Fast Yet

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), each run by its harness at the sizes of its configuration: the median time of one iteration, the result checked by the harness. Fly beside the Java version, measured after warmup as the published results are.

INTEL(R) XEON(R) PLATINUM 8573C, 4 cores, Linux-7.0.0-1024-azure-x86_64-with-glibc2.43; 2026-12-29 11:47 UTC.
Median of 2 runs; the medians of two runs differ by 9.9% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly per iteration | Java per iteration | Fly ÷ Java | Crystal ÷ Java (published) | Node.js ÷ Java (published) | Fly memory |
|---|---:|---:|---:|---:|---:|---:|---:|
| Bounce | 1500 | 18.7 ms | 13.3 ms | 1.41 | 1.27 | 12.25 | 23 MB |
| CD | 250 | 48.4 ms | 37.3 ms | 1.30 | 4.18 | 2.46 | 23 MB |
| DeltaBlue | 12000 | 19.1 ms | 14.6 ms | 1.31 | 1.55 | 3.93 | 23 MB |
| Havlak | 1500 | 138.5 ms | 44.3 ms | 3.12 | 6.79 | 10.24 | 23 MB |
| Json | 100 | 64.7 ms | 66.8 ms | 0.97 | 1.70 | 1.14 | 23 MB |
| List | 1500 | 26.5 ms | 35.2 ms | 0.75 | 0.96 | 2.25 | 23 MB |
| Mandelbrot | 500 | 45.3 ms | 52.4 ms | 0.87 | 1.10 | 1.14 | 23 MB |
| NBody | 250000 | 13.3 ms | 15.6 ms | 0.86 | 0.97 | 1.62 | 23 MB |
| Permute | 1000 | 35.5 ms | 24.5 ms | 1.45 | 2.37 | 2.13 | 23 MB |
| Queens | 1000 | 23.2 ms | 18.7 ms | 1.24 | 1.74 | 2.62 | 23 MB |
| Richards | 100 | 72.7 ms | 74.7 ms | 0.97 | 0.79 | 4.12 | 23 MB |
| Sieve | 3000 | 37.7 ms | 25.6 ms | 1.48 | 1.41 | 3.61 | 23 MB |
| Storage | 1000 | 214.6 ms | 62.9 ms | 3.41 | 8.90 | 2.03 | 23 MB |
| Towers | 600 | 25.4 ms | 23.7 ms | 1.07 | 1.43 | 2.89 | 23 MB |

**Against the published results.** Geometric mean over Java (Java = 1.00): Fly 1.30 here; published in 2016 (https://github.com/smarr/are-we-fast-yet/blob/master/docs/performance.md, Java 1.8 at peak performance): Crystal 1.85, SOMns 2.00, TruffleSOM 2.20, Graal.js 2.23, JRuby+Truffle 2.36, Node.js 2.89, JRuby 12.83, Rubinius 25.09, MRI 45.62.

| Language | Version | Options |
|---|---|---|
| Fly 0.25.0 | fly 0.25.0 | -O2 (every run-time check on) |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | the Java harness of Are We Fast Yet, 100 iterations, the second half counted (after warmup) |

## Fly 0.25.0 on Windows

### Fly against other languages

AMD EPYC 9V74 80-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-29 11:48 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 4.3% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.25.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 0.20 s (0.5×) | 0.42 s | 0.13 s (0.3×) | 0.45 s (1.1×) | 1.74 s (4.2×) | 3.16 s (7.6×) |
| map | 0.12 s (0.7×) | 0.18 s | 0.33 s (1.8×) | 0.20 s (1.1×) | 0.24 s (1.4×) | 0.73 s (4.1×) |
| strings | 0.14 s (0.8×) | 0.18 s | 0.07 s (0.4×) | 0.10 s (0.6×) | 0.28 s (1.5×) | 0.61 s (3.4×) |
| objects | 0.32 s (0.6×) | 0.55 s | 0.58 s (1.0×) | 0.31 s (0.6×) | 0.16 s (0.3×) | 2.84 s (5.1×) |

**Peak memory**

| Program | Fly 0.25.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 37 MB | 32 MB | 36 MB | 89 MB | 240 MB | 236 MB |
| map | 13 MB | 12 MB | 11 MB | 18 MB | 114 MB | 20 MB |
| strings | 64 MB | 60 MB | 33 MB | 48 MB | 222 MB | 165 MB |
| objects | 12 MB | 11 MB | 12 MB | 30 MB | 195 MB | 23 MB |

**Executable size**

| Program | Fly 0.25.0 | C++ | Rust | Go |
|---|---:|---:|---:|---:|
| list | 89 KB | 262 KB | 132 KB | 2470 KB |
| map | 119 KB | 265 KB | 132 KB | 2458 KB |
| strings | 104 KB | 268 KB | 133 KB | 2482 KB |
| objects | 74 KB | 261 KB | 128 KB | 2457 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.25.0 | fly 0.25.0 | -O2 (every run-time check on) |
| C++ | Microsoft (R) C/C++ Optimizing Compiler Version 19.52.37032 for x64 | /O2 /EHsc |
| Rust | rustc 1.101.0 (4fe83d837 2026-12-22) | rustc -O (opt-level 2: no overflow check) |
| Go | go version go1.27.5 windows/amd64 | go build, default options |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |
| Python | Python 3.13.17 | CPython, default options |

Every program printed the same line in every language:

- `list n=5000000 checksum=671401124`
- `map words=2000000 distinct=100000 squares=41998746`
- `strings bytes=13778402 lines=1000000 sum=500395200111`
- `objects depth=16 nodes=14985902`

### Larger programs

Programs that do several things at once, on several threads: the time is the one of the clock, with every core of the machine free to work.

AMD EPYC 7763 64-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-29 11:48 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 2.9% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.25.0 | C++ | Rust | Go | Java |
|---|---:|---:|---:|---:|---:|
| words | 0.85 s (1.0×) | 0.89 s | 0.78 s (0.9×) | 0.74 s (0.8×) | 1.18 s (1.3×) |
| rows | 0.56 s (0.3×) | 1.96 s | 0.64 s (0.3×) | 0.80 s (0.4×) | 1.05 s (0.5×) |

**Peak memory**

| Program | Fly 0.25.0 | C++ | Rust | Go | Java |
|---|---:|---:|---:|---:|---:|
| words | 75 MB | 89 MB | 63 MB | 189 MB | 605 MB |
| rows | 9 MB | 8 MB | 8 MB | 23 MB | 320 MB |

**Executable size**

| Program | Fly 0.25.0 | C++ | Rust | Go |
|---|---:|---:|---:|---:|
| words | 204 KB | 276 KB | 215 KB | 2486 KB |
| rows | 218 KB | 250 KB | 201 KB | 2676 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.25.0 | fly 0.25.0 | -O2 (every run-time check on) |
| C++ | Microsoft (R) C/C++ Optimizing Compiler Version 19.52.37032 for x64 | /O2 /EHsc |
| Rust | rustc 1.101.0 (4fe83d837 2026-12-22) | rustc -O (opt-level 2: no overflow check) |
| Go | go version go1.27.5 windows/amd64 | go build, default options |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |

Every program printed the same line in every language:

- `words texts=400 words=8000000 distinct=200000 squares=327992998`
- `{Station 000=-99.9/0.1/99.9, Station 001=-99.9/-0.5/99.9, Station 002=-99.9/0.2/99.9, Station 003=-9… (11729 characters, SHA-256 302116a7f4b418c5…)`

### The Benchmarks Game

The programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/) at the sizes of its published results: Fly beside the C and Java programs of the Benchmarks Game that ran fastest there on one core, every output checked by its SHA-256.

INTEL(R) XEON(R) PLATINUM 8573C, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-29 11:51 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 3.8% at most (margin 10.0%). Memory: median.

| Program | Size | Fly | Fly memory |
|---|---:|---:|---:|
| n-body | 50 000 000 | 2.13 s | 4 MB |
| spectral-norm | 5 500 | 2.16 s | 4 MB |
| fannkuch-redux | 12 | 43.02 s | 4 MB |
| mandelbrot | 16 000 | 17.72 s | 4 MB |
| fasta | 25 000 000 | 1.27 s | 4 MB |
| k-nucleotide | fasta 25 000 000 | 16.13 s | 380 MB |
| regex-redux | fasta 5 000 000 | 5.59 s | 245 MB |

| Language | Version | Options |
|---|---|---|
| Fly 0.25.0 | fly 0.25.0 | -O2 (every run-time check on) |

### Are We Fast Yet

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), each run by its harness at the sizes of its configuration: the median time of one iteration, the result checked by the harness. Fly beside the Java version, measured after warmup as the published results are.

AMD EPYC 7763 64-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-29 11:47 UTC.
Median of 2 runs; the medians of two runs differ by 52.4% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly per iteration | Java per iteration | Fly ÷ Java | Crystal ÷ Java (published) | Node.js ÷ Java (published) | Fly memory |
|---|---:|---:|---:|---:|---:|---:|---:|
| Bounce | 1500 | 20.2 ms | 16.9 ms | 1.19 | 1.27 | 12.25 | 4 MB |
| CD | 250 | 59.8 ms | 37.9 ms | 1.58 | 4.18 | 2.46 | 5 MB |
| DeltaBlue | 12000 | 28.2 ms | 14.8 ms | 1.90 | 1.55 | 3.93 | 12 MB |
| Havlak | 1500 | 158.6 ms | 43.8 ms | 3.62 | 6.79 | 10.24 | 11 MB |
| Json | 100 | 93.6 ms | 83.1 ms | 1.13 | 1.70 | 1.14 | 5 MB |
| List | 1500 | 39.3 ms | 36.4 ms | 1.08 | 0.96 | 2.25 | 4 MB |
| Mandelbrot | 500 | 43.2 ms | 43.1 ms | 1.00 | 1.10 | 1.14 | 5 MB |
| NBody | 250000 | 17.6 ms | 19.4 ms | 0.90 | 0.97 | 1.62 | 4 MB |
| Permute | 1000 | 54.8 ms | 29.1 ms | 1.88 | 2.37 | 2.13 | 4 MB |
| Queens | 1000 | 24.9 ms | 19.3 ms | 1.29 | 1.74 | 2.62 | 4 MB |
| Richards | 100 | 88.8 ms | 75.6 ms | 1.17 | 0.79 | 4.12 | 5 MB |
| Sieve | 3000 | 37.8 ms | 38.3 ms | 0.99 | 1.41 | 3.61 | 5 MB |
| Storage | 1000 | 281.4 ms | 36.7 ms | 7.67 | 8.90 | 2.03 | 5 MB |
| Towers | 600 | 36.2 ms | 25.3 ms | 1.43 | 1.43 | 2.89 | 4 MB |

**Against the published results.** Geometric mean over Java (Java = 1.00): Fly 1.55 here; published in 2016 (https://github.com/smarr/are-we-fast-yet/blob/master/docs/performance.md, Java 1.8 at peak performance): Crystal 1.85, SOMns 2.00, TruffleSOM 2.20, Graal.js 2.23, JRuby+Truffle 2.36, Node.js 2.89, JRuby 12.83, Rubinius 25.09, MRI 45.62.

| Language | Version | Options |
|---|---|---|
| Fly 0.25.0 | fly 0.25.0 | -O2 (every run-time check on) |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | the Java harness of Are We Fast Yet, 100 iterations, the second half counted (after warmup) |
