+++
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

## Fly 0.23.0 on Linux

### Fly against other languages

AMD EPYC 7763 64-Core Processor, 4 cores, Linux-7.0.0-1020-azure-x86_64-with-glibc2.43; 2026-12-17 19:35 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 6.2% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 0.79 s (1.8×) | 0.43 s | 0.15 s (0.3×) | 0.57 s (1.3×) | 2.22 s (5.1×) | 3.79 s (8.8×) |
| map | 0.28 s (1.3×) | 0.21 s | 0.24 s (1.1×) | 0.23 s (1.1×) | 0.30 s (1.4×) | 0.96 s (4.5×) |
| strings | 0.22 s (1.3×) | 0.17 s | 0.08 s (0.5×) | 0.17 s (1.0×) | 0.34 s (2.0×) | 0.86 s (5.0×) |
| objects | 0.95 s (2.2×) | 0.44 s | 0.53 s (1.2×) | 0.41 s (0.9×) | 0.22 s (0.5×) | 3.86 s (8.9×) |

**Peak memory**

| Program | Fly 0.23.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 23 MB | 35 MB | 23 MB | 126 MB | 242 MB | 229 MB |
| map | 23 MB | 23 MB | 23 MB | 23 MB | 114 MB | 23 MB |
| strings | 62 MB | 56 MB | 31 MB | 50 MB | 219 MB | 160 MB |
| objects | 23 MB | 23 MB | 23 MB | 23 MB | 194 MB | 23 MB |

**Executable size**

| Program | Fly 0.23.0 | C++ | Rust | Go |
|---|---:|---:|---:|---:|
| list | 83 KB | 17 KB | 4393 KB | 2322 KB |
| map | 118 KB | 18 KB | 4413 KB | 2309 KB |
| strings | 96 KB | 26 KB | 4396 KB | 2333 KB |
| objects | 60 KB | 24 KB | 4390 KB | 2309 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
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

### The Benchmarks Game

The programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/) at the sizes of its published results: Fly beside the C and Java programs of the Benchmarks Game that ran fastest there on one core, every output checked by its SHA-256. Every program is bound to one core (`taskset`).

Intel(R) Xeon(R) 6975P-C, 4 cores, Linux-7.0.0-1021-aws-x86_64-with-glibc2.43; 2026-12-17 19:49 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 5.4% at most (margin 10.0%). Memory: median.

| Program | Size | Fly | C gcc | Java | Fly ÷ C | Fly ÷ Java | Fly memory |
|---|---:|---:|---:|---:|---:|---:|
| n-body | 50 000 000 | 2.77 s | 1.46 s | 2.41 s | 1.90 | 1.15 | 25 MB |
| spectral-norm | 5 500 | 9.08 s | 0.87 s | 2.23 s | 10.43 | 4.08 | 25 MB |
| fannkuch-redux | 12 | 26.99 s | 11.69 s | 25.18 s | 2.31 | 1.07 | 25 MB |
| mandelbrot | 16 000 | 12.94 s | 12.98 s | 13.64 s | 1.00 | 0.95 | 25 MB |
| fasta | 25 000 000 | 4.12 s | 0.80 s | 2.58 s | 5.16 | 1.60 | 25 MB |
| k-nucleotide | fasta 25 000 000 | 20.52 s | 4.97 s | 67.53 s | 4.12 | 0.30 | 364 MB |
| regex-redux | fasta 5 000 000 | 17.01 s | 2.12 s | 9.01 s | 8.04 | 1.89 | 236 MB |

**Against the published results.** The Benchmarks Game measures on Intel i5-3330, 4 cores at 3.0 GHz, Ubuntu 24.04. The C program of each row ran there and here: published CPU time ÷ time here is how much slower that machine is, and Fly's time times that factor is an estimate of Fly there. Programs that use several cores there are compared by their CPU time.

| Program | C published | C here | Machine factor | Fly here | Fly estimated there | Java published | Fly there ÷ C there | Fly there ÷ Java there |
|---|---|---:|---:|---:|---:|---|---:|---:|
| n-body | C gcc #9: 2.10 s (CPU 2.10 s) | 1.46 s | 1.44 | 2.77 s | 3.98 s | Java naot #4: 6.02 s (CPU 6.02 s) | 1.90 | 0.66 |
| spectral-norm | C gcc #8: 5.41 s (CPU 5.40 s) | 0.87 s | 6.20 | 9.08 s | 56.32 s | Java naot #8: 5.35 s (CPU 5.34 s) | 10.43 | 10.55 |
| fannkuch-redux | C gcc #4: 14.05 s (CPU 14.04 s) | 11.69 s | 1.20 | 26.99 s | 32.41 s | Java naot #3: 34.41 s (CPU 34.40 s) | 2.31 | 0.94 |
| mandelbrot | C gcc #8: 25.17 s (CPU 25.16 s) | 12.98 s | 1.94 | 12.94 s | 25.07 s | Java naot #8: 28.57 s (CPU 28.56 s) | 1.00 | 0.88 |
| fasta | C gcc #3: 0.79 s (CPU 0.78 s) | 0.80 s | 0.98 | 4.12 s | 4.03 s | Java naot #4: 3.26 s (CPU 3.26 s) | 5.16 | 1.23 |
| k-nucleotide | C gcc: 3.58 s (CPU 11.88 s) | 4.97 s | 2.39 | 20.52 s | 48.99 s | Java naot #8: 85.57 s (CPU 86.86 s) | 4.12 | 0.56 |
| regex-redux | C gcc #5: 0.81 s (CPU 2.04 s) | 2.12 s | 0.96 | 17.01 s | 16.40 s | Java naot #6: 7.66 s (CPU 21.92 s) | 8.04 | 0.75 |

