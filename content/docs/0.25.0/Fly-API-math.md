+++
aliases = ["/docs/fly-api-math/"]
title = "fly.math"
description = "The module fly.math of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 112

[extra]
api = true
+++

# fly.math

Mathematical functions, arithmetic that wraps, and a random-number generator.

```fly
import fly.math
import fly.math.fly_rng

double s = math.sqrt(2.0)             // 1.4142135623730951
long g = math.gcd(12, 18)             // 6

fly_rng rng
math.randSeed(rng, 42)
double v = math.randFloat(rng)        // from 0 up to 1, not included
long n = math.randInt(rng, 1, 10)     // from 1 to 10, both included
```

A name that ends in `I` works on `long`, one that ends in `F` on `double`.

**Values that do not fit.** A function on integers whose result does not fit its type stops
the program with an integer overflow, as `+` and `*` do. One on `double` follows the usual
rules of floating point instead: `log(0.0)` is `-inf`, `sqrt(-1.0)` is `nan`. Nothing here
fails, except `randInt` for an empty range.

**Wrapping arithmetic.** An integer `+`, `-` or `*` whose result does not fit its type stops
the program (see the Language Reference, integer overflow). Code that wants two's-complement
wrapping, such as hashes, checksums and pseudo-random generators, asks for it with the
`wrap…` functions: the result is the exact one reduced modulo 2^32 or 2^64.

| Type | Functions |
|---|---|
| `int` | `wrapAdd`, `wrapSub`, `wrapMul` |
| `uint` | `wrapAddU`, `wrapSubU`, `wrapMulU` |
| `long` | `wrapAddL`, `wrapSubL`, `wrapMulL` |
| `ulong` | `wrapAddUL`, `wrapSubUL`, `wrapMulUL` |

**Random numbers.** The generator is `xoshiro256**`: fast, and the same seed always gives
the same numbers. That makes it predictable: for keys, tokens and salts use `fly.crypto`.

### `fly_rng`

```fly
public struct fly_rng
```

The state of the random-number generator. Give it a seed with `randSeed` before use: a state
left at zero gives only zeros. A state is not safe to share between threads: give each its
own.

- `ulong s0`: the first word of the state
- `ulong s1`: the second word of the state
- `ulong s2`: the third word of the state
- `ulong s3`: the fourth word of the state

### `absI`

```fly
public long absI(const long x)
```

The absolute value of `x`. The lowest `long` has none and stops the program with an integer
overflow.

### `absF`

```fly
public double absF(const double x)
```

The absolute value of `x`.

### `sign`

```fly
public int sign(const double x)
```

`1` when `x` is above 0, `-1` when it is below, `0` for zero and for `nan`.

### `minI`

```fly
public long minI(const long a, const long b)
```

The smaller of `a` and `b`.

### `minF`

```fly
public double minF(const double a, const double b)
```

The smaller of `a` and `b`; when one of them is `nan`, the other one.

### `maxI`

```fly
public long maxI(const long a, const long b)
```

The larger of `a` and `b`.

### `maxF`

```fly
public double maxF(const double a, const double b)
```

The larger of `a` and `b`; when one of them is `nan`, the other one.

### `clampI`

```fly
public long clampI(const long x, const long lo, const long hi)
```

`x` brought into the range from `lo` to `hi`, both included. When `lo` is above `hi` the
result is `hi`.

### `clampF`

```fly
public double clampF(const double x, const double lo, const double hi)
```

`x` brought into the range from `lo` to `hi`, both included. When `lo` is above `hi` the
result is `hi`; when `x` is `nan` it is `lo`.

### `gcd`

```fly
public long gcd(const long a, const long b)
```

The greatest common divisor of `a` and `b`, never negative; `gcd(0, 0)` is `0`. It is exact
for every `long`, the lowest included. Only a result of 2^63, the divisor of the lowest
`long` and 0 or itself, does not fit and stops the program with an integer overflow.

