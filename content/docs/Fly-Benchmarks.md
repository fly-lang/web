+++
title = "Benchmarks"
description = "How fast Fly programs are: against C++, Rust, Go, Java and Python on four programs, and on the Benchmarks Game and Are We Fast Yet beside their C and Java programs and against their published results, measured on Linux, Windows and macOS at each release."
template = "docs-page.html"
weight = 9
+++

# Benchmarks

Each release of Fly is measured in three suites. The numbers inform: no threshold blocks a release. Sources
and method are in [fly-lang/benchmarks](https://github.com/fly-lang/benchmarks); the tables of each version,
with every run to download, are its [releases](https://github.com/fly-lang/benchmarks/releases).

## Fly against other languages

Four programs, the same in Fly, C++, Rust, Go, Java and Python, and Swift on macOS:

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

Intel(R) Xeon(R) 6975P-C, 4 cores, Linux-7.0.0-1021-aws-x86_64-with-glibc2.43; 2026-12-17 20:46 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 2.0% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 0.65 s (1.8×) | 0.37 s | 0.12 s (0.3×) | 0.49 s (1.3×) | 1.66 s (4.4×) | 2.26 s (6.1×) |
| map | 0.26 s (1.0×) | 0.27 s | 0.22 s (0.8×) | 0.24 s (0.9×) | 0.24 s (0.9×) | 0.70 s (2.6×) |
| strings | 0.14 s (1.2×) | 0.11 s | 0.06 s (0.5×) | 0.11 s (1.0×) | 0.24 s (2.2×) | 0.59 s (5.4×) |
| objects | 0.62 s (2.0×) | 0.31 s | 0.34 s (1.1×) | 0.26 s (0.8×) | 0.16 s (0.5×) | 2.50 s (7.9×) |

**Peak memory**

| Program | Fly 0.23.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 23 MB | 35 MB | 23 MB | 97 MB | 242 MB | 229 MB |
| map | 23 MB | 23 MB | 23 MB | 23 MB | 114 MB | 23 MB |
| strings | 62 MB | 56 MB | 31 MB | 44 MB | 215 MB | 160 MB |
| objects | 23 MB | 23 MB | 23 MB | 23 MB | 191 MB | 23 MB |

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

AMD EPYC 7763 64-Core Processor, 4 cores, Linux-7.0.0-1024-azure-x86_64-with-glibc2.43; 2026-12-17 21:03 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 6.7% at most (margin 10.0%). Memory: median.

| Program | Size | Fly | C gcc | Java | Fly ÷ C | Fly ÷ Java | Fly memory |
|---|---:|---:|---:|---:|---:|---:|
| n-body | 50 000 000 | 5.69 s | 1.76 s | 3.76 s | 3.24 | 1.51 | 25 MB |
| spectral-norm | 5 500 | 4.53 s | 1.13 s | 1.84 s | 4.01 | 2.47 | 25 MB |
| fannkuch-redux | 12 | 31.79 s | 15.24 s | 29.47 s | 2.09 | 1.08 | 25 MB |
| mandelbrot | 16 000 | 17.79 s | 18.16 s | 20.07 s | 0.98 | 0.89 | 25 MB |
| fasta | 25 000 000 | 5.02 s | 0.99 s | 3.82 s | 5.05 | 1.31 | 25 MB |
| k-nucleotide | fasta 25 000 000 | 28.97 s | 6.24 s | 62.98 s | 4.64 | 0.46 | 364 MB |
| regex-redux | fasta 5 000 000 | 24.11 s | 2.52 s | 11.72 s | 9.58 | 2.06 | 236 MB |

**Against the published results.** The Benchmarks Game measures on Intel i5-3330, 4 cores at 3.0 GHz, Ubuntu 24.04. The C program of each row ran there and here: published CPU time ÷ time here is how much slower that machine is, and Fly's time times that factor is an estimate of Fly there. Programs that use several cores there are compared by their CPU time.

| Program | C published | C here | Machine factor | Fly here | Fly estimated there | Java published | Fly there ÷ C there | Fly there ÷ Java there |
|---|---|---:|---:|---:|---:|---|---:|---:|
| n-body | C gcc #9: 2.10 s (CPU 2.10 s) | 1.76 s | 1.19 | 5.69 s | 6.80 s | Java naot #4: 6.02 s (CPU 6.02 s) | 3.24 | 1.13 |
| spectral-norm | C gcc #8: 5.41 s (CPU 5.40 s) | 1.13 s | 4.78 | 4.53 s | 21.64 s | Java naot #8: 5.35 s (CPU 5.34 s) | 4.01 | 4.05 |
| fannkuch-redux | C gcc #4: 14.05 s (CPU 14.04 s) | 15.24 s | 0.92 | 31.79 s | 29.28 s | Java naot #3: 34.41 s (CPU 34.40 s) | 2.09 | 0.85 |
| mandelbrot | C gcc #8: 25.17 s (CPU 25.16 s) | 18.16 s | 1.39 | 17.79 s | 24.65 s | Java naot #8: 28.57 s (CPU 28.56 s) | 0.98 | 0.86 |
| fasta | C gcc #3: 0.79 s (CPU 0.78 s) | 0.99 s | 0.79 | 5.02 s | 3.94 s | Java naot #4: 3.26 s (CPU 3.26 s) | 5.05 | 1.21 |
| k-nucleotide | C gcc: 3.58 s (CPU 11.88 s) | 6.24 s | 1.90 | 28.97 s | 55.16 s | Java naot #8: 85.57 s (CPU 86.86 s) | 4.64 | 0.64 |
| regex-redux | C gcc #5: 0.81 s (CPU 2.04 s) | 2.52 s | 0.81 | 24.11 s | 19.55 s | Java naot #6: 7.66 s (CPU 21.92 s) | 9.58 | 0.89 |

Geometric mean of the machine factors: 1.36. Published results read on 2026-12-17.

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| C gcc | gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0 | the published make line, -O3 -march=ivybridge |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options (HotSpot) |

### Are We Fast Yet

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), each run by its harness at the sizes of its configuration: the median time of one iteration, the result checked by the harness. Fly beside the Java version, measured after warmup as the published results are.

AMD EPYC 9V74 80-Core Processor, 4 cores, Linux-7.0.0-1020-azure-x86_64-with-glibc2.43; 2026-12-17 20:45 UTC.
Median of 2 runs; the medians of two runs differ by 15.9% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly per iteration | Java per iteration | Fly ÷ Java | Crystal ÷ Java (published) | Node.js ÷ Java (published) | Fly memory |
|---|---:|---:|---:|---:|---:|---:|---:|
| Bounce | 1500 | 74.3 ms | 12.7 ms | 5.84 | 1.27 | 12.25 | 23 MB |
| CD | 250 | 69.1 ms | 29.1 ms | 2.38 | 4.18 | 2.46 | 23 MB |
| DeltaBlue | 12000 | 45.4 ms | 11.9 ms | 3.82 | 1.55 | 3.93 | 23 MB |
| Havlak | 1500 | 507.2 ms | 33.6 ms | 15.11 | 6.79 | 10.24 | 23 MB |
| Json | 100 | 94.2 ms | 56.7 ms | 1.66 | 1.70 | 1.14 | 23 MB |
| List | 1500 | 28.3 ms | 24.5 ms | 1.15 | 0.96 | 2.25 | 23 MB |
| Mandelbrot | 500 | 37.0 ms | 36.6 ms | 1.01 | 1.10 | 1.14 | 23 MB |
| NBody | 250000 | 21.0 ms | 16.0 ms | 1.31 | 0.97 | 1.62 | 23 MB |
| Permute | 1000 | 48.0 ms | 23.1 ms | 2.07 | 2.37 | 2.13 | 23 MB |
| Queens | 1000 | 28.8 ms | 15.2 ms | 1.89 | 1.74 | 2.62 | 23 MB |
| Richards | 100 | 133.9 ms | 61.5 ms | 2.18 | 0.79 | 4.12 | 23 MB |
| Sieve | 3000 | 41.7 ms | 20.8 ms | 2.01 | 1.41 | 3.61 | 23 MB |
| Storage | 1000 | 520.6 ms | 28.4 ms | 18.33 | 8.90 | 2.03 | 23 MB |
| Towers | 600 | 44.7 ms | 20.5 ms | 2.18 | 1.43 | 2.89 | 23 MB |

**Against the published results.** Geometric mean over Java (Java = 1.00): Fly 2.75 here; published in 2016 (https://github.com/smarr/are-we-fast-yet/blob/master/docs/performance.md, Java 1.8 at peak performance): Crystal 1.85, SOMns 2.00, TruffleSOM 2.20, Graal.js 2.23, JRuby+Truffle 2.36, Node.js 2.89, JRuby 12.83, Rubinius 25.09, MRI 45.62.

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | the Java harness of Are We Fast Yet, 100 iterations, the second half counted (after warmup) |

## Fly 0.23.0 on Windows

### Fly against other languages

AMD EPYC 9V74 80-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 20:48 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 5.3% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 0.63 s (1.5×) | 0.42 s | 0.13 s (0.3×) | 0.45 s (1.1×) | 1.86 s (4.5×) | 3.34 s (8.0×) |
| map | 0.36 s (2.0×) | 0.18 s | 0.34 s (1.8×) | 0.21 s (1.1×) | 0.27 s (1.5×) | 0.78 s (4.3×) |
| strings | 0.34 s (1.8×) | 0.19 s | 0.07 s (0.4×) | 0.10 s (0.5×) | 0.28 s (1.5×) | 0.62 s (3.3×) |
| objects | 1.01 s (1.8×) | 0.55 s | 0.59 s (1.1×) | 0.31 s (0.6×) | 0.17 s (0.3×) | 2.85 s (5.1×) |

**Peak memory**

| Program | Fly 0.23.0 | C++ | Rust | Go | Java | Python |
|---|---:|---:|---:|---:|---:|---:|
| list | 37 MB | 32 MB | 36 MB | 100 MB | 240 MB | 237 MB |
| map | 16 MB | 12 MB | 11 MB | 18 MB | 113 MB | 20 MB |
| strings | 63 MB | 60 MB | 33 MB | 51 MB | 222 MB | 165 MB |
| objects | 12 MB | 11 MB | 12 MB | 26 MB | 195 MB | 23 MB |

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

AMD EPYC 9V74 80-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 20:51 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 2.8% at most (margin 10.0%). Memory: median.

| Program | Size | Fly | Fly memory |
|---|---:|---:|---:|
| n-body | 50 000 000 | 8.99 s | 4 MB |
| spectral-norm | 5 500 | 3.68 s | 4 MB |
| fannkuch-redux | 12 | 30.24 s | 4 MB |
| mandelbrot | 16 000 | 15.19 s | 4 MB |
| fasta | 25 000 000 | 4.64 s | 4 MB |
| k-nucleotide | fasta 25 000 000 | 37.39 s | 380 MB |
| regex-redux | fasta 5 000 000 | 23.52 s | 245 MB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |

### Are We Fast Yet

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), each run by its harness at the sizes of its configuration: the median time of one iteration, the result checked by the harness. Fly beside the Java version, measured after warmup as the published results are.

AMD EPYC 9V74 80-Core Processor, 4 cores, Windows-2025Server-10.0.26100-SP0; 2026-12-17 20:45 UTC.
Median of 2 runs; the medians of two runs differ by 11.8% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly per iteration | Java per iteration | Fly ÷ Java | Crystal ÷ Java (published) | Node.js ÷ Java (published) | Fly memory |
|---|---:|---:|---:|---:|---:|---:|---:|
| Bounce | 1500 | 113.3 ms | 13.2 ms | 8.60 | 1.27 | 12.25 | 5 MB |
| CD | 250 | 103.6 ms | 30.2 ms | 3.43 | 4.18 | 2.46 | 5 MB |
| DeltaBlue | 12000 | 68.4 ms | 12.5 ms | 5.46 | 1.55 | 3.93 | 13 MB |
| Havlak | 1500 | 645.5 ms | 34.2 ms | 18.85 | 6.79 | 10.24 | 13 MB |
| Json | 100 | 215.0 ms | 55.9 ms | 3.85 | 1.70 | 1.14 | 5 MB |
| List | 1500 | 44.2 ms | 24.9 ms | 1.78 | 0.96 | 2.25 | 4 MB |
| Mandelbrot | 500 | 37.1 ms | 36.7 ms | 1.01 | 1.10 | 1.14 | 4 MB |
| NBody | 250000 | 43.6 ms | 16.1 ms | 2.72 | 0.97 | 1.62 | 4 MB |
| Permute | 1000 | 78.1 ms | 23.4 ms | 3.33 | 2.37 | 2.13 | 4 MB |
| Queens | 1000 | 50.4 ms | 16.4 ms | 3.08 | 1.74 | 2.62 | 4 MB |
| Richards | 100 | 180.8 ms | 61.0 ms | 2.96 | 0.79 | 4.12 | 4 MB |
| Sieve | 3000 | 37.9 ms | 29.1 ms | 1.30 | 1.41 | 3.61 | 5 MB |
| Storage | 1000 | 693.1 ms | 28.9 ms | 24.00 | 8.90 | 2.03 | 5 MB |
| Towers | 600 | 71.7 ms | 20.1 ms | 3.57 | 1.43 | 2.89 | 4 MB |

**Against the published results.** Geometric mean over Java (Java = 1.00): Fly 3.91 here; published in 2016 (https://github.com/smarr/are-we-fast-yet/blob/master/docs/performance.md, Java 1.8 at peak performance): Crystal 1.85, SOMns 2.00, TruffleSOM 2.20, Graal.js 2.23, JRuby+Truffle 2.36, Node.js 2.89, JRuby 12.83, Rubinius 25.09, MRI 45.62.

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | the Java harness of Are We Fast Yet, 100 iterations, the second half counted (after warmup) |

## Fly 0.23.0 on macOS

### Fly against other languages

Apple M1 (Virtual), 3 cores, macOS-26.7.3-arm64-arm-64bit-Mach-O; 2026-12-17 20:51 UTC.
Shortest of 2 rounds of 5 runs; the shortest runs of two rounds differ by 45.3% at most (margin 10.0%). Memory: median.

**Time (× C++)**

| Program | Fly 0.23.0 | C++ | Rust | Go | Swift | Java | Python |
|---|---:|---:|---:|---:|---:|---:|---:|
| list | 0.77 s (4.5×) | 0.17 s | 0.12 s (0.7×) | 0.46 s (2.7×) | 0.46 s (2.7×) | 1.75 s (10.3×) | 2.93 s (17.2×) |
| map | 0.32 s (2.1×) | 0.15 s | 0.25 s (1.7×) | 0.22 s (1.5×) | 0.17 s (1.1×) | 0.22 s (1.4×) | 0.75 s (5.0×) |
| strings | 0.21 s (1.6×) | 0.14 s | 0.06 s (0.5×) | 0.10 s (0.8×) | 0.49 s (3.6×) | 0.25 s (1.8×) | 0.55 s (4.1×) |
| objects | 0.63 s (2.1×) | 0.30 s | 0.31 s (1.0×) | 0.22 s (0.7×) | 0.55 s (1.8×) | 0.14 s (0.5×) | 2.90 s (9.6×) |

**Peak memory**

| Program | Fly 0.23.0 | C++ | Rust | Go | Swift | Java | Python |
|---|---:|---:|---:|---:|---:|---:|---:|
| list | 23 MB | 52 MB | 23 MB | 142 MB | 88 MB | 241 MB | 244 MB |
| map | 13 MB | 8 MB | 11 MB | 15 MB | 14 MB | 125 MB | 26 MB |
| strings | 63 MB | 64 MB | 32 MB | 52 MB | 97 MB | 199 MB | 167 MB |
| objects | 9 MB | 5 MB | 6 MB | 15 MB | 10 MB | 324 MB | 26 MB |

**Executable size**

| Program | Fly 0.23.0 | C++ | Rust | Go | Swift |
|---|---:|---:|---:|---:|---:|
| list | 117 KB | 36 KB | 478 KB | 2391 KB | 52 KB |
| map | 148 KB | 38 KB | 480 KB | 2373 KB | 53 KB |
| strings | 136 KB | 38 KB | 480 KB | 2390 KB | 56 KB |
| objects | 93 KB | 35 KB | 462 KB | 2373 KB | 52 KB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| C++ | Apple clang version 21.0.0 (clang-2100.1.1.101) | -O2 -std=c++17 |
| Rust | rustc 1.100.1 (20ddd0171 2026-11-25) | rustc -O (opt-level 2: no overflow check) |
| Go | go version go1.27.5 darwin/arm64 | go build, default options |
| Swift | Apple Swift version 6.3.3 (swiftlang-6.3.3.1.3 clang-2100.1.1.101) | swiftc -O (overflow checked) |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | javac; java with default options |
| Python | Python 3.13.17 | CPython, default options |

Every program printed the same line in every language:

- `list n=5000000 checksum=671401124`
- `map words=2000000 distinct=100000 squares=41998746`
- `strings bytes=13778402 lines=1000000 sum=500395200111`
- `objects depth=16 nodes=14985902`

### The Benchmarks Game

The programs of [The Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/) at the sizes of its published results: Fly beside the C and Java programs of the Benchmarks Game that ran fastest there on one core, every output checked by its SHA-256.

Apple M1 (Virtual), 3 cores, macOS-26.7.3-arm64-arm-64bit-Mach-O; 2026-12-17 21:14 UTC.
Shortest of 2 rounds of 2 runs; the shortest runs of two rounds differ by 30.3% at most (margin 10.0%). Memory: median.

| Program | Size | Fly | Fly memory |
|---|---:|---:|---:|
| n-body | 50 000 000 | 3.64 s | 1 MB |
| spectral-norm | 5 500 | 2.08 s | 2 MB |
| fannkuch-redux | 12 | 27.66 s | 1 MB |
| mandelbrot | 16 000 | 16.25 s | 1 MB |
| fasta | 25 000 000 | 4.76 s | 2 MB |
| k-nucleotide | fasta 25 000 000 | 22.60 s | 367 MB |
| regex-redux | fasta 5 000 000 | 17.81 s | 390 MB |

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |

### Are We Fast Yet

The benchmarks of [Are We Fast Yet](https://github.com/smarr/are-we-fast-yet), each run by its harness at the sizes of its configuration: the median time of one iteration, the result checked by the harness. Fly beside the Java version, measured after warmup as the published results are.

Apple M1 (Virtual), 3 cores, macOS-26.7.3-arm64-arm-64bit-Mach-O; 2026-12-17 21:35 UTC.
Median of 2 runs; the medians of two runs differ by 110.4% at most (margin 10.0%). Memory: median.

| Benchmark | Inner iterations | Fly per iteration | Java per iteration | Fly ÷ Java | Crystal ÷ Java (published) | Node.js ÷ Java (published) | Fly memory |
|---|---:|---:|---:|---:|---:|---:|---:|
| Bounce | 1500 | 139.0 ms | 16.6 ms | 8.39 | 1.27 | 12.25 | 2 MB |
| CD | 250 | 96.2 ms | 40.9 ms | 2.35 | 4.18 | 2.46 | 3 MB |
| DeltaBlue | 12000 | 50.4 ms | 16.4 ms | 3.07 | 1.55 | 3.93 | 10 MB |
| Havlak | 1500 | 487.5 ms | 59.2 ms | 8.23 | 6.79 | 10.24 | 10 MB |
| Json | 100 | 180.2 ms | 69.3 ms | 2.60 | 1.70 | 1.14 | 3 MB |
| List | 1500 | 33.8 ms | 25.2 ms | 1.34 | 0.96 | 2.25 | 2 MB |
| Mandelbrot | 500 | 48.6 ms | 51.8 ms | 0.94 | 1.10 | 1.14 | 2 MB |
| NBody | 250000 | 24.0 ms | 22.7 ms | 1.06 | 0.97 | 1.62 | 2 MB |
| Permute | 1000 | 68.1 ms | 31.7 ms | 2.15 | 2.37 | 2.13 | 2 MB |
| Queens | 1000 | 36.1 ms | 18.5 ms | 1.95 | 1.74 | 2.62 | 2 MB |
| Richards | 100 | 174.4 ms | 122.9 ms | 1.42 | 0.79 | 4.12 | 2 MB |
| Sieve | 3000 | 71.4 ms | 50.3 ms | 1.42 | 1.41 | 3.61 | 2 MB |
| Storage | 1000 | 556.5 ms | 75.5 ms | 7.37 | 8.90 | 2.03 | 2 MB |
| Towers | 600 | 47.2 ms | 20.9 ms | 2.26 | 1.43 | 2.89 | 2 MB |

**Against the published results.** Geometric mean over Java (Java = 1.00): Fly 2.42 here; published in 2016 (https://github.com/smarr/are-we-fast-yet/blob/master/docs/performance.md, Java 1.8 at peak performance): Crystal 1.85, SOMns 2.00, TruffleSOM 2.20, Graal.js 2.23, JRuby+Truffle 2.36, Node.js 2.89, JRuby 12.83, Rubinius 25.09, MRI 45.62.

| Language | Version | Options |
|---|---|---|
| Fly 0.23.0 | fly 0.23.0 | -O2 (every run-time check on) |
| Java | openjdk version "21.0.13.1" 2026-11-17 LTS | the Java harness of Are We Fast Yet, 100 iterations, the second half counted (after warmup) |