Geometric mean of the machine factors: 1.73. Published results read on 2026-12-17.

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| C gcc | gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0 | the published make line, -O3 -march=ivybridge |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options (HotSpot) |

### Are We Fast Yet

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), each run by its harness at the sizes of its configuration: the median time of one iteration, the result checked by the harness. Fly beside the Java version, measured after warmup as the published results are.

AMD EPYC 7763 64-Core Processor, 4 cores, Linux-7.0.0-1024-azure-x86_64-with-glibc2.43; 2026-12-17 19:34 UTC.
Median of 2 runs; the medians of two runs differ by 3.8% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly per iteration | Java per iteration | Fly ÷ Java | Crystal ÷ Java (published) | Node.js ÷ Java (published) | Fly memory |
|---|---:|---:|---:|---:|---:|---:|---:|
| Bounce | 1500 | 119.0 ms | 17.1 ms | 6.96 | 1.27 | 12.25 | 23 MB |
| CD | 250 | 93.3 ms | 37.0 ms | 2.52 | 4.18 | 2.46 | 23 MB |
| DeltaBlue | 12000 | 58.7 ms | 12.1 ms | 4.83 | 1.55 | 3.93 | 23 MB |
| Havlak | 1500 | 627.0 ms | 43.1 ms | 14.54 | 6.79 | 10.24 | 23 MB |
| Json | 100 | 120.4 ms | 81.9 ms | 1.47 | 1.70 | 1.14 | 23 MB |
| List | 1500 | 38.1 ms | 32.4 ms | 1.18 | 0.96 | 2.25 | 23 MB |
| Mandelbrot | 500 | 43.0 ms | 42.9 ms | 1.00 | 1.10 | 1.14 | 23 MB |
| NBody | 250000 | 27.3 ms | 19.3 ms | 1.41 | 0.97 | 1.62 | 23 MB |
| Permute | 1000 | 71.4 ms | 28.2 ms | 2.53 | 2.37 | 2.13 | 23 MB |
| Queens | 1000 | 39.9 ms | 18.9 ms | 2.12 | 1.74 | 2.62 | 23 MB |
| Richards | 100 | 183.6 ms | 76.1 ms | 2.41 | 0.79 | 4.12 | 23 MB |
| Sieve | 3000 | 50.1 ms | 31.3 ms | 1.60 | 1.41 | 3.61 | 23 MB |
| Storage | 1000 | 655.8 ms | 36.1 ms | 18.15 | 8.90 | 2.03 | 23 MB |
| Towers | 600 | 54.1 ms | 24.8 ms | 2.18 | 1.43 | 2.89 | 23 MB |

**Against the published results.** Geometric mean over Java (Java = 1.00): Fly 2.86 here; published in 2016 (https://github.com/smarr/are-we-fast-yet/blob/master/docs/performance.md, Java 1.8 at peak performance): Crystal 1.85, SOMns 2.00, TruffleSOM 2.20, Graal.js 2.23, JRuby+Truffle 2.36, Node.js 2.89, JRuby 12.83, Rubinius 25.09, MRI 45.62.

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | the Java harness of Are We Fast Yet, 100 iterations, the second half counted (after warmup) |

## Fly 0.23.0 on Windows

### Fly against other languages

AMD EPYC 9V74 80-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 19:36 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 57.4% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 0.64 s (1.5×) | 0.41 s | 0.13 s (0.3×) | 0.45 s (1.1×) | 1.85 s (4.5×) | 3.42 s (8.2×) |
| map | 0.35 s (1.9×) | 0.18 s | 0.34 s (1.9×) | 0.21 s (1.1×) | 0.30 s (1.6×) | 0.79 s (4.4×) |
| strings | 0.33 s (1.8×) | 0.18 s | 0.07 s (0.4×) | 0.11 s (0.6×) | 0.28 s (1.6×) | 0.61 s (3.5×) |
| objects | 1.01 s (1.8×) | 0.56 s | 0.59 s (1.1×) | 0.31 s (0.6×) | 0.16 s (0.3×) | 2.85 s (5.1×) |

**Peak memory**

| Program | Fly 0.23.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 37 MB | 32 MB | 36 MB | 77 MB | 241 MB | 237 MB |
| map | 16 MB | 12 MB | 11 MB | 18 MB | 113 MB | 20 MB |
| strings | 63 MB | 60 MB | 33 MB | 49 MB | 222 MB | 165 MB |
| objects | 12 MB | 11 MB | 12 MB | 25 MB | 195 MB | 23 MB |

**Executable size**

| Program | Fly 0.23.0 | C++ | Rust | Go |
|---|---:|---:|---:|---:|
| list | 96 KB | 262 KB | 132 KB | 2470 KB |
| map | 126 KB | 265 KB | 134 KB | 2458 KB |
| strings | 109 KB | 268 KB | 134 KB | 2482 KB |
| objects | 77 KB | 261 KB | 130 KB | 2457 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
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

### The Benchmarks Game

The programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/) at the sizes of its published results: Fly beside the C and Java programs of the Benchmarks Game that ran fastest there on one core, every output checked by its SHA-256.