### `lcm`

```fly
public long lcm(const long a, const long b)
```

The least common multiple of `a` and `b`, never negative; `0` when one of them is 0. A
result that does not fit, and an argument that is the lowest `long`, stop the program with
an integer overflow.

### `divmod`

```fly
public long, long divmod(const long a, const long b)
```

The quotient and the remainder of `a / b`, in this order. The quotient is truncated toward
zero and the remainder takes the sign of `a`, as with `/` and `%`. A `b` of 0 stops the
program with a division by zero, and the lowest `long` divided by -1 with an integer
overflow.

```fly
import fly.math

long q = 0
long r = 0
q, r = math.divmod(17, 5)     // q is 3, r is 2
q, _ = math.divmod(17, 5)     // only the quotient
```

### `wrapAdd`

```fly
public int wrapAdd(const int a, const int b)
```

`a + b` wrapped to 32 bits.

```fly
import fly.math

int r = math.wrapAdd(2147483647, 1)           // -2147483648
```

### `wrapSub`

```fly
public int wrapSub(const int a, const int b)
```

`a - b` wrapped to 32 bits.

### `wrapMul`

```fly
public int wrapMul(const int a, const int b)
```

`a * b` wrapped to 32 bits.

### `wrapAddU`

```fly
public uint wrapAddU(const uint a, const uint b)
```

`a + b` wrapped to 32 bits, for `uint`.

### `wrapSubU`

```fly
public uint wrapSubU(const uint a, const uint b)
```

`a - b` wrapped to 32 bits, for `uint`: `wrapSubU(0, 1)` is `4294967295`.

### `wrapMulU`

```fly
public uint wrapMulU(const uint a, const uint b)
```

`a * b` wrapped to 32 bits, for `uint`.

### `wrapAddUL`

```fly
public ulong wrapAddUL(const ulong a, const ulong b)
```

`a + b` wrapped to 64 bits, for `ulong`.

### `wrapSubUL`

```fly
public ulong wrapSubUL(const ulong a, const ulong b)
```

`a - b` wrapped to 64 bits, for `ulong`.

### `wrapMulUL`

```fly
public ulong wrapMulUL(const ulong a, const ulong b)
```

`a * b` wrapped to 64 bits, for `ulong`.

### `wrapAddL`

```fly
public long wrapAddL(const long a, const long b)
```

`a + b` wrapped to 64 bits, for `long`.

### `wrapSubL`

```fly
public long wrapSubL(const long a, const long b)
```

`a - b` wrapped to 64 bits, for `long`.

### `wrapMulL`

```fly
public long wrapMulL(const long a, const long b)
```

`a * b` wrapped to 64 bits, for `long`.

```fly
import fly.math

long h = 1469598103934665603
h = math.wrapMulL(h ^ 97, 1099511628211)      // a step of FNV-1a
```

### `sin`

```fly
public double sin(const double x)
```

The sine of `x`, in radians.

### `cos`

```fly
public double cos(const double x)
```

The cosine of `x`, in radians.

### `tan`

```fly
public double tan(const double x)
```

The tangent of `x`, in radians.

### `asin`

```fly
public double asin(const double x)
```

The angle whose sine is `x`, in radians from -π/2 to π/2; `nan` when `x` is not between -1
and 1.

### `acos`

```fly
public double acos(const double x)
```

The angle whose cosine is `x`, in radians from 0 to π; `nan` when `x` is not between -1 and
1.

### `atan`

```fly
public double atan(const double x)
```

The angle whose tangent is `x`, in radians from -π/2 to π/2.

### `atan2`

```fly
public double atan2(const double y, const double x)
```

The angle of the point (`x`, `y`) seen from the origin, in radians from -π to π. `y` comes
first.

### `sinh`

```fly
public double sinh(const double x)
```

The hyperbolic sine of `x`.

### `cosh`

```fly
public double cosh(const double x)
```

The hyperbolic cosine of `x`.

### `tanh`

```fly
public double tanh(const double x)
```

The hyperbolic tangent of `x`.

### `toRadians`

```fly
public double toRadians(const double x)
```

`x` degrees as radians.

### `toDegrees`

```fly
public double toDegrees(const double x)
```

`x` radians as degrees.

### `hypot`

```fly
public double hypot(const double a, const double b)
```

The length of the hypotenuse of a right triangle with sides `a` and `b`: the square root of
`a*a + b*b`.

### `sqrt`

```fly
public double sqrt(const double x)
```

The square root of `x`; `nan` when `x` is negative.

### `cbrt`

```fly
public double cbrt(const double x)
```

The cube root of `x`, negative for a negative `x`. The root of a perfect cube is exact:
`cbrt(64.0)` is `4.0`.

### `pow`

```fly
public double pow(const double base, const double exp)
```

`base` raised to `exp`. A negative `base` with an `exp` that is not whole gives `nan`: for a
cube root use `cbrt`.

### `exp`

```fly
public double exp(const double x)
```

`e` raised to `x`.

### `exp2`

```fly
public double exp2(const double x)
```

2 raised to `x`.

### `log`

```fly
public double log(const double x)
```

The natural logarithm of `x`: `-inf` for 0, `nan` for a negative number. The other
logarithms do the same.

### `log2`

```fly
public double log2(const double x)
```

The logarithm of `x` in base 2.

### `log10`

```fly
public double log10(const double x)
```

The logarithm of `x` in base 10.

### `logN`

```fly
public double logN(const double x, const double n)
```

The logarithm of `x` in base `n`. It is the quotient of two logarithms, so the last digit
may be off: `logN(1000.0, 10.0)` is `2.9999999999999996`. For the bases 2 and 10 use `log2`
and `log10`.

### `floor`

```fly
public double floor(const double x)
```

The largest whole number not above `x`: `floor(-2.5)` is `-3.0`.

### `ceil`

```fly
public double ceil(const double x)
```

The smallest whole number not below `x`: `ceil(-2.5)` is `-2.0`.

### `round`

```fly
public double round(const double x)
```

The whole number nearest to `x`; a half goes away from zero: `round(2.5)` is `3.0` and
`round(-2.5)` is `-3.0`.

### `trunc`

```fly
public double trunc(const double x)
```

`x` without its decimals: `trunc(-2.7)` is `-2.0`.

### `roundTo`

```fly
public double roundTo(const double x, const int n)
```

`x` rounded to `n` decimals; to tens, hundreds and so on when `n` is negative:
`roundTo(1234.5, -2)` is `1200.0`. A half goes away from zero. A number with nothing to
round at that place (a large one, `inf`, `nan`) comes back as it is: `roundTo(1e300, 10)` is
`1e300`.

Few decimal numbers are exact in a `double`, so one that is written as a half may go either
way: `roundTo(2.675, 2)` is `2.68`, `roundTo(1.005, 2)` is `1.0`. The result is a `double`
too: to write two decimals use the format of an interpolated value, `"{x:.2}"`.

### `isNaN`

```fly
public bool isNaN(const double x)
```

Is `x` not a number.

### `isInf`

```fly
public bool isInf(const double x)
```

Is `x` infinite, of either sign.

### `isFinite`

```fly
public bool isFinite(const double x)
```

Is `x` a number that is not infinite.

### `approxEqual`

```fly
public bool approxEqual(const double a, const double b, const double epsilon)
```

Do `a` and `b` differ by `epsilon` at most. `false` when one of them is `nan` and when both
are the same infinity.

### `copySign`

```fly
public double copySign(const double x, const double y)
```

`x` with the sign of `y`; the sign of `-0.0` counts as negative.

### `isPow2`

```fly
public bool isPow2(const long n)
```

Is `n` a power of 2: 1, 2, 4 and so on.