AMD EPYC 7763 64-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 19:41 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 1.3% at most (margin 10.0%). Memory: median.

| Program | Size | Fly | Fly memory |
|---|---:|---:|---:|
| n-body | 50 000 000 | 5.46 s | 4 MB |
| spectral-norm | 5 500 | 4.59 s | 4 MB |
| fannkuch-redux | 12 | 31.89 s | 4 MB |
| mandelbrot | 16 000 | 17.95 s | 4 MB |
| fasta | 25 000 000 | 5.71 s | 4 MB |
| k-nucleotide | fasta 25 000 000 | 39.17 s | 380 MB |
| regex-redux | fasta 5 000 000 | 30.44 s | 245 MB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |

### Are We Fast Yet

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), each run by its harness at the sizes of its configuration: the median time of one iteration, the result checked by the harness. Fly beside the Java version, measured after warmup as the published results are.

AMD EPYC 9V74 80-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 19:34 UTC.
Median of 2 runs; the medians of two runs differ by 13.8% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly per iteration | Java per iteration | Fly ÷ Java | Crystal ÷ Java (published) | Node.js ÷ Java (published) | Fly memory |
|---|---:|---:|---:|---:|---:|---:|---:|
| Bounce | 1500 | 111.9 ms | 12.9 ms | 8.69 | 1.27 | 12.25 | 4 MB |
| CD | 250 | 104.7 ms | 30.7 ms | 3.41 | 4.18 | 2.46 | 5 MB |
| DeltaBlue | 12000 | 67.2 ms | 12.5 ms | 5.38 | 1.55 | 3.93 | 13 MB |
| Havlak | 1500 | 661.8 ms | 34.1 ms | 19.40 | 6.79 | 10.24 | 13 MB |
| Json | 100 | 217.7 ms | 57.2 ms | 3.81 | 1.70 | 1.14 | 5 MB |
| List | 1500 | 45.7 ms | 25.0 ms | 1.82 | 0.96 | 2.25 | 4 MB |
| Mandelbrot | 500 | 37.1 ms | 36.8 ms | 1.01 | 1.10 | 1.14 | 5 MB |
| NBody | 250000 | 43.6 ms | 16.1 ms | 2.72 | 0.97 | 1.62 | 4 MB |
| Permute | 1000 | 78.1 ms | 23.3 ms | 3.35 | 2.37 | 2.13 | 4 MB |
| Queens | 1000 | 50.3 ms | 15.4 ms | 3.26 | 1.74 | 2.62 | 4 MB |
| Richards | 100 | 171.5 ms | 60.7 ms | 2.83 | 0.79 | 4.12 | 5 MB |
| Sieve | 3000 | 37.8 ms | 29.0 ms | 1.31 | 1.41 | 3.61 | 5 MB |
| Storage | 1000 | 667.1 ms | 30.0 ms | 22.26 | 8.90 | 2.03 | 5 MB |
| Towers | 600 | 72.2 ms | 20.1 ms | 3.59 | 1.43 | 2.89 | 5 MB |

**Against the published results.** Geometric mean over Java (Java = 1.00): Fly 3.90 here; published in 2016 (https://github.com/smarr/are-we-fast-yet/blob/master/docs/performance.md, Java 1.8 at peak performance): Crystal 1.85, SOMns 2.00, TruffleSOM 2.20, Graal.js 2.23, JRuby+Truffle 2.36, Node.js 2.89, JRuby 12.83, Rubinius 25.09, MRI 45.62.

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | the Java harness of Are We Fast Yet, 100 iterations, the second half counted (after warmup) |