### `nextPow2`

```fly
public long nextPow2(const long n)
```

The smallest power of 2 not below `n`; `1` when `n` is 1 or less. An `n` above 2^62 stops
the program with an integer overflow.

### `popcount`

```fly
public int popcount(const long n)
```

How many of the 64 bits of `n` are 1; `64` for `-1`.

### `leadingZeros`

```fly
public int leadingZeros(const long n)
```

How many of the 64 bits of `n` are 0 before the highest 1; `64` when `n` is 0.

### `trailingZeros`

```fly
public int trailingZeros(const long n)
```

How many of the 64 bits of `n` are 0 after the lowest 1; `64` when `n` is 0.

### `rngNext`

```fly
public ulong rngNext(const fly_rng rng)
```

The next 64 random bits; `rng` moves on.

### `randSeed`

```fly
public void randSeed(const fly_rng rng, const ulong seed)
```

Start `rng` from `seed`: the same seed gives the same numbers.

### `randFloat`

```fly
public double randFloat(const fly_rng rng)
```

A random number from 0 up to 1, not included, all equally likely.

### `randInt`

```fly
public long randInt(const fly_rng rng, const long a, const long b)
```

A random number from `a` to `b`, both included. Any range works, up to every `long`. Fails
with `RuntimeError.INDEX` when the range is empty (`a` above `b`).

In a range so large that 2^64 is not many times its size, the low numbers come out a little
more often; `crypto.randomLong` gives every number the same chance.

### `randNormal`

```fly
public double randNormal(const fly_rng rng, const double mu, const double sigma)
```

A random number from the normal distribution with mean `mu` and standard deviation `sigma`.
It takes two numbers from `rng`.

### `fma`

```fly
public double fma(const double a, const double b, const double c)
```

`a * b + c`, rounded once at the end (fused multiply-add).

### `lerp`

```fly
public double lerp(const double a, const double b, const double t)
```

The point between `a` and `b` at `t`: `a * (1 - t) + b * t`, so `a` at 0 and `b` at 1. A `t`
outside that range gives a point outside `a` and `b`.

### `saturate`

```fly
public double saturate(const double x)
```

`x` brought into the range from 0 to 1; `nan` stays `nan`.

### `factorialI`

```fly
public long factorialI(const int n)
```

The factorial of `n`; `1` when `n` is below 2. Above 20 it does not fit a `long` and stops
the program with an integer overflow.

### `factorialF`

```fly
public double factorialF(const int n)
```

The factorial of `n`; `1.0` when `n` is below 2, `inf` above 170.

### `comb`

```fly
public long comb(const long n, const long k)
```

How many ways there are to choose `k` things out of `n`, in any order: `comb(5, 2)` is `10`.
`0` when `k` is negative or above `n`.

A result that does not fit a `long` stops the program with an integer overflow; one that fits
is always given. The largest `n` for which every `k` fits is 66.

### `perm`

```fly
public long perm(const long n, const long k)
```

How many ways there are to put `k` things out of `n` in a row: `perm(5, 2)` is `20`. `0`
when `k` is negative or above `n`. A result that does not fit a `long` stops the program
with an integer overflow.

### `erf`

```fly
public double erf(const double x)
```

The error function of `x`.

### `erfc`

```fly
public double erfc(const double x)
```

`1 - erf(x)`, still precise when `erf(x)` is close to 1.

### `gamma`

```fly
public double gamma(const double x)
```

The gamma function of `x`: for a whole `x` above 0, the factorial of `x - 1`.

### `asinh`

```fly
public double asinh(const double x)
```

The inverse of `sinh`.

### `acosh`

```fly
public double acosh(const double x)
```

The inverse of `cosh`; `nan` when `x` is below 1.

### `atanh`

```fly
public double atanh(const double x)
```

The inverse of `tanh`; `inf` or `-inf` for 1 and -1, `nan` beyond them.
