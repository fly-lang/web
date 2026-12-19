+++
title = "Language Reference"
description = "Complete reference for the Fly programming language — syntax, types, expressions, statements, and grammar."
template = "docs-page.html"
weight = 1
+++

# Fly Language Reference

**Version:** 0.14.9  
**Project:** [Fly Programming Language](https://flylang.org)  
**License:** Apache License v2.0

---

## Table of Contents

1. [Introduction](#1-introduction)
2. [Lexical Elements](#2-lexical-elements)
3. [Types](#3-types)
   - [3.5 Function Types](#3-5-function-types)
   - [3.6 Lambdas](#3-6-lambdas)
   - [3.7 Closures](#3-7-closures)
4. [Variables](#4-variables)
5. [Functions](#5-functions)
6. [Classes and Structures](#6-classes-and-structures)
   - [6.6 Allocation and Lifetime](#6-6-allocation-and-lifetime)
   - [6.7 Generics](#6-7-generics)
7. [Enumerations](#7-enumerations)
8. [Expressions](#8-expressions)
   - [8.1.3 Array Subscript](#8-1-3-array-subscript)
9. [Statements](#9-statements)
   - [9.5.3 For-In Loop](#9-5-3-for-in-loop)
   - [9.8 Testing Constructs](#9-8-testing-constructs)
10. [Namespaces and Imports](#10-namespaces-and-imports)
11. [Modifiers](#11-modifiers)
12. [Comments](#12-comments)
13. [Grammar Summary](#13-grammar-summary)

---

## 1. Introduction

Fly is a compiled, high-level, general-purpose programming language with particular attention to simplicity, readability, and multi-paradigm support. Fly is built on LLVM infrastructure. It has no garbage collector: structs live on the stack, strings are released automatically, and class instances are released explicitly (see [6.6](#6-6-allocation-and-lifetime)).

This reference describes the language as designed. Where the released compiler does not yet enforce a rule stated here, the difference is recorded in [Conformance](@/docs/Fly-Conformance.md), which is the page to consult when a guarantee matters.

**Design Principles:**
- **Simple** - Easy to read and write
- **Fast** - Compiled with LLVM for optimal performance
- **Powerful** - Multi-paradigm with modern features

---

## 2. Lexical Elements

### 2.1 Keywords

Fly reserves the following keywords:

```
abstract    as          bool        break       byte
case        class       complex     const       continue
default     delete      double      else        elsif
enum        error       fail        false       final
float       for         handle      if          import
in          int         interface   long        namespace
new         null        pointer     private     protected
public      return      short       static      string
struct      suite       switch      test        true
uint        ulong       ushort      void        while
```

`complex` is reserved but has no meaning yet: it cannot be used as a name, and the
compiler accepts it nowhere else. `unset`, reserved up to v0.15.2, is not a keyword
from 0.16.0: a variable without an initializer holds the zero value of its type (see
[Section 4.2](#4-2-variable-initialization)), an enum its first constant, a struct the
initializers of its fields ([Section 6.2](#6-2-structure-declaration)).

`nofail`, `wipe` and `wait` are **not** reserved (fly-lang/fly#429, fly-lang/fly#433):
each is a modifier only right after the `)` of a function's or a method's parameters
(`nofail` also after a function type), and an ordinary name everywhere else, so
`int nofail = 1` and the methods `wipe()` and `wait()` compile. After a `)` the word is a modifier unless `(` or `<` follows it, or a
name and then `(` or `<` (the next declaration, in a header that declares functions
without a body). `nofail` was reserved in 0.17.0 and 0.18.0. `nofail` says that no
failure leaves a function (see [Functions that cannot fail](#functions-that-cannot-fail-nofail),
fly-lang/fly#317); `wipe` frees, when a call ends, every object it created (see
[Functions that free what they create: `wipe`](#functions-that-free-what-they-create-wipe));
`wait` ends a call when the threads started during it have ended (see
[Functions that wait for their threads: `wait`](#functions-that-wait-for-their-threads-wait)).

> **`return`** carries the value a function hands back (`return expr`, or `return a, b` when several return types are declared). The value travels through a hidden output parameter the compiler adds to the signature, never through a copy out of the callee's frame. See [Section 5.4](#5-4-return-values).

> **`this`** is *not* a reserved keyword either — it is a special identifier available inside instance methods that refers to the current object (e.g. `this.value`). See [Section 6.4](#6-4-class-members).

> **`delete`** is a keyword from 0.15.0: the statement `delete x` releases an object created with `new` (see [Section 6.6](#6-6-allocation-and-lifetime)). From 0.15.0 **no reserved word can be used as a declared name** (variable, parameter, field, method, function, class; an enum and its constants from 0.16.0): `int delete = 3` and `int while = 3` are errors. `fs.delete` and `env.delete` became `fs.del` and `env.del`. Up to 0.14.x `delete` was an ordinary identifier.

### 2.2 Identifiers

Identifiers must start with a letter or underscore, followed by any combination of letters, digits, or underscores.

**Syntax:**
```
Identifier ::= [a-zA-Z_][a-zA-Z0-9_]*
```

**Examples:**
```fly
myVariable
_privateVar
counter123
MyClass
getValue
```

### 2.3 Literals

#### 2.3.1 Numeric Literals

```fly
42          // integer literal
0           // zero
3.14        // floating-point literal
0.0         // floating-point zero
1.5e-3      // exponent: 'e' or 'E', an optional sign, digits
2.          // a fraction may have no digits after the '.'
```

A number literal is **decimal**: digits, an optional fraction (`.` and digits) and
an optional exponent. A literal with a `.` or an exponent is a `double`; an
integer literal is an `int`, or a `long` when its value does not fit an `int`. A
number starts with a digit (`.5` is not a number: write `0.5`).

There are **no hexadecimal, binary or suffixed literals**. From 0.16.0 a number
followed by letters or by a second `.` is a compile-time error that names the
literal, and so is a value the literal cannot hold: an integer above the largest
`ulong` (18446744073709551615) or a floating-point number beyond the range of a
`double` (about 1.8e308). A floating-point number too small for a `double` reads
as `0.0`.

```fly
int a = 0x10        // error: invalid number literal '0x10'
long b = 7L         // error: invalid number literal '7L': write (long)7
double c = 2.5.3    // error: invalid number literal '2.5.3'
ulong d = 18446744073709551616   // error: number literal '18446744073709551616' does not fit 'ulong'
double e = 1e400    // error: number literal '1e400' does not fit 'double'
```

Up to 0.15.x (the v0.15.2 seed included) these compiled to another value:
`0x10` to 10, `12abc` to 12, `2.5.3` to 0.0, an integer that does not fit a
`ulong` wrapped around, and `1e400` was infinity (fly-lang/fly#332).

#### 2.3.2 Boolean Literals

```fly
true        // boolean true
false       // boolean false
```

#### 2.3.3 Characters

Fly has no character type and no character literal (from 0.15.0 `char` is not
even a keyword): a character is a **string of one character**, written `"a"`.
The functions of `fly.str` that work on characters count Unicode code points,
not bytes: `charAt`, `charCount`, `chars`, `charCode`, `nextCode` (from 0.21.0)
and `fromCharCode`.

```fly
string first = str.charAt("héllo", 1)      // "é" (2 bytes, 1 character)
int n = str.charCount("héllo")             // 5
int code = str.charCode("é", 0)            // 233
string e = str.fromCharCode(233)           // "é"
```

To visit every character with no allocation, `nextCode` goes from one byte
offset to the next:

```fly
int at = 0
int code = 0
while at < str.len(s) {
    code, at = str.nextCode(s, at)
}
```

#### 2.3.4 String Literals

```fly
"Hello, World!"
""                    // empty string
"tab\there\n"         // escape sequences (from 0.15.0)
"caf\u{E9} \x41"      // a code point as UTF-8, a byte
"n={n}, avg {avg}"    // interpolation (from 0.18.0)
"\{\"a\": {n}\}"      // braces: {"a": 3}
"""C:\Users\fly"""    // raw: backslashes stay as written
"""first line
second line"""        // raw literals may span lines
```

From 0.15.0 a backslash in an ordinary string literal starts an **escape
sequence**:

| Escape | Byte(s) |
|---|---|
| `\n` `\t` `\r` `\0` | newline (10), tab (9), carriage return (13), NUL (0) |
| `\` `\"` `\'` | backslash, double quote, apostrophe |
| `\{` `\}` | a brace (from 0.18.0) |
| `\xHH` | the byte with hex value `HH` (exactly two hex digits) |
| `\u{H…}` | the code point `H…` (1 to 6 hex digits, up to `10FFFF`, not a surrogate), written as UTF-8 |

Any other sequence (`\q`, `\x4`, `\u41`) is a compile-time error. A **raw
literal** between three double quotes, `"""…"""`, has no escapes: everything up
to the closing `"""` is its text, backslashes, quotes and newlines included.
`fly fmt` leaves the lines of a raw literal untouched.

From 0.18.0 an ordinary string literal **interpolates**: each `{expr}` in it
is replaced by the value of the expression, written as text
(fly-lang/fly#390).

```fly
string name = "Ada"
int n = 3
double avg = 1.5
io.printLn("user {name} has {n} items, avg {avg}")   // user Ada has 3 items, avg 1.5
io.printLn("{n} item{n == 1 ? "" : "s"}")             // 3 items
io.printLn("\{\"count\": {n}\}")                     // {"count": 3}
```

- The expression is any expression: a variable, a field, an operation, a call,
  a string literal of its own. It is evaluated where the literal is, left to
  right; one that can fail fails as it does outside the literal (`handle`
  catches it).
- Its type is a **string** (written as it is), an **integer** (in decimal), a
  **float** or **double** (the shortest text that reads back as the same value:
  `0.1`, `1.0`, `1e+16`), a **bool** (`true`, `false`) or an **enum** value (the constant's
  name). Anything else is a compile-time error: an object, a struct, an array,
  a function, a value of a type parameter `T` (a template body uses only what
  its constraint declares, §6.7.5). Write the call that makes the text:
  `"{p.describe()}"`.
- A **format** may follow the expression, after a colon: `"{n:08}"`,
  `"{price:.2}"` (from 0.20.0, see [below](#format-of-an-interpolated-value)).
- `\{` and `\}` are braces. A `}` that closes no `{` is an error, so is a `{`
  not closed on its line, and an empty `{}`.
- A raw literal `"""…"""` does not interpolate: its braces are text.
- The literal is built in **one buffer**, sized from its text and a maximum
  width for each number; the numbers are written straight into it, with no
  temporary string. It costs less than the same text built with `+`.
  `"n=" + n` stays an error: Fly converts nothing implicitly.

<a id="format-of-an-interpolated-value"></a>
**Format of an interpolated value** (from 0.20.0, fly-lang/fly#454). After the
expression, a colon and what the text has to look like:

```fly
int n = 42
double price = 12.5
string name = "Ada"
io.printLn("[{n:8}] [{n:08}]")           // [      42] [00000042]
io.printLn("{price:.2} [{price:8.2}]")   // 12.50 [   12.50]
io.printLn("{n:x} {n:04X} {n:b}")        // 2a 002A 101010
io.printLn("[{name:>10}] [{name:<10}]")  // [       Ada] [Ada       ]
```

| Format | Applies to | Meaning |
|---|---|---|
| `8` | every value | at least 8 characters, filled with spaces (1 to 1000) |
| `<8`, `>8` | every value | the text to the left, to the right |
| `08` | numbers | filled with zeros, after the sign: `-0000042` |
| `.2`, `8.2` | `float`, `double` | two digits after the point (0 to 100) |
| `x`, `X`, `04x` | integers | base 16, in lower or upper case |
| `b`, `08b` | integers | base 2 |

- The format is fixed text: the compiler reads it, and one that is not valid or
  does not fit the type is a compile-time error (`"{n:8q}"`, `"{name:x}"`,
  `"{n:.2}"`). It holds no spaces.
- Without `<` or `>` a number goes to the right and any other value to the left.
- The width counts characters (code points), and a longer text is never cut.
- In base 16 and 2 a negative number shows the bits of its type: `-1` is
  `ffffffff` for an `int`, `ffff` for a `short`.
- Decimals are rounded from the exact value of the number, and to the even digit
  when it is exactly half way, as in C: `2.675` is stored a little below itself
  and gives `2.67`. `inf` and `nan` stay words.
- The value is written straight into the literal's buffer: a format makes no
  temporary string.
- The colon of `cond ? a : b` belongs to the expression: `"{ok ? 1 : 2:04}"`
  gives a number four characters wide.
- A format known only while the program runs is for `str.format` (from 0.21.0),
  which takes the marks of `printf`.

> **Breaking change in 0.18.0.** Up to 0.17.0 a brace in an ordinary literal
> was text, and `\{` was an unknown escape. A literal written for 0.17.0 that
> holds a brace now interpolates, or is an error: write `\{` and `\}` (or, for
> code that both compilers must read, `\x7B` and `\x7D`).

Strings are sequences of **bytes** (`str.len`, `str.byteAt`, `str.substring`
count bytes); text is UTF-8, read by character (code point) with `str.charAt`,
`str.charCount`, `str.chars`, `str.charCode` and `str.fromCharCode` (see §2.3.3
and the API reference).

> Up to 0.14.x every literal was raw: `"\n"` was the two characters `\` and
> `n`, and a line break had to be written with `io.printLn` or a byte.

#### 2.3.5 Null Literal

```fly
null        // null value for reference types
```

### 2.4 Operators and Punctuators

#### Arithmetic Operators
```fly
+           // addition
-           // subtraction
*           // multiplication
/           // division
%           // modulo
++          // increment
--          // decrement
```

#### Compound Assignment Operators
```fly
+=          // add and assign
-=          // subtract and assign
*=          // multiply and assign
/=          // divide and assign
%=          // modulo and assign
```

#### Comparison Operators
```fly
==          // equal to
!=          // not equal to
<           // less than
>           // greater than
<=          // less than or equal
>=          // greater than or equal
```

#### Logical Operators
```fly
&&          // logical AND
||          // logical OR
!           // logical NOT
```

#### Bitwise Operators
```fly
&           // bitwise AND
|           // bitwise OR
^           // bitwise XOR
<<          // left shift
>>          // right shift
&=          // bitwise AND and assign
|=          // bitwise OR and assign
^=          // bitwise XOR and assign
<<=         // left shift and assign
>>=         // right shift and assign
```

#### Other Operators and Punctuators
```fly
=           // assignment
?:          // ternary conditional
.           // member access
[]          // array subscript (bounds-checked — see 8.1.3)
()          // function call / grouping
{}          // block delimiters
,           // separator
;           // statement separator (used between the clauses of a for loop)
:           // label / case / base-type / type-bound separator
```

---

## 3. Types

### 3.1 Built-in Types

#### 3.1.1 Integer Types

| Type     | Size    | Range                                    | Description              |
|----------|---------|------------------------------------------|--------------------------|
| `byte`   | 8-bit   | 0 to 255                                 | Unsigned byte            |
| `short`  | 16-bit  | -32,768 to 32,767                        | Signed short integer     |
| `ushort` | 16-bit  | 0 to 65,535                              | Unsigned short integer   |
| `int`    | 32-bit  | -2,147,483,648 to 2,147,483,647          | Signed integer           |
| `uint`   | 32-bit  | 0 to 4,294,967,295                       | Unsigned integer         |
| `long`   | 64-bit  | -9,223,372,036,854,775,808 to ...        | Signed long integer      |
| `ulong`  | 64-bit  | 0 to 18,446,744,073,709,551,615          | Unsigned long integer    |

**Examples:**
```fly
byte age = 25
short temperature = -10
ushort port = 8080
int count = 1000
uint id = 12345
long bigNum = 9999999999
ulong hugeNum = 18446744073709551615
```

#### 3.1.2 Floating-Point Types

| Type     | Size    | Description                    |
|----------|---------|--------------------------------|
| `float`  | 32-bit  | Single-precision float         |
| `double` | 64-bit  | Double-precision float         |

A `float` holds 24 bits of mantissa: `(float)16777217.0` is `16777216.0`, and it is
32 bits wide in a struct, an array and a call to C. Up to 0.15.x the compiler kept every
`float` as a 64-bit `double`.

**Examples:**
```fly
float pi = 3.14
double precise = 3.14159265359
```

#### 3.1.3 Other Built-in Types

| Type     | Description                                          |
|----------|------------------------------------------------------|
| `bool`   | Boolean type (true or false)                         |
| `string` | String type (heap-managed, see [§6.6](#6-6-allocation-and-lifetime)) |
| `error`  | Error type for error handling                        |
| `void`   | Absence of a value — used only as a function return type |

**Examples:**
```fly
bool isActive = true
string name = "Fly"
```

> `void` is written as the return type of functions that do not produce a value: `void main() { … }`. A return type is **mandatory** on every function and method (see [Section 5.1](#5-1-function-declaration)). `void` is never the type of a value: a variable, a parameter, a field, an array element, a generic argument or one value of a multi-return declared `void` is a compile error (from 0.16.0).

#### 3.1.4 Numeric Conversions

A number converts **implicitly** only where no value can be lost: into a type
that holds every value of the source type. Everything else needs an explicit
cast, `(T)expr`, which truncates (integers) or rounds toward zero (float to int).

A cast from `float` or `double` to an integer type **fails** (from 0.16.0) when the
value has no integer of that type to round to: out of its range, or NaN.
`(int)1.0e20` fails with the code `2991` and `conversion out of range at
main.fly:4:12`, like an index out of range (a `handle` catches it). `(int)2.9` is
`2`, `(int)-2147483648.5` is the minimum `int`, `(uint)-0.5` is `0`. Up to
0.15.x the result was undefined: the minimum `int` at `-O0`, whatever the
optimizer derived above it.

| Conversion | Implicit? |
|---|---|
| widening: `int → long`, `int → double`, `float → double`, `byte → int` | yes |
| unsigned into a **wider** signed type: `uint → long`, `byte → short` | yes |
| narrowing: `long → int`, `int → byte`, `double → float`, `double → int` | no — cast |
| **signed into unsigned**, any width: `int → uint`, `int → ulong`, `long → ulong` (a negative value has no unsigned counterpart) | no — cast (from 0.15.0) |
| any integer into `pointer` (address arithmetic: a negative offset wraps) | yes |
| any number into `bool`, a `pointer` included: `0` is `false`, anything else `true` (a float: `0.0` and `-0.0` are `false`, NaN is `true`) | yes (from 0.16.0) |
| `bool` into a number | no — cast: `(int)b` is `0` or `1`, in every numeric type (`(double)true` is `1.0`; up to 0.15.x `true` became `-1`) |
| an object or a struct into a number, a `pointer` included, or a number into one | never, not even with a cast (see below) |

**A number is a truth value** (from 0.16.0, fly-lang/fly#199). Wherever a `bool` is
expected — a declaration, an assignment, a field, an argument, a `return`, a
condition (`if`, `elsif`, `while`, `for`, the `?:` ternary) and the operands of
`!`, `&&` and `||` — a number is `false` when it is `0` and `true` otherwise, as
`n != 0` would say; `(bool)n` means the same. It costs the one compare you would
write by hand. A `string`, an array or an object is not a truth value: `bool b = "x"`
and `if s { }` are errors. An overload taking a number wins over one taking a
`bool`: `f(3)` calls `f(long)` before `f(bool)`.

```fly
bool on = 4           // true
bool off = 0          // false
if count { }          // count != 0
while p { }           // p != 0 (a pointer)
bool any = !items     // items == 0
```

`!` gives a `bool` whatever its operand: `!n` on an `int` is a `bool`, not an `int`
(up to 0.15.x `!n` on an integer stopped the compiler with an internal error).

Up to 0.15.x a number stored into a `bool` kept its lowest bit only — `bool b = 4`,
`(bool)4` and a `bool` function returning `256` were all `false` — and a number as a
condition was an error (`a condition must be 'bool'`).

The rule is the same wherever a value is stored: a declaration, an assignment,
a field, a `return`, and — from 0.15.0 — every **argument** of a call, which is
stored into its parameter. A variable passed to a non-`const` (out) parameter is
checked the other way round, since the callee writes the parameter back into it.

A **literal** needs no cast when its value fits the target: `byte b = 200`,
`uint u = 5`, `take(4096)` for a `ulong` parameter. `uint u = -1` is an error.

**Comparing signed with unsigned.** `int` and `uint` are compared in `uint`,
where `-1` reads as `4294967295`; from 0.15.0 such a comparison is an error
that asks for a cast. It stays legal when the signed type holds every value of
the unsigned one (`aLong < aUint`, `anInt > aByte`), or when the signed side is
a non-negative literal (`u > 0`).

**Arithmetic on signed and unsigned.** The same rule holds for `+`, `-`, `*`,
`/`, `%`, `&`, `|` and `^` (from 0.16.0): `aUint + anInt` has no type that holds
both, and is an error that asks for a cast (`a signed 'int' and an unsigned
'uint' cannot be mixed in arithmetic`). `aUint + 1`, `aLong + aUint` and
`anInt + aUshort` stay legal; so does a shift, whose count is not mixed into the
value. Up to 0.15.x (the v0.15.2 seed included) `uint u = 10; int i = -1;
long r = u + i` compiled, then stopped with `integer overflow in '+'`.

```fly
long big = 5000000000
int n = big            // error: may not fit
int m = (int)big       // explicit
int k = -1
ulong size = k         // error: a negative int has no ulong value
ulong ok = (ulong)len  // explicit, once len is known to be >= 0
if k < aUint { }       // error: compared in uint
if k < (int)aUint { }  // explicit
```
### 3.2 Array Types

Arrays can be declared with or without explicit size.

**Syntax:**
```
ArrayType ::= Type '[' [ Expression ] ']'
```

**Examples:**
```fly
// Dynamic array: the initializer gives the size
byte[] dynamicArray = {}
int[] numbers = {1, 2, 3}

// Fixed-size array
byte[10] fixedBuffer
int[5] coordinates

// Multi-dimensional arrays
int[][] matrix = {}
byte[][][] cube = {}
int[2][3] grid          // 2 rows of 3: grid[i][j] with i < 2 and j < 3
```

A declaration must give either a size or an initializer — `int[] xs` alone is an error, because there is nothing to say how large the array is.

**More than one dimension.** The dimensions read in the order of the subscripts: `int[2][3] grid` is 2 rows of 3 elements, so the first subscript goes up to 2 and the second up to 3 (`grid[1][2]` is the last element; `grid[2][0]` and `grid[0][3]` fail with `index out of range`). From 0.16.0 a sized declaration builds every dimension: each row is built as a sized array of one dimension is — numbers at zero, struct elements with their field initializers, class elements with their no-argument constructor — and every size is evaluated once, before anything is allocated. A dimension without a size ends the building: `int[2][] rows` is two rows, each an empty array until one is assigned. Up to 0.15.x (the v0.15.2 seed included) only the outer array was built, with its sizes read in the opposite order: the rows stayed empty and every subscript failed.

**The size is checked** (from 0.16.0, fly-lang/fly#320). A size can be any integer expression, read from the input as well:
- a **negative** size **fails** with the code `2992`, `negative array size at main.fly:7:5`, before anything is allocated; a `handle` catches it;
- a size whose bytes do not fit the address space (`long[n]` with `n` near 2^61), or memory the system cannot give, **stops** the program as out of memory, like every allocation (see [Out of memory](#out-of-memory)): `fatal error: out of memory`, exit code 134. In 0.16.0 the message was `error 134: out of memory at main.fly:7:5`.

Up to 0.15.x (the v0.15.2 seed included) a negative size stopped the program on an invalid memory access, `-1` made an array of length -1, and a size whose byte count overflowed wrapped to a small buffer that the elements up to the size then reached past.

Elements are read and written with the subscript operator, which is bounds-checked (see [8.1.3 Array Subscript](#8-1-3-array-subscript)), and iterated with `for in` (see [9.5.3](#9-5-3-for-in-loop)).

Arrays are heap-backed, **reference counted**, and have **reference semantics** — assigning one array to another shares the buffer instead of copying it. Their lifetime, and what an array does and does not own, is specified in [6.6 Allocation and Lifetime](#6-6-allocation-and-lifetime).

### 3.3 Named Types

User-defined types include classes, structures, and enumerations.

**Examples:**
```fly
MyClass obj
Point location
Status currentStatus
```

### 3.4 Qualified Type Names

Types can be qualified with namespace prefixes.

**Examples:**
```fly
// Using dotted notation
utils.Helper helper
mylib.DataType data
```

### 3.5 Function Types

A **function type** is the type of a value that holds a function (from 0.18.0,
fly-lang/fly#376). It writes the return types in parentheses, then the
parameter types in parentheses, then `nofail` when the function cannot fail:

```fly
(void)(const int, const int) f            // no return value: `(void)` is written
(int)(const Person, const Person) cmp     // one return value
(int, int)(const int) split               // several return values
(int)(const int) nofail g                 // a function that cannot fail
((int)(const int))(const int) makeAdder   // a function that returns a function
```

- The return types are always in parentheses, even one: `int(…)` would read as a
  call. A parameter's `const` is part of the type, as in a declaration: a
  non-`const` parameter is passed by reference.
- **A function with a name is a value**: `(int)(const int) f = square`,
  `twice(square, 3)`. An overloaded name is chosen by the type the value goes to
  (a variable, a field, a parameter, a return value); a generic function is
  specialized for the types that target binds (`(int)(const int) f = identity`).
  Without a function type to choose by, an overloaded or generic name is an
  error. Methods are not values.
- **A value is called like a function**: `f(21)`, `this.cmp(a, b)` for a field,
  `Sorter.cmp(a, b)` for a static field, named through its class (from 0.24.0,
  fly-lang/fly#530; up to 0.23.0 that call was `no function or method named 'cmp'`).
  A method of the same name comes first when the arguments fit it.
  The call fails as a direct call does, and the caller checks for a failure after
  it, unless the type is `nofail`. A program skips the check also when no
  function it makes a value of the same shape (the same parameters and return
  types) can fail: a named function, a generic function's specialization, a
  lambda (fly-lang/fly#389). A library keeps the check, and so does a program
  for a shape a library's header names, since a value of it may come from code
  compiled apart. `nofail` in the type is then a promise, not something to write
  for speed.
- A variable with no initializer, or set to `null`, holds no function: calling it
  is the null failure 2993 (`calling the function value 'f'`).
- **`nofail` is part of the type.** A `nofail` function fits a type that may fail;
  a function that can fail does not fit a `nofail` type
  (`'inc' can fail: the parameter expects a nofail function`).
- Function values go where other values go: fields, arrays, generic containers
  (`List<(int)(const int)>`), parameters, return values, and the `.fly.h` header
  of a library. They are not compared (`==`, `<`) and take no other operator.
- A value is 16 bytes: the code, and its environment, which is null for a named
  function and for a lambda that captures nothing (see [3.7 Closures](#3-7-closures)).

```fly
int square(const int x) {
    return x * x
}

int twice(const (int)(const int) f, const int x) {
    return f(f(x))
}

void main() {
    (int)(const int) f = square
    int r = twice(f, 3)        // 81
}
```

### 3.6 Lambdas

A **lambda** is a function written where a value of a function type is
expected (from 0.18.0, fly-lang/fly#377): its parameter list, with names, then
its body.

```fly
(int)(const int) inc = (const int x) {
    return x + 1
}
int r = twice((const int x) { return x * 3 }, 2)    // 18
(void)() hello = () {
    io.print("hello
")
}
```

- **The return types and `nofail` come from the target type**: the variable,
  field, parameter or return value the lambda goes to. Fly has no inferred
  declarations, so a lambda always has one; a lambda with no function type to go
  to is an error (`a lambda needs a function type to go to: …`). A `return` that
  does not fit the target's return types, or a path that returns nothing, is the
  same error as in a declared function.
- **The parameters are written with their types**, and must be those of the
  target type, `const` included: `(const string s) { … }` given to a parameter of
  type `(int)(const int)` is
  `a lambda of type '(int)(const string)' does not fit the function type '(int)(const int)'`.
  A parameter written without its type, `(s) { … }`, is the error
  `the lambda parameter 's' has no type: …` (from 0.24.0, fly-lang/fly#530; up to
  0.23.0 the message was about something else: `expected a type`, or `cannot find 's'`).
- **A lambda whose target type is `nofail`** follows the rules of a `nofail`
  function (see [Functions that cannot fail](#functions-that-cannot-fail-nofail)): a
  `fail` outside every `handle` is a compile error, and a failure that reaches its
  edge stops the program with 134
  (`a failure cannot leave the nofail function 'lambda'`). Otherwise a failure in
  a lambda reaches its caller, as through any function value.
- **A lambda may use the code around it**: its locals and parameters are captured
  (see [3.7 Closures](#3-7-closures)), and in a method the object through `this.`,
  written. A lambda may call functions, use static fields and methods, create
  objects and use the type parameters of the generic class or function it is
  written in: each specialization has lambdas of its own.
- A lambda that captures nothing is a value like a named function: `{code, null}`,
  no allocation. Its code is a function private to its object file, and a lambda
  may be written in a generic function or class that a library ships in its `.fly.h`.

`(Type name, …) {` and `() {` never begin an expression otherwise: a
parenthesized expression holds no type followed by a name, and conditions are
written without parentheses.

---

### 3.7 Closures

A lambda that uses a local or a parameter of the code around it **captures** it
(from 0.18.0, fly-lang/fly#378): when the lambda is created, the value is copied
into the lambda's **environment**, and the lambda reads that copy. The lambda
may outlive the code that made it.

```fly
(int)(const int) adder(const int k) {
    return (const int a) {
        return a + k               // k captured: a copy made when the lambda is created
    }
}

void main() {
    (int)(const int) add5 = adder(5)
    int r = add5(10)               // 15, adder has returned long ago
}
```

- **A capture is read-only.** Assigning it, `++`/`--`, passing it to a parameter
  that is not `const`, a receiver of `a, b = f()` and `delete` are errors
  (`'k' is captured: it cannot be assigned`). The copy is taken when the lambda is
  created: a later change of the variable outside is not seen inside, and the
  variable keeps its own value.
- **State shared with a lambda goes through an object.** An object is a
  reference: the lambda captures the reference, and its fields can be written.
  An object captured is never deleted by the lambda: its owner deletes it.

```fly
Counter c = new Counter()
(void)() inc = () {
    c.n = c.n + 1                  // the object's field: allowed
}
inc()
inc()                              // c.n == 2
delete c
```

- **`this` is written.** In a method, a lambda reaches the object through `this.`:
  `this.n`, `this.m()`. A field or a method named without it is an error
  (`'n' is a field of the object: inside a lambda write 'this.n'`), so that a local
  `n` of the lambda can never be taken for the field. The lambda has the access of
  the method it is written in (`private`, `protected` members). `super` is not used
  in a lambda (`'super' cannot be used inside a lambda`). In a constructor or a
  field initializer `this` is only a receiver, so a lambda there cannot use it
  (the object is not complete yet).
- **Each kind of value is copied as a variable copies it**: a string or an array
  shares its buffer (one more reference), a struct is copied member by member, a
  function value shares its environment, a number, a bool, an enum or a pointer is
  copied. A lambda inside a lambda captures through the one around it.
- **The environment is reference-counted**, with the rules of strings and arrays:
  storing the value (a variable, a field, an element, a `fly.data` container, a
  struct member) takes one more reference; the end of a scope, an overwrite and the
  release of what holds it give one back; the last one releases the strings,
  arrays, structs and function values it captured and frees it. A lambda just
  created is moved into its first place. The count covers environments only, never
  objects, so no cycle can keep an environment alive. Like a string's, the count is
  plain while the program has one thread and atomic from its first thread on
  (0.19.0, fly-lang/fly#432).
- **Cost**: a lambda that captures costs one allocation when it is created, and
  one count change per copy; a call through any function value is an indirect
  call that passes the environment as one more argument. A lambda that captures
  nothing allocates nothing.
- **A lambda whose value never leaves allocates nothing** (from 0.18.0,
  fly-lang/fly#379): its environment goes on the stack of the code that creates
  it. That is the case for a lambda written as the argument of a `const`
  parameter that its function only calls, or lends to another such parameter, and
  for a local holding a lambda that is only called or lent that way:

  ```fly
  int count(const int n, const (bool)(const int) keep) {
      int c = 0
      for x in 1..n {
          if keep(x) {             // only called: the value stays in count
              c = c + 1
          }
      }
      return c
  }

  void main() {
      int limit = 5
      int n = count(10, (const int x) {
          return x > limit         // environment {limit} on main's stack
      })
  }
  ```

  The compiler decides it by reading the callee's body, so it needs the body:
  a function of the program, a generic function or a method of a generic class
  (its text is in the header), a method whose overrides are all known (a program
  build). A function of a library compiled apart, a call through a function value,
  a non-`const` parameter, a value stored, returned, captured or copied keep the
  environment on the heap. It is an optimisation only: the lambda reads the same
  copies, and what it captured is released when the call (or the local's scope)
  ends.

## 4. Variables

### 4.1 Local Variables

Local variables are declared within functions or blocks.

**Syntax:**
```
LocalVar ::= [ Modifiers ] Type Identifier [ '=' Expression ]
```

**Examples:**
```fly
void func() {
    // Simple declaration
    int x = 10
    
    // Without initialization
    bool flag
    
    // Constant local variable
    const int limit = 100
}
```

**Local constants** (from 0.18.0). A `const` local is read-only: it takes its
value from its initializer and is never assigned again. When that initializer
is a **constant** — built only from literals, enum constants, `static const`
fields, local constants declared before it, and the operators and casts over
them — the local is a constant itself: the compiler knows its value, checks
the arithmetic that reads it as it checks arithmetic between literals (an
overflow or a division by a constant zero is a compile error), and accepts it
as a `case` label ([9.4](#9-4-switch-statements)). A `const` local with any
other initializer, such as a call, stays a read-only variable computed when the
program runs. No function call is evaluated at compile time.

```fly
void func(const int n) {
    const int WIDTH = 4                  // a constant
    const int AREA = WIDTH * K.HEIGHT    // a constant: K.HEIGHT is a static const
    const int total = n * WIDTH          // read-only, known only at run time
    const int size = compute()           // read-only, known only at run time

    switch n {
        case WIDTH:                      // a constant is a label
            io.printLn("one row")
        case AREA:
            io.printLn("full")
        default:
            io.printLn("other")
    }
}
```

Constants are never declared at file level: Fly has no global variables,
constants included. A constant shared by several functions is a `static const`
field of a class (`K.HEIGHT`).

### 4.2 Variable Initialization

#### 4.2.1 Basic Types

```fly
bool flag = true
int count = 42
float value = 3.14
string message = "Hello"
```

#### 4.2.2 Null Initialization

```fly
MyClass obj = null
Type instance = null
pointer p = null        // the address 0, as p = 0
```

**What takes `null`.** An object, a function value and a `pointer`: there `null` is
no object, no function and the address 0, where it is assigned, passed, returned and
compared. Every other type has its own value for "nothing": `0`, `false`, `""`, `{}`,
the first constant of an enum, a struct with its initial fields. From 0.24.0
(fly-lang/fly#526) `null` there is an error at its place:

```fly
string s = null         // error: cannot assign a value of type 'null' to a variable
                        //        of type 'string': write ""
int[] xs = null         // error: write {}
int n = null            // error
bool none = s == null   // error: 'string' and 'null': write s == ""
if null {               // error: a condition must be a 'bool' or a number, not 'null'
```

Up to 0.23.0 each of these stopped the compiler, or compiled and broke the memory of the
program, and a `pointer` could be set to `null` but not compared with it.

A method call or a field access on a `null` reference **fails** with code 2993,
in every build (since 0.17.0, fly-lang/fly#367):

```fly
Box b = null
int n = b.size()     // error 2993: null reference: calling 'size' on a null 'Box' at main.fly:2:5
```

It is a failure like any other: a `handle` catches it, it leaves the function, and
unhandled it reaches `main`, which prints it and runs the end-of-`main` release of
the objects not deleted. In a `nofail` function it stops the program at the
function's edge. Access through `this` is not checked, since the caller already
checked it. Up to 0.16.0 a null reference stopped the program with
`error 134` and exit code 134, which no `handle` could catch.

A reference the compiler knows is not null gets no check, so a function whose
accesses are all of that kind cannot fail through them (fly-lang/fly#317):

- `this`;
- a local variable or a parameter after `x = new T(…)`, after `x = y` with `y`
  known, and after an access of its own: once `x.f` is checked, `x.g` is not;
- where a condition proves it: inside `if x != null { … }` and
  `while x != null { … }`, on the right of `x != null && …`, in the `else` of
  `if x == null`, and after an `if x == null { … }` whose block cannot reach the
  end of the `if` (it ends with `return`, `fail`, `break` or `continue`).

```fly
int area(Rect r) {
    if r == null {
        return 0
    }
    return r.w * r.h     // no check here: area cannot fail
}
```

Writing the variable (an assignment, `delete x`) forgets what was known of it. A
field (`this.next`) is never known: any call may change it. Inside a loop, what
was known before the loop counts only when the loop does not write the variable.

The check is a compare and a branch before the access. The message is put
together only when the failure happens, from one copy of each text and file name
per module (fly-lang/fly#318). Catching a null with the processor's memory fault
instead of the compare was evaluated and not adopted: Windows object files cannot
carry it, the program would have to install a handler for invalid memory
accesses, and the gain is small (fly-lang/fly#318).

#### 4.2.3 Array Initialization

```fly
// Empty array
byte[] empty = {}

// Array with values
byte[] values = {1, 2, 3, 4, 5}
int[] numbers = {10, 20, 30}

// Fixed-size array
byte[3] buffer = {1, 2, 3}
```

#### 4.2.4 Struct Literal Initialization

A brace literal that contains `field = value` pairs builds a **struct value**. Plain comma-separated values (without `=`) build an array value (see above); the two forms are distinguished by the presence of `field =`.

A field the literal does not give takes its initializer (`int x = 4` in the struct, see [Section 6.2](#6-2-structure-declaration)), or its zero value.

```fly
// Struct value — field = value pairs
Point p = {x = 10, y = 20}

// Array value — bare values
int[] xs = {10, 20, 30}
```

---

## 5. Functions

### 5.1 Function Declaration

Every function and method **must** declare a **return type** before the function name — this is mandatory. A function that produces no value declares `void`. When a non-`void` return type is present, the body must hand a value back with `return expr` on every path; the compiler adds a hidden output parameter to the signature and the return writes through it.

> **Important:** A missing return type is a compile error (`err_parser_missing_return_type`). Write `void doSomething() { … }`, not `doSomething() { … }`. The only exceptions are **constructors** (a method named exactly like its class — see [§6.4](#6-4-class-members)) and **interface method declarations**, which omit the return type.

**Syntax:**
```
Function    ::= [ Modifiers ] ReturnType Identifier
                [ '<' TypeParam ( ',' TypeParam )* '>' ]
                '(' [ Parameters ] ')' { 'nofail' | 'wipe' | 'wait' } ( Block | ';' )
ReturnType  ::= Type ( ',' Type )*
```

**Examples:**
```fly
// Void function — declares 'void' explicitly
void doSomething() {
    // function body
}

// Function with a return type — `return` carries the value
int add(const int a, const int b) {
    return a + b
}

// Multiple return types — one return, values in declaration order
int,int minMax(const int a, const int b) {
    if a < b {
        return a, b
    } else {
        return b, a
    }
}
```

`nofail` after the parameters says that no failure ever leaves the function: its callers
do not check for one, and a failure that reaches its edge stops the program (see
[Functions that cannot fail](#functions-that-cannot-fail-nofail)).

```fly
int twice(const int n) nofail {
    return n * 2
}
```

`wipe` after the parameters (0.19.0) makes the function free, when a call returns or
fails, every object the call created (see
[Functions that free what they create: `wipe`](#functions-that-free-what-they-create-wipe)).
`wait` after the parameters (0.19.0) makes a call end only when the threads started
during it have ended (see
[Functions that wait for their threads: `wait`](#functions-that-wait-for-their-threads-wait)).
The three words may come in any order, each at most once.

### 5.2 Function Parameters

The `const` modifier on a parameter is **optional**. A `const` parameter is read-only inside the body (an input); a non-`const` parameter may be written and is the mechanism used for output parameters (including the hidden parameter generated for return values). A parameter may also declare a **default value** (see [Default values](#default-values) below).

A variable passed to a non-`const` parameter is passed itself, not a copy, so a write in the callee reaches the caller's variable. A `const` variable therefore cannot be passed there (from 0.18.0, fly-lang/fly#401): `bump(k)` with `void bump(int x)` and `const int k` is `cannot assign to 'k': it is declared 'const'`, as `k = 4` is, with a note on the parameter (`declare it 'const' or pass a copy`). Pass it to a `const` parameter, or pass a copy (`int c = k` then `bump(c)`).

A parameter without `const` that the body never writes is reported by the `missing-const` warning (from 0.16.0; see [CLI — Warnings](@/docs/Fly-CLI.md)): the callee could write the caller's variable, so a parameter it only reads belongs as `const`. `const` protects the parameter itself, so writing a field or an element through it (`p.x = 1`) is allowed and does not count as a write.

**Syntax:**
```
Parameters ::= Parameter ( ',' Parameter )*
Parameter  ::= [ Modifiers ] Type Identifier [ '=' Value ]
```

**Examples:**
```fly
// const inputs (read-only)
void process(const int x, const float y, const bool flag) {
    // implementation
}

// Parameters without const are writable (e.g. output parameters)
void clamp(const int value, const int lo, const int hi, int result) {
    if value < lo { result = lo }
    elsif value > hi { result = hi }
    else { result = value }
}

// Default parameter value
void retry(const string url, const int attempts = 3) {
    // attempts defaults to 3 when the caller omits it
}

// Generic parameter without const (see §6.7)
T identity<T>(T v) {
    return v
}
```

#### Default values

A parameter with `= value` may be left out of a call, which then passes that value. Arguments are matched by position, so only the last ones can be left out: `retry("u")` is `retry("u", 3)`.

From 0.21.0 (fly-lang/fly#486) the rules are checked where the function is declared, whether or not a call leaves the argument out:

- **The value is a constant**: a literal, `null`, the empty array `{}` (from 0.24.0; up to 0.23.0 a parameter of an array type took `null`, and the call that left it out stopped the program at the first use), an enum constant, a `static const` field with a constant value, or an operation on them (`60 * 60`, `-1`, `!false`, a cast between integer types): what a [`case` label](#9-4-switch-statements) accepts, and strings, floating-point literals and `null` besides. A call, `new`, another parameter or a variable is `'attempts': its default value is not a constant (…)`.
- **It fits the parameter**, like a written argument: `const int n = "three"` is `cannot assign a value of type 'string' to a variable of type 'int'`.
- **Every parameter after one with a default value has one too**: `int f(const int a = 1, const int b)` is `'b': a parameter after one with a default value ('a') needs a default value too`.

```fly
class Limits {
    static const int RETRIES = 3
}

enum Mode { FAST, SAFE }

void retry(const string url, const int attempts = Limits.RETRIES, const Mode mode = Mode.SAFE) {
}

void fetch(const string url, const int attempts = pick()) {   // error: not a constant
}
```

The value is compiled into each call that leaves the argument out, not into the function. The constant may be one the caller cannot name (`Limits` above is not `public`): the caller gets its value. Across a library the value is written in the `.fly.h`, so **a program keeps the value it was built with until it is built again**, even when a newer library has another. A method called through a base class or an interface takes the default value written there, not the one of the override.

Up to 0.20.0 any expression was accepted and it was read only in the calls that needed it: a value of the wrong type compiled, a name the caller could not see was an error in the caller, and a library lost the default values of its functions, methods and constructors (every argument had to be written).

### 5.3 Visibility Modifiers

Functions can have different visibility levels:

```fly
// No modifier: visible in its namespace only
void defaultFunction() {}

// Private function: visible in this file only
private void privateHelper() {}

// Public function (exported)
public void publicAPI() {}
```

A `private` function belongs to its file: no other file can call it, not even
one of the same namespace, and each file of a namespace may have its own
`private` helper of a given name (see [11.1](#11-1-visibility-modifiers)).

`protected` is not a visibility for functions: it applies only to the methods
and attributes of a class (see [11.1](#11-1-visibility-modifiers)), and on a
function it is an error.

### 5.4 Return Values

A function hands a value back with `return expr`. The caller receives it as if the function returned by value — but the compiler generates a hidden by-reference output parameter, writes the value into it and then returns, so **the result is never copied out of the callee's frame**.

That is a statement about the calling convention, not a promise that returning is free. `return expr` is lowered to an ordinary assignment into that hidden slot and obeys the ownership rules of [6.6](#6-6-allocation-and-lifetime): returning a *borrowed* string — a parameter or a field — takes one more reference to its buffer, never a copy of the bytes; returning an array likewise transfers a reference without copying a single element.

```fly
// Looks like return-by-value to the caller…
int square(const int n) {
    return n * n
}

void main() {
    int x = square(5)   // x = 25
}
```

This resolves the classic C++ ergonomics/performance tension: in C++ you must choose between `File f = open(path)` (readable, but implies a copy) or `open(path, &f)` (efficient, but noisy). Fly does both with the same syntax — the source reads as a plain return, and the compiler silently passes `x` by reference to `square`.

**Every path must return.** In a function that declares a return type, reaching the closing brace without a `return` is a compile error rather than a silent zero. An `if` counts only when it has an `else` and every branch returns, a `switch` only when no case falls out of it and it has a `default` or handles every constant of the enum it selects on (from 0.18.0); `fail` also ends the function, and so does `while true` with no `break`. A `handle` never counts, even when its body ends in `return`: a failure in the body skips the rest of it, `return` included, and goes on after the handle (from 0.16).

```fly
// error: 'classify' must return a value on every path
int classify(const int n) {
    if n > 0 {
        return 1
    }
}

// error: 'parse' must return a value on every path —
// when check() fails, the return is skipped
int parse(const string s) {
    handle {
        check(s)
        return 1
    }
}

// fine: the value after a failure is written out
int parseOr(const string s) {
    handle {
        check(s)
        return 1
    }
    return 0
}
```

**Building a struct in place.** When every `return` in a body hands back the same struct local, that local *is* the caller's slot: its fields are written straight into the returned object and the return copies nothing. This is what makes the idiomatic shape below cost exactly what filling an output parameter by hand used to cost:

```fly
Stat statOf(const string path) {
    Stat s
    s.size = sizeOf(path)
    s.mode = modeOf(path)
    return s          // no copy: `s` was the caller's Stat all along
}
```

**Writing into a value you are about to return.** An intrinsic that fills an output parameter needs a local to fill, which the return then hands back (this is standard-library code: from 0.15.0 `fly.llvm` can only be called from a `fly.*` namespace, see [Section 10.4](#10-4-reserved-namespaces)):

```fly
public int size() {
    int n = 0
    fly.llvm.ptrReadInt(this.ptr, 8, n)
    return n
}
```

**Multiple return types** are returned in one statement, in declaration order:

```fly
int,int divmod(const int a, const int b) {
    return a / b, a % b   // quotient, remainder
}
```

At the call site, a **multi-assignment** consumes every slot: list the
receiving variables (comma-separated) before `=` — they bind to the return
slots **in order**. Every receiver must be an **already-declared** variable
(a multi-assignment never declares: `int q, int r = divmod(17, 5)` is an
error), the right side must be a call, and the
receiver count must match the callee's return count exactly. The call writes
every receiver, so a `const` receiver is an error, the same as `k = …`
(a `const` field follows the rule of [§6.4](#6-4-class-members)). The receivers
take their values **after** the call returns, all together: an argument that
names a receiver reads its old value, so `p, q = swap(p, q)` swaps two structs
as it swaps two numbers (from 0.16.0; up to 0.15.x the first result was written
into a receiver while the callee could still read it through a struct argument,
and `p, q = swap(p, q)` gave two copies of `q`). If the call fails, the receivers
keep their values. For example:

```fly
void main() {
    int q = 0
    int r = 0
    q, r = divmod(17, 5)   // q ← 3, r ← 2
}
```

**`_` discards a value** (from 0.18.0). A receiver written `_` takes the value
of its slot and drops it, so a value that is not wanted needs no variable. It
may stand in any position, and more than once:

```fly
void main() {
    int q = 0
    int r = 0
    q, _ = divmod(17, 5)   // q ← 3, the remainder is discarded
    _, r = divmod(17, 5)   // r ← 2, the quotient is discarded
}
```

A discarded string, array or struct is released at once; a discarded object is
not deleted, as with any value nobody keeps. `_` counts as a receiver, so the
receivers still match the return values one for one. `_` is not a variable:
it has no value to read (`int x = _` is an error: `'_' is not a variable: it
only discards a value in a multi-assignment (a, _ = f())`), it is not an
argument, and nothing can be named `_` — a variable, a parameter, a field, a
function or a type (`'_' cannot be declared: …`).

**A call with several return values is not a value** (from 0.18.0). Only a
multi-assignment takes its values, each one received or discarded with `_`.
Initializing or assigning a single variable from such a call, passing it as an
argument, returning it or using it as an operand is a compile error:

```fly
void main() {
    int q = divmod(17, 5)
    // error: 'divmod' returns 2 values: receive them with a multi-assignment,
    // and discard with '_' the ones not wanted (a, _ = divmod(…))
}
```

Written as a statement of its own, `divmod(17, 5)` still runs the call and
drops every value, like any call whose value is not used.

> **Breaking change in 0.18.0.** Up to 0.17.0 a call with several return values
> was a value: its first one. `int q = divmod(17, 5)` compiled, set `q` to 3
> and dropped the remainder without a word; `_` was an ordinary name. Write
> `q, _ = divmod(17, 5)`.

A `return` with the wrong number of values is a compile error, as is a value in a function declared `void`.

**A method** declares several return types the same way (from 0.16.0; up to
0.15.x it was a parse error, `expected an identifier here`): an instance or a
`static` method, an interface method, an override. An override returns the same
types as the method it overrides ([§6.3](#6-3-interface-declaration)), and the
call through a base class or an interface runs the override. The header of a
`--lib` library lists every return type, so a program reaches such a method
through `-L` too.

```fly
interface Pair {
    int, int split(const int v)
}

class Digits : Pair {
    public int, int split(const int v) {
        return v / 10, v % 10
    }
}

void main() {
    Pair p = new Digits()
    int q = 0
    int r = 0
    q, r = p.split(47)   // q ← 4, r ← 7
    delete p
}
```

**Early exit** in a void function is a bare `return`:

```fly
void process(const int x) {
    if x < 0 {
        return   // exit early — no value
    }
    // continue processing
}
```

### 5.5 The Main Function

The `main()` function is the entry point of a Fly application.

**Syntax:**
```fly
void main() {
    // Application code
}
```

**Key Characteristics:**

1. **Function signature:** Must be declared as `void main() {}` with no parameters and void return type
2. **Entry point:** The application starts execution from `main()`
3. **Automatic error handling:** The main function has special error handling behavior

The signature is **enforced**, not merely conventional. Declaring a return type
on `main` — single (`int main()`) or multiple (`int, int main()`) — is a compile
error in both compilers:

```
error: 'main()' must be declared 'void': the exit code comes from an unhandled 'fail', not from a returned value
```

`main` takes no parameters either (from 0.16.0): `void main(const int x)` is the
compile error `'main' takes no parameters: the command line is read with fly.os.env`,
and the arguments are read with `fly.os.env`. Up to 0.15.x it stopped the compiler
with an internal error (`backend module verification failed`).

It follows that `main` cannot `return` a value: a `void` function has no output
parameter, so a value there is the ordinary "'return' cannot carry a value in a
function declared 'void'" error (a bare `return` still exits early). The process
exit code is not something `main` returns — it is derived from the error state
described next, so the only things a program can act on are `fail` (to set an
error) and `handle` (to stop one from propagating).

**Error Handling and Return Codes:**

When the application runs, `main()` automatically returns an exit code to the operating system:

- **Return 0:** If no unhandled errors occur (success)
- **Return `code`:** If an unhandled error occurs, the exit code is the error's
  code (`fail 404, "…"` → exit 404; a bare `fail` or a `fail` with only a
  message → exit 1). It is never `0`: on Linux and macOS, where the system keeps
  the low 8 bits of an exit code, a code that would read as `0` there
  (`fail 256`, `fail 512`) exits with `1` (from 0.20.0, see
  [The Main Function and Exit Codes](#9-7-7-the-main-function-and-exit-codes))

Before exiting with a non-zero code, `main()` also **prints the unhandled error to
stderr**: its code, with the enum constant it comes from when it has one, its
message, and where it comes from (see
[Where a failure comes from](#9-7-5-where-a-failure-comes-from)):

```text
error AppError.BAD_PORT (1): empty port
  at parsePort  (config.fly:5:9)
  at loadConfig (config.fly:11:13)
  at main       (main.fly:21:5)
```

(`error 22: odd` for a plain number; without a message the line ends at the
code). This behavior is automatic—you don't explicitly return an integer from
`main()`, and only the *unhandled* error that is still recorded when `main()`
ends is printed; handled errors are never printed.

**Example 1: Successful Execution**
```fly
void main() {
    // Code executes successfully
    int x = 10
    int y = 20
    // Automatically returns 0 (success)
}
```

**Example 2: Unhandled Error**
```fly
void err0() {
    fail "Something went wrong"
}

void main() {
    err0()  // Error is not handled
    // Automatically returns 1 (failure)
}
```

**Example 3: Handled Error**
```fly
void err0() {
    fail "Something went wrong"
}

void main() {
    handle {
        err0()     // Error is caught and handled
    }
    // Continues execution
    // Automatically returns 0 (success)
}
```

**Example 4: Captured Error with Graceful Handling**
```fly
void riskyOperation() {
    fail "Operation failed"
}

void main() {
    handle {
        riskyOperation()
    }
    
    if error {
        // Error was caught and handled
        // Continue with fallback logic
    }
    // Automatically returns 0 (success)
}
```

**Best Practices:**

1. **Always handle errors in main:** an unhandled error ends the application with the error's code
2. **Use handle blocks:** Wrap risky operations in `handle` blocks to ensure graceful error handling
3. **Check error variables:** Use `if (error)` to detect and respond to errors appropriately
4. **Provide fallback logic:** When errors occur, provide alternative execution paths

**Summary:**
- `main()` is required (void return type, no parameters)
- Exit code 0 = success (no unhandled errors)
- Exit code of the failure (never 0) = an unhandled error occurred
- Use `handle` to catch errors and ensure successful exit

---

## 6. Classes and Structures

### 6.1 Class Declaration

A class declares its base types after a colon. The grammar accepts a **comma-separated list** of base types: a class extends at most one class or struct and implements any number of interfaces.

**Syntax:**
```
Class    ::= [ Modifiers ] 'class' Identifier
             [ '<' TypeParam ( ',' TypeParam )* '>' ]
             [ ':' BaseType ( ',' BaseType )* ] '{' ClassMember* '}'
BaseType ::= NamedType
```

**Examples:**
```fly
// Simple class
class MyClass {
}

// Public class
public class Application {
}

// Class extending a struct
class Derived : BaseStruct {
}

// Class implementing an interface
class MyImpl : Drawable {
}

// Class with a base struct and one or more interfaces
class Widget : BaseStruct, Drawable, Resizable {
}
```

> `abstract` and `final` may be applied as class modifiers (see [Section 11](#11-modifiers)).

**What a base can be (checked from 0.16.0).** A class extends a class or a struct and implements interfaces; a struct extends only a struct ([6.2](#6-2-structure-declaration)); an interface extends only interfaces ([6.3](#6-3-interface-declaration)). Nothing extends an enum, a builtin type (`int`, `string`), an array or its own type parameter (`class Box<T> : T`), and a base is listed once. Each of these is a compile error at the base, for example `'Point': a struct extends only a struct, not the class 'Box'` or `'Square': 'Shape' is listed twice among the bases`. Up to 0.15.x (the v0.15.2 seed included) such a base was accepted: a struct extending a class read its members as garbage, and a builtin or enum base was silently dropped.

### 6.2 Structure Declaration

Structures are value types similar to classes. A struct can only extend another struct.

**A struct declares only fields (from 0.18.0).** A method (a `static` one too), a constructor or a destructor in a struct is a compile error: `'hasNext': a struct declares only fields, not a method`, `'Point': a struct declares only fields, not a constructor`, `destructor 'delete()': only a class has a destructor, not a struct or an interface`. A struct is filled with a brace literal (`Point p = {x = 3, y = 4}`) or field by field; code that works on it is a function, and a type that needs methods is a class. Up to 0.17.0 a method and a constructor in a struct compiled, and the constructor ran only for `new`, not for `Point p`.

**Syntax:**
```
Struct ::= [ Modifiers ] 'struct' Identifier [ ':' Identifier ] '{' StructMember* '}'
```

**Examples:**
```fly
// Simple structure
struct Point {
    int x
    int y
}

// Public structure
public struct Vector {
    float x
    float y
    float z
}

// Struct extending another struct
struct Point3D : Point {
    int z
}
```

A struct field may have an **initializer** (`int x = 4`). From 0.16.0 every value of the struct starts from it, after the zero value: `new Point()`, a declaration `Point p`, a brace literal that does not give the field, a struct field inside an object or another struct, the base struct of a struct, the base struct of a class (see [Section 6.4](#6-4-class-members)), and each element of a sized struct array (`Point[3] ps`), in index order. Up to 0.15.x the initializer was ignored.

```fly
struct Pen {
    int width = 2
    string color = "black"
}

Pen a                     // width 2, color "black"
Pen b = {color = "red"}   // width 2, color "red"
```

**A struct has no `==`.** Two structs are compared field by field, by the
program: `p == q` and `p != q` (and `<` and the others) on two structs are an
error from 0.16.0, `two structs ('Point') cannot be compared with this operator:
compare their fields`. Up to 0.15.x (the v0.15.2 seed included) they compiled to
a comparison of the two structs' addresses, so two equal structs were never
equal.

**No cycles (from 0.16.0).** A type cannot be its own base, directly or through
others, and a struct cannot hold itself by value: a struct holds its struct fields,
the elements of its sized array fields and its base struct inline, so one that
holds itself has no finite size. Each is a compile error that shows the cycle:

```fly
class A : B {             // error: class 'A' inherits from itself: A -> B -> A
}
class B : A {
}

struct S {                // error: struct 'S' contains itself by value: S -> P -> S
    P p
}
struct P {
    S s
}
```

A class field is a reference, so a struct may hold an object of a class that holds
the struct (`struct Pair { Node node }` with `class Node { Pair pair }`). Up to
0.15.x (the v0.15.2 seed included) both cycles stopped the compiler with
`fatal error: stack overflow`.

An unsized array is a reference too, empty when the struct is created, so a struct
may reach itself through one, directly or through other structs, at any array
depth (`P[][]`). Its strings and arrays are released as deep as the data goes:

```fly
struct P {
    P[] more              // a tree of P: fine
    int v
}

void main() {
    P leaf = new P()
    P root = new P()
    root.more = {leaf, leaf}
}
```

Up to 0.15.x (the v0.15.2 seed included) such a struct stopped the compiler with
`fatal error: stack overflow` (fly-lang/fly#351).

### 6.3 Interface Declaration

Interfaces define contracts for classes. An interface extends only interfaces, one or more.

**Syntax:**
```
Interface ::= [ Modifiers ] 'interface' Identifier [ ':' Identifier ( ',' Identifier )* ] '{' InterfaceMember* '}'
InterfaceMember ::= ReturnType Identifier '(' [ ParamList ] ')'
```

An interface method declares its return type like any function (`void` included)
and has no body; a class that implements the interface defines every method with
the same signature, or inherits it from a base class.

A method with the name alone is not enough: from 0.24.0 (fly-lang/fly#527) a class that
lacks one with the same parameters is an error that names it, and so is a class that
leaves out an `abstract` method of its base. Up to 0.23.0 it was accepted, and a call
through the interface ran no method.

```fly
interface Shape {
    int scale(const int by)
}

class Square : Shape {       // error: class 'Square' must implement inherited
                             //        abstract method 'scale(int)'
    public int scale(const long by) {
        return 1
    }
}
```

**A generic interface with two type arguments is two interfaces**: `class C : Sink<int>,
Sink<string>` has the methods of both, and a call through a `Sink<string>` runs the ones
for `string`. Up to 0.23.0 it ran the ones for `int` (fly-lang/fly#527).

From 0.16.0 the compiler checks all of it: a method of an interface with a body (`'sides': a method of an interface has no body: an interface declares only signatures`) and a field in an interface (`'count': an interface declares only methods, not fields`) are errors. So is a method that implements an interface method, or overrides a method of a base class, with another return type: `'name' returns another type than the method it overrides in 'Named': an override has the same signature, return types included`, with a note at the method it overrides. Up to 0.15.x the call through the interface read the result as the interface's type (an invalid memory access for `string` against `int`), the call through a base class ran the base's method, and an interface method with a body was taken as a default the class inherited.

**Examples:**
```fly
// Simple interface
interface Drawable {
    void draw()
}

// Public interface
public interface Serializable {
    void serialize(const string path)
    bool deserialize(const string data)
}

// Interface extending another interface
interface Resizable : Drawable {
    void resize(const int width, const int height)
}

// Interface extending two interfaces
interface Widget : Resizable, Serializable {
    string name()
}
```

**An interface with several bases** has the methods of each base and its own: a
class that implements `Widget` implements `draw`, `resize`, `serialize`,
`deserialize` and `name`, and a `Widget` variable calls any of them. A `Widget`
is accepted where a `Resizable`, a `Drawable` or a `Serializable` is expected. A
method that two bases declare with the same signature (both extending one
interface, for example) is one method. Up to 0.15.x (the v0.15.2 seed included)
only the first base counted: a call through `Widget` to a method of
`Serializable` ran another method.

### 6.4 Class Members

Classes can contain fields (attributes) and methods.

**Each member is declared once (from 0.16.0).** Two fields with one name, two methods (or two constructors) with the same parameter types, two parameters with one name, are errors at the second, with a note at the first: `field 'f' is already declared in 'Box'`, `method 'k' with the same parameter types is already declared in 'Box'`, `parameter 'a' is declared twice`. Two methods that differ only in the return type are the same method declared twice. The same holds for the fields of a struct and the methods of an interface. A field and a method may share a name (`int size` and `int size()`), and overloads differ in their parameter types. Up to 0.15.x the second declaration was dropped or won the call, silently.

**A method without a body is abstract**, and only an abstract class (or an interface) declares one: in any other class it is an error (`declare 'Shape' abstract or give the method a body`); an `abstract` method has no body ([11.5](#11-5-abstract-and-final-modifiers)).

**Constructors** are methods whose name is **exactly the class name** and which declare **no return type**. They are the one exception to the mandatory-return-type rule and run when the object is created with `new` (see [§6.5](#6-5-object-creation)).

**Destructors** (from 0.16.0) are written `delete()`: the reserved word `delete`, no parameters, no return type and no modifier. A class has at most one, and only a class has one (not a struct, an interface or an enum). `delete x` runs it, never a call: it holds the logic that deletes the objects the class owns (see [Destructors](#destructors-delete)).

```fly
public class Tree {
    Node root

    public Tree() {
        this.root = new Node()
    }

    delete() {
        delete this.root
    }
}
```

**`this`** is available inside any instance method and refers to the current object. Use `this.field` to access members.

**A method of the object called without `this.`** (from 0.24.0, fly-lang/fly#541) is called on `this`: inside an instance method, a constructor or a suite, `name()` is `this.name()`, dispatched the same way (a subclass that overrides `name` runs its own). The methods of the base classes are found too, before a function of the same name from outside the class, which is then called with its namespace (`app.name()`). Where there is no object (a `static` method, the initializer of a `static` field) the call is an error, `'name' is a method of the object: here there is no 'this' to call it on`. Inside a lambda `this.` is still written (see [Lambdas](#3-6-lambdas)). Up to 0.23.0 such a call compiled and ran with a null `this`: it crashed as soon as the method used it.

```fly
class Box {

    string tag = "box"

    string name() {
        return this.tag
    }

    string outer() {
        return name()       // this.name()
    }

    static string label() {
        return name()       // error: no `this` in a static method
    }
}
```

**In a constructor `this` is only a receiver** (from 0.16.0). In a constructor, and in an instance field initializer, `this` may be used to read or set a field and to call a method — `this.x`, `this.x = v`, `this.m()` — and nothing else. The object is not complete yet, and a constructor that fails releases it (see [A `new` that fails](#class-heap-allocated-released-with-delete)), so a copy of `this` kept elsewhere would point at released memory. Any other use is a compile error, `'this' can only be a receiver (this.x, this.m()) in a constructor or a field initializer`: assigned (`Reg.last = this`, `Node self = this`), passed as an argument (`list.add(this)`, `f(this)`), placed in an array value (`{this}`), compared. In every other method `this` is an ordinary value. A program that registers a new object does it after the `new`, where the object is complete:

```fly
Node n = new Node()
Reg.last = n
```

Not covered: a method called from the constructor (`this.m()`) can still store `this` somewhere, and the constructor can fail after it. Like using an object after `delete`, that is the program's responsibility. Up to 0.15.x `this` was an ordinary value in a constructor too.

All other methods require a return type (`void` for methods that return nothing).

**`const` fields** are read-only. A `static const` field takes its value from its initializer and is never assigned. An instance `const` field without an initializer is set once, by a constructor of the class that declares it, on its own object (`this.v = …`, `v = …`, or as a receiver of a multi-assignment, `a, v = f()`). Every other write is an error: another method, another object (`o.v = …`), a subclass constructor (`super.v = …`), a field that has an initializer, `+=`, `++`/`--` and `delete`. The error is the same as for a `const` local: `cannot assign to 'v': it is declared 'const'`.

**Field initializers.** A field may be declared with an initializer (`int count = 4`). An **instance** field's initializer runs when the object is created: after the object is zeroed and before any constructor, for every field that has one, inherited fields first and then the class's own, in declaration order, whether or not the constructor calls `super(...)`. So a constructor already sees the initialized values. An initializer may read the fields declared before it, with `this` as a receiver only (see above). If it fails (a call that `fail`s), the `new` fails and releases the object (see [A `new` that fails](#class-heap-allocated-released-with-delete)). A **`static`** field's initializer that is a constant — a literal, an enum entry, a `static const` field, or the operators and casts over them (`static const int B = A * 2 + 1`, `static const byte W = (byte)300`) — is the field's initial value, and no code runs for it. Any other one (`static List<int> xs = new List<int>()`, `static int n = compute()`) runs before `main`, as described below. An initializer may call a method declared after it, and initializers are checked like a declaration's (`int f = "abc"` is an error). All of this is from 0.16.0. Up to 0.15.x an initializer was ignored and the field started at its zero value.

**Sized array fields.** A field declared with a size and no initializer (`int[2] a`, `Cell[3] cells`, `int[2][3] grid`) is built when the object is created, like a sized local (see [Arrays](#arrays-reference-counted-freed-automatically)): numbers at zero, struct elements with their field initializers, class elements with their no-argument constructor, every dimension. It is built with the field initializers, in declaration order, for a class (`new`) and for a struct (`P p`, `new P()`, a brace literal that does not give the field, a nested struct field, each element of a sized struct array). An element that fails to build fails the creation. A brace literal or an initializer that gives the field replaces the building. The array is an array like any other: a copy of the struct shares it (one more reference), and it goes with the last reference. From 0.16.0; up to 0.15.x the size was ignored and the field was an empty array (every subscript failed with `index out of range`). A `static` one (`static int[2] a`) is built before `main` (see below), from 0.22.0 (on the first use up to 0.23.0); up to 0.21.0 it was an empty array.

**Static initializers that are not constants** run **before `main`** (from 0.24.0, fly-lang/fly#529), whether the program uses the field or not. After that an access is a plain read or write of a variable: it runs no code, it cannot fail and it never waits. From 0.16.0 to 0.23.0 they ran on the first use of such a field of the class.

**Static fields of a struct type.** The struct lies in the static variable, and it is read, assigned whole or member by member, copied and passed like a struct field of an object. Declared with no value, it starts at zero, or from the initializers of the struct's members when it has any:

```fly
struct Point {
    int x
    int y = 2
}

class Grid {
    static Point origin = {x = 1}
    static Point last
}

void main() {
    Point p = Grid.origin       // a copy: {1, 2}
    Grid.last.x = 9
    p = Grid.last               // {9, 2}
}
```

From 0.22.0: up to 0.21.0 a program that read such a field stopped with an invalid memory access (fly-lang/fly#503).

```fly
class Registry {
    static int version = 3                          // a constant: the initial value
    static List<string> names = new List<string>()  // runs before main
    static int loaded = load()                      // runs right after `names`

    static int load() {
        names.add("default")       // `names` is declared before `loaded`: already set
        return 1
    }
}

void main() {
    int v = Registry.version       // 3
    int n = Registry.loaded        // 1: a plain read, `load` ran before
}
```

- **Constants come first.** What is made only of constants is ready before any initializer runs: a constant, an array with a constant size (`static int[3] slots`), a struct whose members start at constants, a brace literal of constants (`static string[] days = {"mon", "tue"}`), a function used as a value. A value that needs code of the program, such as a call, `new` or an array of objects, takes its turn with the others.
- **Inside a file** the initializers run in the order they are written, across all its classes.
- **Among files**, a file runs after those that hold the static fields its initializers use, also through the functions, constructors and lambdas they reach. Files with no link between them, or that need each other, go in the alphabetical order of their paths, so every build has the same order. Two uses are not followed: a method called through an interface, and the function called through a function value that another function made. A call to a method follows the method of the variable's type, not its overrides.
- **Libraries** start before the program that uses them, each after the libraries it uses itself, and each once. A library is used when the program imports one of its namespaces or names something of it in full; then all its static fields get their values. Static and dynamic libraries work alike. One that is linked and never used does not start.
- **Read too early**, a field holds its zero value: `0`, `false`, `""`, an empty array, `null`. This happens for a field written further down, and for two files that need each other:

```fly
class Pair {
    static int early = Pair.next()     // 1: `last` is still 0
    static int last = Pair.load()      // 5
    static int late = Pair.next()      // 6

    static int load() {
        return 5
    }

    static int next() {
        return last + 1
    }
}
```

- **A failing initializer** ends the program: no `handle` of the program can be around it. The failure is reported like one that `main` leaves behind (`error <code>: <message>`, with its trace), the exit code is the same, neither `main` nor the initializers after it run, and the objects made so far are released. A test program ends in the same way, before its first suite. To go on with another value, put the `handle` in the function the initializer calls.
- **At the end of the program** the object a static field refers to is released with everything else and is not reported as not deleted (see [§6.6](#6-6-allocation-and-lifetime)).

**Examples:**
```fly
public class Person {
    // Private fields
    private string name
    private int age
    
    // Public field
    public bool isActive
    
    // Static field
    static int instanceCount = 0
    
    // Constructor — same name as the class, no return type
    public Person(const string personName, const int personAge) {
        this.name = personName
        this.age = personAge
        this.isActive = true
        instanceCount++
    }
    
    // Public method with return type
    public string getName() {
        return this.name
    }
    
    // Private void method
    private void validate() {
        // validation logic
    }
    
    // Static method with return type
    public static int getCount() {
        return instanceCount
    }
}
```

### 6.5 Object Creation

Objects are created with `new`, which invokes a constructor. A class that declares no constructor has one that takes no arguments and does nothing. A class that declares constructors is created only through them: from 0.21.0 (fly-lang/fly#486) `new A()` is `no function or method named 'A' matches this call` when every constructor of `A` wants an argument (one whose parameters all have default values takes none). Up to 0.20.0 it compiled and ran no constructor, and with a class of a library it stopped at the linker. There is **no** `delete` operator in the language; how the memory is reclaimed depends on whether the type is a `struct` or a `class` (see [§6.6](#6-6-allocation-and-lifetime)).

**Examples:**
```fly
// Create a class instance (heap-allocated)
MyClass obj = new MyClass()

// Construct with arguments and call a return-type method
Person person = new Person("John", 30)
string name = person.getName()   // name = "John"
int count = Person.getCount()    // count = 1
```

---

### 6.6 Allocation and Lifetime

The `new` keyword allocates a new instance. Where the memory comes from — and how it is reclaimed — depends on whether the type is a `struct` or a `class`. A class instance is released with `delete` (from 0.15.0).

#### Struct: stack-allocated, freed automatically

A `new` on a `struct` allocates the data on the **stack** (via LLVM `alloca`). It is freed automatically when the enclosing scope exits — nothing to release manually.

```fly
struct Point {
    int x
    int y
}

void process() {
    Point p = new Point()   // ← stack alloca
    p.x = 10
    p.y = 20
}   // ← p released automatically when the scope exits
```

#### Class: heap-allocated, released with `delete`

A `new` on a `class` allocates on the **heap** — from 0.16.0 the runtime's own **object heap**, which knows every live object (see [Objects never deleted](#objects-never-deleted-the-report-at-the-end-of-main) below); up to 0.15.x the system `malloc`. The object belongs to the program until **`delete x`** releases it, which:

1. does nothing when `x` is `null`;
2. runs the **destructor** of the object's class, then those of its base classes (from 0.16.0, see [Destructors](#destructors-delete)) — that is where a class releases what it owns: the objects in its fields, a buffer. Up to 0.16.0 a class with no destructor in its hierarchy had its `free()` method called instead, when it declared one with no parameters; now `free` is an ordinary method name (see [Destructors](#destructors-delete));
3. releases the object itself. Steps 2 and 3 follow the class the object was created with, not the type of `x` (from 0.16.0);
4. sets `x` to `null`, so a second `delete x` is harmless and a later use of `x` fails on the null check instead of reading freed memory (up to 0.16.0 it stopped the program).

After the destructor, `delete` releases the **values** the object's fields hold (from 0.16.0): the buffer of each `string` field, one reference to each array field, and the strings and arrays of each `struct` field — the base classes' fields included. It never deletes the **objects** its fields refer to: the class's destructor deletes them, or the caller does before the `delete` (from 0.16.0; up to 0.15.x the fields filled with `new unique`, `new shared` or `weak` went with the object, and the string and array fields were never released: every `delete` of an object with a `string` field leaked it).

**Another reference to a deleted object** (`Node b = a`, `delete a`, then `b`) is not `null`, and using it is an error the program must not make. From 0.16.0 the object heap limits what it can do (fly-lang/fly#314):

- **A method call** through it stops the program: `delete` gives the object its class's *dead* method table, and every entry stops with `error 134: use of a deleted 'Node'` (exit code 134), also through an interface. Up to 0.15.x the call followed freed memory as the method table.
- **A field** read or written through it is not checked: it reads what the object held, or writes into the freed slot. A freed slot is only ever reused by an object of the **same class**, so it can reach an object of its own class, never one of another: no `Account` is reached through a deleted `Box`. Up to 0.15.x a slot went to the next object of the same size, of any class. The heap keeps none of its own data in a freed slot either.
- These cost nothing on a call or a field access: one store at each `delete`, and the memory of keeping each class's spans apart (about 1% for the compiler compiling itself).

Deleting through **another** reference an object that is already gone — `Node b = a`, `delete a`, `delete b` — stops the program (from 0.16.0): `error 134: double delete of a 'Node' at main.fly:4:5`, exit code 134. The object heap no longer counts the object as live, so the second `delete` is caught before it runs anything.

The check holds **until the freed slot is reused**. A reference is an address, nothing more: once a `new` of the same class takes the slot (the next one usually does), the old reference points at the new object, and a second `delete` through it deletes that object, with no error. A freed slot goes to the same class only, so such a `delete` never reaches an object of another class, and the next method call on the object it deleted stops with `use of a deleted …`:

```fly
R x = new R()
R y = x
delete x
R z = new R()      // takes x's slot
delete y           // deletes z: no error
int n = z.get()    // error 134: use of a deleted 'R'
```

A `delete` that reaches the object **from its own destructor** — a node whose `next` is itself, two nodes that delete each other — is a double delete too (from 0.16.0, fly-lang/fly#334): `delete` marks the object as dying before its destructors run, so the inner `delete` stops with `error 134: double delete of a 'Node'` at its own position instead of running the destructors again until the stack overflows.

The target must be a variable, a parameter or a field holding a class or interface reference; it cannot be `this`, a `struct` or a `const` variable.

**A `new` that fails.** When a field initializer, a constructor argument or the constructor itself fails, the object is only half built. From 0.16.0 the `new` gives its memory back before the failure goes on. Its destructor does **not** run: the object was never built. The values its fields took before the failure (strings, arrays, struct members) go with it; an object a field refers to does not: a constructor that fails after it set one deletes it itself, before the `fail`. Up to 0.15.x the object was left behind. An element of a sized array that fails stops the declaration the same way (see [Arrays](#arrays-reference-counted-freed-automatically)); with more than one dimension the rows already built go too, the last one first, each from its last element.

```fly
public class Box {
    Res inner

    public Box(const bool bad) {
        this.inner = new Res()
        if bad {
            delete this.inner      // nothing else releases it
            fail 1, "bad box"
        }
    }

    delete() {
        delete this.inner
    }
}
```

**A destructor that fails.** A destructor may fail like any method (a `fail`, a failing call, an index out of range), and from 0.16.0 that is an ordinary failure, checked and propagated: a `handle` catches it, or `main` reports it and exits with its code. Up to 0.15.x a `free()` that failed was not checked after `delete`, and it was dropped during a cleanup.

- **`delete x`:** the base destructors still run, the object is still released and `x` set to `null`; then the failure goes on from the `delete`, as from a failing call. The statement after it does not run. When a base destructor fails too, the first failure is the `delete`'s and the later one is attached to it.
- **The release at the end of `main`** of the objects never deleted (see [below](#objects-never-deleted-the-report-at-the-end-of-main)): when `main` ended cleanly, the first destructor that fails is reported like an unhandled failure and sets the exit code; the other objects are still released.
- **Two failures at once.** A destructor that fails while another failure is already in flight — the deletion of the elements already built of a sized array that failed, the release at the end of a `main` that failed — does not replace it. The **first** failure stays the failure (its code, its message, the exit code); each later one is **attached** to it, like Java's suppressed exceptions. Nothing is dropped and nothing is overwritten. Unhandled, `main` reports the first failure and then each attached one, in order (`  also: error 43: free`); a `handle` that consumes the failure consumes the attached ones too.

A destructor that fails does not stop the release of its object, nor that of the other objects released with it.

```fly
import fly.data.List

void main() {
    List<int> l = new List<int>()     // ← heap allocation
    l.add(1)
    l.add(2)
    // … use l …
    delete l                          // ← List's destructor, then the object, then l = null
}
```

#### Releasing is written by the program

From 0.16.0 every object is created with `new` and released by an explicit `delete`, and nothing else releases it: not the end of a scope, not a `return`, `break` or `continue`, not a failure. What costs nothing at run time is what the program writes (fly-lang/fly#321).

- **Locals.** A function deletes its objects before it leaves, on every path that must release them. A failure that propagates out of a function does **not** delete its locals: a function that must release them catches the failure with `handle`, deletes, and fails again.

  ```fly
  int compute() {
      Res r = new Res()
      int v = 0
      handle {
          v = step(r)            // may fail
      }
      bool failed = error
      delete r
      if failed {
          fail 50, "compute"
      }
      return v
  }
  ```

- **Fields.** An object's fields are the class's to release: its destructor deletes them (the base classes' destructors run after it by themselves), or the caller deletes them before the `delete`. A class may hold a field of its own type, so a linked list is released node by node by its destructor. For a long chain, walk it with a loop rather than `delete this.next` (see [Destructors](#destructors-delete)): each nested `delete` takes a level of the stack.

  ```fly
  public class Box {
      Res inner

      public Box() {
          this.inner = new Res()
      }

      delete() {
          delete this.inner
      }
  }

  void main() {
      Box b = new Box()
      delete b   // ← Box's delete() deletes b.inner, then the Box goes
  }
  ```

- **Returned objects.** A function that returns an object hands it to the caller, which deletes it; a function that returns a value computed from its objects computes it first, then deletes them, then returns the value.

**Destruction follows the real class.** An object is destroyed as the class it was created with, whatever the type of the reference that lets it go: `delete` through a base class or an interface runs the destructor of the object's own class, then those of its bases.

```fly
public class Shape {
}

public class Poly : Shape {
    Res points

    public Poly() {
        this.points = new Res()   // a field only Poly declares
    }

    delete() {
        delete this.points
    }
}

void main() {
    Shape s = new Poly()
    delete s   // ← Poly's delete() deletes s.points, then the Poly goes
}
```

#### Destructors: `delete()`

From 0.16.0 a class releases what it owns in its **destructor**, `delete()` (fly-lang/fly#322): a member written like a constructor, named by the reserved word `delete` — the statement that runs it.

- **Shape.** `delete` and empty parentheses, no parameters, no return type, no modifier (`public`, `private` or `protected` on it is an error: every `delete` can run it). A class has at most one. A struct, an interface or an enum has none. Each of these is a compile-time error: `destructor 'delete()': a destructor takes no parameters`. `delete` is a reserved word, so no method can have that name: `void delete()` is a destructor written with a return type (an error), never a method.
- **Only `delete` runs it.** It is never called (`x.delete()` does not exist). `delete x` runs the destructor of the object's dynamic class through the release entry of its method table, then frees the object: no cost beyond the call.
- **The base classes.** After its own body, a destructor runs its base class's destructor, and so on up the hierarchy: derived first, base last. A class without a destructor whose base has one runs the base's. A base destructor is never called by hand.
- **A destructor that fails** is a failure of the `delete` (see [A destructor that fails](#class-heap-allocated-released-with-delete)): the base destructors still run and the object is still freed.
- **A `new` that fails** runs no destructor: the object was never complete.
- **The object being deleted** is dying while its destructors run: a `delete` that reaches it again from them (a cycle, a field that refers back to it) stops the program with `error 134: double delete of a '…'` (fly-lang/fly#334).
- **Long chains.** A destructor that deletes the next node (`delete this.next`) runs one destructor inside the other, one stack level per node: a list of a few tens of thousands of nodes overflows the 8 MB stack (`fatal error: stack overflow`). For a chain that can be long, detach each node before deleting it, so its own destructor finds nothing to follow:

  ```fly
  public class Node {
      Node next

      delete() {
          Node n = this.next
          this.next = null
          while n != null {
              Node m = n.next
              n.next = null      // n's destructor sees no next
              delete n
              n = m
          }
      }
  }
  ```
- **Objects left at the end of `main`** run their destructors there: the release at the end of `main` runs them before it frees the memory (see [below](#objects-never-deleted-the-report-at-the-end-of-main)). Up to 0.16.0 it freed their memory only.
- **Libraries.** A library's header declares the destructor (`delete()`), so a program deletes the library's objects with the library's logic, and a subclass it declares runs its own destructor, then the library's.
- **`free()`.** Up to 0.15.x `delete` called the class's `free()` method, and 0.16.0 still did for a class with no destructor in its hierarchy (its toolchain was built by a seed that knew `free()` only). Now `free` is an ordinary method name: neither `delete` nor the end of `main` calls it. A class that declares `free()` with no parameters and has no destructor in its hierarchy gets a warning — `'delete' does not call 'free()': 'Node' has no destructor, write 'delete() { ... }' to release what it owns`, switched off with `--no-warn=free-not-destructor` — since what its `free()` releases would stay: move that body into `delete() { … }`. The `fly.data` containers empty with `clear()`.

```fly
public class Base {
    Res a

    public Base() {
        this.a = new Res()
    }

    delete() {
        delete this.a          // runs second
    }
}

public class Leaf : Base {
    Res b

    public Leaf() {
        super()
        this.b = new Res()
    }

    delete() {
        delete this.b          // runs first; Base's delete() follows by itself
    }
}
```

**`new unique`, `new shared` and `weak` were removed** in 0.16.0 (fly-lang/fly#321). From 0.15.0 to 0.15.x `new unique` gave an object one owner, released at the end of its scope, `new shared` counted its holders, and `weak h` observed a shared object; they could not be made correct without a cost at run time in every program (an ownership check across `return`s, a reference count on every copy). Each is now a compile-time error that names the replacement:

```
main.fly:8:13: error: 'new unique' was removed from the language: create the object with 'new' and release it with an explicit 'delete'
```

> **A `new` requires `delete`.** From 0.16.0 an object belongs to the program until a `delete` releases it: leaving the scope of the variable that holds it releases nothing, and an object that is never deleted is reported at the end of `main` (see below). In 0.15.x a local initialized directly with `new` that had not escaped (passed to a call or assigned elsewhere) was still released at the end of its scope — only the object, not what its `free()` would release. Up to 0.14.x there was no `delete`: classes exposed `free()` and the caller invoked it.

#### Strings: shared by reference count, freed automatically

`string` values are heap-backed but managed for you. A string's buffer carries an 8-byte **reference count** before its bytes, as an array's does; the value itself stays `{ptr, len}`, with `ptr` at the bytes:

```
value:   { ptr ──┐ , len = 4 }
                 ▼
buffer:  [ count, 8 bytes ][ c i a o ]
```

Storing a string somewhere takes **one more reference** to its buffer; the end of a scope, an overwrite and the release of the container that held it give one back; the last one frees the buffer. The bytes are never copied: an assignment costs an increment and a decrement, whatever the length.

```fly
void demo() {
    string s = str.toUpper("hello")  // a fresh buffer, count 1
    string t = s                     // the same buffer, count 2
    s = str.toLower("WORLD")         // s gives its reference back (count 1) and takes the new buffer
}   // ← t gives back the last reference: "HELLO" is freed; then "world"
```

**Strings never change in place where anyone can see it.** Every operation that produces a string — a concatenation, `+=`, a function of `fly.str` — gives a string of its own, so sharing is never seen. When the left side of an append holds the only reference to its buffer — `s += t` or `s = s + t` on a local, a field or an element, and the intermediate results of `a + b + c` — the buffer grows in place instead of being copied (from 0.18.0, fly-lang/fly#369): a loop of `s += "x"` does not copy the whole string at each round. From 0.20.0 (fly-lang/fly#455) `+=`, when the buffer has to grow, takes half as much again: the next appends write into the spare room, so the loop costs in proportion to the text, and a string grown this way may hold up to about half of its length in spare memory. (In 0.18.0 and 0.19.0 each round grew the buffer by exactly what it added, which made a loop of millions slow.) When the buffer is shared, the append copies, and the other holders keep the old value:

```fly
string a = "ciao"
string b = a      // a and b share one buffer
b = b + "!"       // b gets a new buffer: b == "ciao!", a == "ciao"
```

**Every slot that holds a string holds a reference** (from 0.16.0 for fields, elements and members): a local, a field, an element of an array, a member of a struct, an element of a `fly.data` container. An assignment gives back the reference it replaces, and the container gives back what it holds when it goes — an object at its `delete`, an array with its last reference, a struct at the end of its scope. Up to 0.15.x only locals did: a field or an element was never freed (a `string` field leaked at every `delete`).

Storing into a slot takes one of three forms, chosen by what the right-hand side is:

| Right-hand side | What is stored | Why |
|---|---|---|
| a string **literal** | the literal itself | a literal lives in static memory with an **immortal** count (2^62): references taken and given back never bring it near zero, so it is never freed |
| a string **lvalue** — variable, parameter, field, member, **array element** | one more **reference** to its buffer | the original keeps its own reference |
| a **fresh producer** — a call result, a concatenation | the buffer as-is, **moved** | it already holds the one reference the slot needs |
| `return x` of one local string or array | the local's own reference, **moved** (from 0.18.0) | nothing else holds it after the return: no reference taken and given back |

```fly
void demo(const string param) {
    string a = "hello"        // the literal: no allocation
    string b = a + "!"        // moved — a fresh buffer, count 1
    string c = b              // b's buffer, count 2
    string d = param          // param's buffer, one more reference: the caller still holds its own
}   // ← d, c and b give their references back; b's buffer is freed with the last
```

The empty string `{null, 0}` owns nothing: taking or giving back a reference to it does nothing.

The count is a plain add while the program has one thread; from the first thread it starts (`fly.sync.spawn`) the counts of strings, arrays and closures are atomic, so the same string may be held by several threads (0.19.0, fly-lang/fly#432; up to 0.18.0 it was never atomic). What stays the program's to lock is a *variable* two threads assign. **Up to 0.16.0** every store copied the bytes into a buffer of the slot's own (about 40 ns for a 40-byte string) and a literal was copied too.

Because `return <lvalue>` is lowered to that same assignment, a function that returns a *borrowed* string — a parameter or a field — returns one more reference to it, never a copy.

**A value in use stays alive** (from 0.22.0, fly-lang/fly#501). A value read from a field, an element or a static field — an argument, one side of `+` or `==`, a value of `"{a} {b}"`, the array a subscript or a `for … in` reads, the function value being called — is the one that was read, until the code that uses it ends, even when that code changes the place it came from:

```fly
class Note {
    string text

    void replaceAndShow(const string old) {
        this.text = "new"
        io.printLn(old)          // still the text that was passed
    }
}

note.replaceAndShow(note.text)
```

The same holds for the function, array or string a `for … in` visits: the body may assign the elements, or the array, and the item keeps its value for its turn. It costs a reference taken and given back only where something that runs in between might give the value back; where the compiler knows that nothing does, it costs nothing. Up to 0.21.0 such a value was not protected: a program could read memory already given back, and print another text. An **object** is not covered: it goes at its `delete`, whoever is still using it.

**A place that gets another value releases the one it held**: a local, a field, an element, and from 0.22.0 (fly-lang/fly#502) a parameter that is not `const` and a static field, with a string, an array, a function value or a struct in it. Up to 0.21.0 the old value of those two was never released. Two threads that assign the same static field without a `Mutex` are a race, as for a field of an object.

**Libraries.** A library header (`.fly.h`) starts with the line `// fly-abi 5`, the version of how values are laid out and passed. A header with an older version, or without the line, was written by an earlier Fly — up to 0.21.0 a parameter that is not `const` did not own its value, and up to 0.23.0 a library set its static fields on their first use and gave `Sink<int>` and `Sink<string>` one table of methods — and is refused (`… was written by an older Fly, which lays out or passes values in another way: rebuild the library`). The compiler writes `keeps` after the parameters of a function that gives back no value a field, an element or a static field holds, so that its callers take no reference for it. The word belongs to headers: a source cannot write it.

#### Arrays: reference-counted, freed automatically

An array is a **fat pointer**, `{data, size}`, held in the variable's own storage. The elements live in a heap buffer preceded by an 8-byte reference count:

```
    variable            heap buffer
  ┌────────┬──────┐   ┌──────────┬─────────────────────┐
  │  data  │ size │   │ refcount │ element 0, 1, 2, …  │
  └───┬────┴──────┘   └──────────┴─────────────────────┘
      │                ◄─8 bytes─►▲
      └─────────────────────────── points HERE
```

**Where the buffer comes from.** From 0.24.0 a buffer of up to 2048 bytes comes from the runtime's own heap, next to the object heap, and a larger one from the system allocator; up to 0.23.0 every buffer came from the system allocator. A program cannot tell the two apart: the count, the checks on an index and the moment the buffer is freed are the same.

Arrays therefore have **reference semantics**, and this is the one place where Fly deliberately diverges from the rest of the language — structs and strings copy, arrays do not:

```fly
void demo() {
    int[] k = {1, 2, 3}
    int[] j = k        // NO copy: one buffer, two names, count = 2
    j[0] = 9
    int x = k[0]       // ← 9. The write through j is visible through k.
}   // ← k releases (count 1), then j releases (count 0) → the buffer is freed, once
```

The rules, all of them:

- **Declaring** an array variable makes it an **owner**: it holds a reference and releases it at scope exit. The buffer goes back when the last owner releases it.
- **Binding another array** (`int[] j = k`) copies the fat pointer and **retains**. No element is ever copied, whatever the array's size.
- **Reassigning** (`k = {7, 8}`) retains the new buffer, releases the old one, then stores — in that order, so `k = k` is harmless.
- **Passing as an argument** is a **borrow**: the callee sees the array for the duration of the call. An array read from a field or an element is kept alive until the call ends if something in it may assign that place (from 0.22.0).
- **Returning an array** transfers ownership to the caller: the callee retains on the caller's behalf, then its own variable releases, leaving the caller holding the only reference.
- The **item of a `for in`** is a copy of the element that stays valid for its turn of the loop, whatever the body assigns (from 0.22.0; a view of the element before).
- **Nested arrays** (`int[][]`) have one buffer and one count *per level*. Releasing the outer array walks its elements and releases each inner buffer first.
- An **empty array** (`int[0]`, or a runtime size of zero) has no buffer at all. Declaring, binding and iterating one are all legal and allocate nothing.

**The ownership rule.** An array owns its **buffer** and the **values** its elements hold (from 0.16.0): when the last reference goes, each string element is freed, each array element loses one reference (an inner array is itself reference counted, so what it receives is a *decrement*, not a free), and each struct element releases its own strings and arrays. It never deletes the **objects** its elements refer to: every object is released by whoever is responsible for it, exactly as in the summary table below.

Two consequences deserve stating plainly.

**An array of classes is born full, but the instances are yours.** Declaring `C[3]` builds three *distinct* instances, one per index, with `C`'s no-argument constructor — a class has one, implicitly, when it declares no constructor at all. A class whose constructors all want an argument has none: from 0.21.0 (fly-lang/fly#486) a sized array of it, local or field, is `a sized array of 'C' cannot be created: … 'C' has no constructor taking no arguments`, and its elements come from an array literal (`C[2] cs = {new C(1), new C(2)}`); up to 0.20.0 the elements were built without running a constructor. They are ordinary `new` allocations and follow the class convention: the array releasing its buffer does **not** free them.

```fly
void demo() {
    Cell[3] cells          // three separate instances, already constructed
    Cell first = cells[0]
    first.set(7)           // does not affect cells[1] or cells[2]
}   // ← the buffer of pointers is freed; the three Cell instances are NOT
```

**An element that fails stops the declaration.** When the constructor or a field initializer of element `k` fails, `C[n] cs` fails with it, and from 0.16.0 nothing is left behind: element `k` is released as any [`new` that fails](#class-heap-allocated-released-with-delete) is (its fields, then its memory, without its destructor), the elements already built are deleted from `k-1` down to `0` (their destructors run), then the buffer goes. A sized struct array whose field initializer fails at element `k` stops the same way. Up to 0.15.x a failing element constructor did not stop the declaration, and a failing initializer left the elements behind.

A sized array of an **interface** is rejected at the declaration: an interface has no constructor to build the elements with. Supply them with an array literal instead.

**A struct element is a copy.** A struct variable lives on the stack, in the frame of the function that declares it, while a class instance lives on the heap. An array cannot refer to a struct where it is — that storage is gone when the function returns — so an array of structs holds the structs themselves. Writing one into the array — as an element of an array literal or by assignment to an element — copies its fields, as an assignment between two struct variables does; reading one out, or taking it as the item of a `for … in`, copies them again. The element and the variable then change independently:

```fly
Cell c = {tag = 5}
Cell[] cells = {c, {tag = 6}}
c.tag = 9             // cells[0].tag is still 5
cells[1] = c          // a copy: cells[1].tag is 9
for each in cells {
    each.tag = 0      // changes the item, not the element
}
```

Up to 0.15.x a struct written into an array, in a literal or by assignment, was not stored: the element read back as something else.

**Elements own their values** (from 0.16.0). Storing a string into an element copies it, storing an array takes one more reference to it, and the element releases what it held first; an array literal copies the strings it is given, its string literals included. The element and the variable it came from then live independently:

```fly
string[] names = {"a", "b"}
{
    string s = str.toUpper("hello")
    names[0] = s      // a copy: "a" is freed, names[0] holds its own "HELLO"
}                     // ← s is freed here; names[0] is still "HELLO"
```

A class stored into an element is a reference, as everywhere: the array does not own the object. Up to 0.15.x an element was a borrow: it kept the very buffer it was given, so `names[0]` above dangled once `s` was freed, and nothing an element held was ever freed.

**When the release happens.** An owned array is released when its scope ends: where the scope falls through its end, and on every exit that leaves it early — a `return`, a `break` or `continue`, a failure that returns from the function, and (from 0.16.0) a failure that jumps to the end of an enclosing `handle` (see [Handle Statement](#9-7-4-handle-statement)) or of a suite `case`. Strings are released on the same paths; objects never are (they wait for a `delete`).

**A value no variable holds** — the string, the array or the struct a call returns, or a literal, used where it is made — is released by the expression that used it (from 0.22.0): after the call it was an argument of, after the comparison, at the end of the loop that runs over it, and when something between the two fails. Reading one field or one element, `load().name`, `rows()[0]`, keeps what was read and releases the rest at once. Up to 0.21.0 only a string given to a `const` parameter was: a struct or an array given straight to a call, `list.add(make(i))`, was never released.

**In which order.** The scopes an exit leaves are released innermost first, and within one scope the locals go **last declared first** (from 0.16.0), on every exit, the scope's end included. Up to 0.15.x the locals of a scope went in declaration order. Objects are deleted in the order the program writes its `delete`s: one whose destructor reads an object declared before it is deleted first.

```fly
{
    Res a = new Res()
    User u = new User(a)   // u keeps a plain reference to a's object
    delete u               // u first (its destructor may use a), then a
    delete a
}
```

**Fields of array type** are released with their object (from 0.16.0): the `delete` drops one reference, and assigning a new array to the field drops the one it held. Up to 0.15.x they were never released.

---

#### Out of memory

When the system has no memory left to give, the program **stops**: stderr gets

```
fatal error: out of memory
```

and the exit code is 134, as for a run-time check. Every allocation does it — a string (`a + b`, a conversion, `fly.str`), an object (`new`, from the object heap or the system allocator behind it), an array, a `fly.data` container growing, `fly.mem.alloc` and `fly.mem.realloc`, the runtime itself, the TLS backend of a program built with `--tls` — so an allocation never hands back a null block (fly-lang/fly#359, fly-lang/fly#363). It is not a failure: a `handle` cannot catch it, since handling it would need memory again. The message carries no position: the allocation that finds the memory gone is rarely the one that used it up. Like the other traps, it stops the program without the end-of-`main` release of the objects not deleted.

```fly
import fly.mem

void main() {
    pointer p = mem.alloc(4611686018427387904)   // 4 EiB: fatal error: out of memory, exit 134
}
```

Up to 0.16.0 only a sized array stopped this way (`error 134: out of memory at main.fly:4:5`); any other allocation went on with a null block, and the program ended later on an invalid memory access, far from its cause.

#### Stack size

Every Fly program reserves **8 MB of stack for its main thread**, on Windows, Linux
and macOS alike. The memory is reserved, not taken: pages are used as the stack
grows. A thread started with `fly.sync.spawn` reserves 8 MB too, or the size it is
given. A recursion that goes deeper ends the program with
`fatal error: stack overflow`.

```fly
int depth(const int n) {
    if n == 0 {
        return 0
    }
    return depth(n - 1) + 1
}

void main() {
    int d = depth(20000)   // runs on every platform
}
```

Up to 0.15.x a program linked on Windows had the linker's default of 1 MB, so the
same recursion overflowed there about eight times sooner than on Linux and macOS
(fly-lang/fly#350).

---

#### Summary

| Expression | Memory | Reclaimed by |
|---|---|---|
| `struct S = new S()` | stack (alloca) | automatic at scope exit |
| `class C = new C()` | heap (the object heap) | `delete x` (runs the destructor, releases, sets `x` to null); never deleted, it is reported and released at the end of `main` |
| `string s = …` (non-const, initialized) | heap, `[count \| bytes]` (a literal: static) | a reference: given back at scope exit and on reassignment; the last one frees the buffer |
| `const string s = …` | static/null | nothing to free |
| `int[] xs = …` / `int[3] xs` | heap, `[refcount \| elements]` | reference counted: released at scope exit, freed when the last owner goes |
| an array's **elements** | strings and arrays: a reference of their own; objects: wherever they came from | the array releases the strings, arrays and struct members it holds with its last reference; each object is freed by whoever is responsible for it |
| a field or struct member of type `string`, array or `struct` | a reference of its own (string, array) / its own copy (struct) | the container: an assignment releases the old value, `delete` (or the end of a struct's scope) releases the rest |
| `C[3] cells` (array of classes) | heap buffer + one `new C()` per index | the buffer automatically; the **instances** by the class convention |
| an object created during a `wipe` call | the object heap, in spans of its class the call borrows | the end of the call, as at the end of `main` (see [Functions that free what they create](#functions-that-free-what-they-create-wipe)) |

#### Functions that free what they create: `wipe`

From 0.19.0 a function or a method marked **`wipe`** frees, when a call returns or fails, every object the call created, in its own body and in everything it calls: the end of `main` for one call (fly-lang/fly#323, #429, #430, #431). It is meant for the code that runs again and again in a long program, a request handler or a compilation unit, where a failure that skips the `delete`s would otherwise leave objects behind until the program ends.

```fly
void serve(Request r) wipe {
    Doc d = parse(r.body)          // everything parse creates belongs to this call
    if d.bad {
        fail 400, "bad request"    // a failure skips no cleanup
    }
    reply(r, render(d))
}                                  // here every object created since the `{` is freed
```

- **What it frees.** What counts is where an object was created, not the variable that points to it. An object created during the call, in the function or in anything it calls, a library included, is freed at the call's end; one created outside every `wipe` call is freed by `delete` or at the end of `main`, as before. Writing `wipe` is like writing the `delete` of everything the call created right before its `}`.
- **Destructors run**, as at the end of `main`: an object before every object it holds, a child its parent's destructor already deleted skipped. A destructor that fails is the call's failure when the call returned, and is attached to the failure in flight when it failed (`  also: error …`); the release always goes to the end. A class whose release does nothing (no destructor in its chain, no field that owns a string, an array or a function value) is freed a whole span at a time, without a visit.
- **Silent.** A `wipe` call prints no report: leaving objects to it is the point. The end-of-`main` report stays for what is outside every `wipe`.
- **Nesting and recursion.** Every `wipe` call frees its own objects when it returns, whoever calls it.
- **`delete` inside** frees at once, destructor included; the call skips the object later.
- **Where.** On functions and methods with a body, static methods included, alone or with `nofail` in either order. A compile error on a constructor, a destructor, a method without a body (abstract or of an interface) and on `main`, which already frees everything at its end (`nofail` on `main` is an error too). An override may drop or add it; it is not part of the function's type (a `wipe` function called through a value still frees) and is not written into a `.fly.h` header.
- **Threads.** Each thread has its own `wipe` calls. A thread started inside a `wipe` call does not belong to it: what the thread creates is freed by the thread (`delete`, a `wipe` function of its own) or at the end of `main`. The `}` of a `wipe` call does not wait for threads; a thread that uses an object of the call after it is the program's mistake, like a `delete` too early. To have the call wait, write [`wait`](#functions-that-wait-for-their-threads-wait) beside `wipe`: the threads end first, then the objects are freed.
- **Statics.** The objects made by a static field's initializer are never created by a `wipe` call: it runs before `main` (from 0.24.0; up to 0.23.0 a first use inside the call created them there).

**An object must not outlive its call.** Freeing an object something else still points to would leave a reference to freed memory, which another request may then reuse. So while a `wipe` call runs, every store of an object reference is checked, and the program stops with **`error 134`** where an object of the call would be stored into something that outlives the call:

| Inside `void serve(Request r) wipe` | |
|---|---|
| `a.next = b`, both created in the call | allowed |
| `n.req = r` (an object of the caller into one of the call) | allowed |
| `out.put(r.id, n.name)`: a number, a string, a struct of values | allowed: values are not objects of the call |
| `stats.add(r.size)` on the caller's `List<int>` that grows | allowed |
| a `List<Node>` created in the call holding its nodes | allowed |
| `Cache.last = new Node()` (a static field) | `error 134: a 'Node' created by a wipe call is stored in a static field at …` |
| `keep.add(new Node())` on the caller's `List<Node>` | `… is stored in a container that outlives the call` |
| `r.parsed = new Node()` (a field of the caller's object) | `… is stored in an object that outlives the call at …` |
| an inner `wipe` call storing its object into an object of the outer one | the same |
| `Node[] batch = {new Node(), new Node()}`, `Node[3] ns`, `batch[0] = n` (an array the call made) | allowed |
| `xs[0] = new Node()` on the caller's array | `… is stored in an array that outlives the call at …` |
| `b.arr = batch`, `return batch` (an array of objects the call made) | `an array created by a wipe call is stored in an object that outlives the call at …` / `… is returned by 'f', which frees the objects it holds` |
| an `int[]` or a `string[]` the call made, returned or stored | allowed: it holds no object |
| `return new Node()` from a `wipe` function | `… is returned by 'build', which frees it` |
| a struct holding such an object copied into a field | the same as the field |

An array is a buffer of its own that variables share, not an object of the object heap: an array that can hold objects (of a class, of structs holding objects, of such arrays), made while a `wipe` call runs, is recorded as the call's (fly-lang/fly#437). It may then hold the call's objects and may not outlive the call; any other array lives as long as anyone holds it, and no object of a `wipe` call may go into it. The elements of an array literal and the default elements of `T[N]` are not checked: the array is made right there. A store is checked only in a program that has a `wipe` function, and always in the non-generic code of a library (`--lib`, `--lib-dyn`), which is compiled before it knows its program; generic code (`List`, `Map`…) is compiled in the program. With no `wipe` call running, a check is a load and a compare. **`--no-wipe-check`** turns the check off, for a program or a library.

Measured (2 million requests of 20 objects linked by a field, `-O2`): every object deleted by hand 3.42 s; a `wipe` function 1.29 s; the same with `--no-wipe-check` 1.09 s. With an array of 10 objects made in each of 1 million calls: 0.48 s, 0.41 s with `--no-wipe-check` (the record of the array). A program with no `wipe` function pays nothing.

#### Functions that wait for their threads: `wait`

From 0.19.0 a function or a method marked **`wait`** ends, by a return or by a failure, only when every thread started during the call has ended: the threads it started, those started by what it called, and those started by those threads (fly-lang/fly#208, fly-lang/fly#433). It is to threads what `wipe` is to objects: nothing started inside is left behind. Threads are started with `fly.sync.spawn` (see the [API](@/docs/Fly-API-sync.md)).

```fly
void serve(const Request r) wait {
    sync.Thread log = sync.spawn(() {
        writeLog(r)
    })
    delete log
    answer(r)
}       // here the call waits for the thread of writeLog
```

- **Failures.** A failure of a waited thread's body that no `join` took becomes the call's failure when the call returned, and is attached to the call's failure when it failed; with several, the first is the one of the thread started first and the others are attached. A failure that `join` took belongs to `join`. So a `wait` function may fail, and its callers check, unless it is `nofail`: then such a failure stops the program at its edge.
- **Per thread.** A `wait` function called by a thread waits only for the threads started during that call.
- **With `wipe`.** The two words may come in either order. The body runs, then the call waits for the threads, then the objects the call created are freed: a thread may use them until it ends.
- **Where.** As `wipe`: on functions and methods with a body, static methods included. A compile error on a constructor, a destructor, a method without a body and on `main`, whose end already waits for every thread. An override may drop or add it; it is not part of the function's type and is not written into a `.fly.h` header.
- **Without it.** A thread outlives the call that started it: wait for it with `join`, or let the end of `main` do it. A `Thread` deleted without `join` whose body fails stops the program.

#### Objects never deleted: the report at the end of `main`

From 0.16.0 every class object lives in the runtime's **object heap**, which knows the live ones. When `main` ends, the program reports on **stderr** the objects it never deleted, by class, most first, and then releases them. The exit code does not change, unless a destructor fails in that release (see [A destructor that fails](#class-heap-allocated-released-with-delete)). A program that deletes everything prints nothing.

```fly
namespace app

class Node {
    int v
}

void main() {
    Node a = new Node()
    Node b = new Node()
}
```

```
warning: 2 objects not deleted (32 B)
  app.Node x2, 32 B
```

- The count includes the objects a leaked object refers to through its fields, when nothing deleted them either. A generic class is named with its type arguments (`fly.data.List<string>`); a class compiled by an earlier release (a package built with 0.15.x) has no type information and is counted as `(a class built by an earlier compiler)`.
- **Release.** Each leaked object is then released as `delete` would: its destructors run, then the memory goes. Up to 0.16.0 the destructor did not run there, and a class without one had its `free()` run. An object is released before the objects it holds, at any depth, so its destructor still finds them (and may delete them: the release then skips them). From 0.23.0 that means everything it holds: the objects its fields refer to, the elements of a `fly.data` collection or of an array, the objects in a `struct` field, those a lambda in a field captured. Up to 0.22.0 only the objects its fields refer to directly counted, and one level of them. Objects that hold each other are released once each: among them, the ones a field refers to directly go after the object with the field. So a child whose field refers to its parent still finds it, though the parent's list holds the child. An object the program keeps only in raw memory (`fly.mem`) is not seen. A `BufWriter` nobody closed writes out its buffered bytes. A destructor that fails here is reported after the list: as `error <code>: <message>`, which sets the exit code, when `main` ended cleanly; as `  also: error …` after the failure of a `main` that failed. Through `fly.os.env.exit` it is reported and the exit code stays the one given to `exit`.
- **When.** When `main` returns or ends with an unhandled `fail`, and also when the program ends through `fly.os.env.exit`. Not after a run-time trap (`error 134`, `error 2989`…) or a crash: a broken program is not walked.
- **Static fields.** The object a static field refers to, and the objects reached from it through fields, live to the end of the program by design: it is not counted, whether an initializer or the code stored it (from 0.16.0), and it is released with the rest, its destructor included. The objects held by the members of a static field of a struct type are among them (from 0.22.0; before, they were reported). An object reached only through an array or a collection that a static field holds is counted: a collection does not own its elements. That is about the report only; the order of the release follows them.
- **Test suites.** A suite's generated `main` reports at its end like any program, and each `case` that leaves objects alive gets a line under its result — a warning, the case still passes (see the Testing page).
- **Not covered.** Strings and arrays (released automatically), raw `fly.mem` blocks, structs (stack). From 0.16.0 the toolchain (`fly`, `fly-lsp`, `fly-registry`) deletes what it allocates and reports like any program.

### 6.7 Generics

Fly supports **generic classes** and **generic functions** via monomorphization. Each unique instantiation is compiled into a distinct, fully specialized implementation — no type erasure, no boxing overhead, no runtime cost.

#### 6.7.1 Generic Class Declaration

Add one or more **type parameters** in angle brackets after the class name.

**Syntax:**
```
GenericClass ::= [ Modifiers ] 'class' Identifier '<' TypeParam ( ',' TypeParam )* '>' [ ':' BaseType ( ',' BaseType )* ] '{' ClassMember* '}'
TypeParam    ::= Identifier [ ':' Type ]
```

A type parameter may carry a **constraint** after a colon (`<T : Comparable<T>>`), which every type it is instantiated with must satisfy: see [6.7.5](#6-7-5-constraints). The list names at least one type parameter: `class Box<> {}` is an error from 0.16.0 (a class that is not generic has no `<>`).

**Example:**
```fly
public class Wrapper<T> {
    private T value

    public Wrapper(T v) {
        value = v
    }

    public T get() {
        return value
    }

    public void set(T v) {
        value = v
    }
}
```

#### 6.7.2 Instantiation

Provide concrete type arguments in angle brackets when declaring a variable. Each unique combination of type arguments produces a **separate monomorphized type** at compile time.

```fly
import fly.data

void main() {
    // Wrapper<string> — holds a string
    Wrapper<string> ws = new Wrapper<string>("hello")
    string s = ws.get()   // s = "hello"
    ws.set("world")

    // Wrapper<int> — holds an int
    Wrapper<int> wi = new Wrapper<int>(42)
    int n = wi.get()       // n = 42

    // Wrapper<bool>
    Wrapper<bool> wb = new Wrapper<bool>(true)
    bool b = wb.get()      // b = true
}
```

`Wrapper<string>` and `Wrapper<int>` are entirely separate types: the compiler emits a distinct LLVM struct and a distinct set of methods for each instantiation. From 0.22.0 an object or a library holds only the instantiations its own code uses: one that a header merely names, in a field or a signature, costs a program nothing.

**Static fields are one per generic class.** A `static` field of a generic class is a single variable shared by all its instantiations, named through the generic class (`Tally.made`), or bare inside it. Its initializer runs once, before `main` (see Field initializers in [§6.4](#6-4-class-members)). Because the field is shared, its type cannot name a type parameter: `static T last` is an error (`a static field of a generic class is one for all its instances: its type cannot name 'T'`).

```fly
class Tally<T> {
    static int made = 0

    Tally(const T v) {
        Tally.made = Tally.made + 1
    }
}

Tally<int> a = new Tally<int>(1)
Tally<string> b = new Tally<string>("x")
// Tally.made == 2
```

The variable lives where the generic class is defined. A program that instantiates the generic class of a library, through `-L` from a static or a dynamic library, counts in the library's variable, and an initializer that is not a constant runs in the library. Up to 0.16.0 such a program did not link (`duplicate symbol` or `undefined symbol`), an initializer that is not a constant did not link even in a single program, and a static field whose type named `T` was accepted, with every instantiation writing its own type into the same variable (fly-lang/fly#366).

**Static methods are one per generic class.** A `static` method of a generic class is a function of its own: one function for the generic class and all its instantiations, compiled where the generic class is defined, like a static field. `Box.twice(3)`, outside the class or inside it, and `twice(3)` bare inside it, call that one function. The class's type parameters do not exist in a static method: `static T first()` is `unknown type 'T'`, in its signature, its body and a lambda inside it. A type parameter the static method declares is its own, even when it has the name of the class's, and it is given at the call: `Box.pick<int>(1, 2)`.

```fly
class Box<T> {
    static int twice(const int n) {
        return n * 2
    }

    static T pick<T>(const T a, const T b) {
        return b
    }
}

int d = Box.twice(3)          // 6
int p = Box.pick<int>(1, 2)   // 2: this T is pick's own
```

A program that instantiates the generic class of a library calls the library's static methods. Up to 0.18.0 calling a static method through the name of a generic class crashed the compiler (fly-lang/fly#427).

#### 6.7.3 Generic Functions

Functions can also declare type parameters, placed between the function name and the parameter list.

**Syntax:**
```
GenericFunc ::= [ Modifiers ] ReturnType Identifier '<' TypeParam ( ',' TypeParam )* '>' '(' [ Parameters ] ')' Block
TypeParam   ::= Identifier [ ':' Type ]
```

**The type argument is inferred from the call's arguments** — and only from them. A generic function is called like any other, with no `<…>` at the call site:

```fly
// Generic identity function — returns its argument unchanged
T identity<T>(const T v) {
    return v
}

void main() {
    int    i = identity(10)     // T inferred as int
    string s = identity("fly")  // T inferred as string
    bool   b = identity(true)   // T inferred as bool
}
```

**Type arguments can be written** after the function's name (from 0.18.0, fly-lang/fly#384), the same spelling as `new Wrapper<int>(42)`. Then nothing is inferred: the call is checked against the instance they name, and a type parameter that appears only in the return type can be given:

```fly
T make<T>() {
    T t
    return t
}

int  z = make<int>()             // 0: T only in the return, written
long l = identity<long>(3)        // T is long; the int 3 widens to long
(long)(const long) f = identity<long>   // an instance as a function value
int  w = make()                  // error: cannot infer the type arguments of 'make' from the call's arguments: write them ('make<int>(…)')
```

- Either every type argument is written or none: `first<int>(4, "x")` for `A first<A, B>(…)` is `'first' has the type parameters <A, B>: write a type argument for each, or none`.
- A name, `<`, a list of types, `>`, followed by `(` or by the end of the expression (a `)`, `,`, `]`, `}`, `;` or the end of the line) is a list of type arguments. Anything else is a comparison: `a < b`, `f(a < b, c > d)`, `a < b && c > d` compare as before. The other reading of `pick<int>(3)`, `(pick < int) > (3)`, compares a `bool` with a number, which Fly refuses: `a < b > c` is `this operator cannot be applied to operands of type 'bool' and 'int'`.
- A function that is not generic, a variable or a method that is not generic takes none: `'one' takes no type arguments: it is not generic`.
- Up to 0.17.0 `identity<int>(10)` did not compile (the `<` was read as a comparison), and a type parameter that appeared only in the return type made the function impossible to call.

**Each type parameter is bound by the first argument that gives it**, either a parameter of
type `T` or an array parameter `T[]` (an `int[]` binds `T` to `int`). The call is then checked
like a call to the specialized function: as many arguments as parameters (fewer when the
rest have defaults), and every argument must fit its parameter type, with the usual
conversions. A mismatch is the usual `no function or method named '…' matches this call`:

```fly
T pick<T>(const T a, const T b) {
    return b
}

T last<T>(const T[] xs) {
    T r
    for x in xs {
        r = x
    }
    return r
}

void main() {
    int[] xs = {3, 4}
    long big = 4294967296
    int  n = last(xs)          // T bound to int through T[]
    long l = pick(big, 2)      // T is long; the int 2 widens to long
    int  y = pick(1, "hello")  // error: T is int, "hello" is not an int
    int  z = pick(1, 2, 3)     // error: pick takes two arguments
}
```

**A generic function is found like any other function**: a bare name in the caller's
scope (its file, its namespace, what it imports), a name written with a namespace in that
namespace. Two namespaces may each declare a generic function of the same name, and each
call reaches the one it names:

```fly
import one.a
import two.b

void main() {
    int x = a.pick(1)   // one.a's pick
    int y = b.pick(1)   // two.b's pick
}
```

#### 6.7.4 Generic Methods

A method may declare type parameters of its own, after its name, as a generic function does (from 0.18.0, fly-lang/fly#385), in a generic class or in a plain one:

```fly
public class Box<T> {
    T v
    public Box(const T v) {
        this.v = v
    }
    public Box<U> map<U>(const (U)(const T) f) {
        return new Box<U>(f(this.v))
    }
    public U apply<U>(const (U)(const T) f) {
        return f(this.v)
    }
}

class Util {
    public static T zero<T>() {
        T t
        return t
    }
}

string nameOf(const Person p) {
    return p.name
}

Box<string> names = people.map<string>((const Person p) {
    return p.name
})
string first = people.apply(nameOf)   // U inferred from nameOf's signature: string
int    z     = Util.zero<int>()
```

- Its type arguments are inferred from the arguments, or written (`map<string>(…)`), every one or none, as for a generic function ([6.7.3](#6-7-3-generic-functions)). A named function given as an argument gives the types of its signature. A lambda gives none: it takes its return type from the parameter, so `map` with a lambda is written `map<string>(…)`.
- **A generic method is not virtual.** Each instance (`map<string>`, `map<int>`) is a method of its own, called directly; a class's table of virtual methods has a fixed number of slots, and a class compiled into a library could never hold one for every type a program picks. So an interface does not declare one (`a generic method is not virtual, and an interface declares only virtual methods: give the interface the type parameter`), it is not `abstract`, it overrides nothing and nothing overrides it (`it is a generic method of 'A', and a generic method is not overridden`). This is the rule of C++ and Rust; Go has no generic methods at all.
- Its type parameters are new names. One with the name of a type parameter of its class is that parameter, restricted ([6.7.7](#6-7-7-methods-that-restrict-the-class-s-type-parameter)); written without a constraint it is an error (`'T' is a type parameter of its class: a method restates it only to add a constraint`).
- Its body is checked where it is written, with its type parameters abstract ([6.7.6](#6-7-6-a-template-s-body)); a constraint (`best<T : Comparable<T>>`) is checked at each call.
- A class of a library ships the text of its generic methods in its `.fly.h`, and a program makes the instances it calls from it. A `private` method that text calls is declared in the header too, with a warning to the author (`private method 'bump' is declared in 'shelf.fly.h' because a generic method of its class calls it`).
- Up to 0.17.0 a method could not declare type parameters: `List<U> map<U>(…)` did not parse.

#### 6.7.5 Constraints

A type parameter may require something of the types it takes (from 0.18.0, fly-lang/fly#382). A **constraint** follows the parameter after a colon, one per parameter. It names an interface, generic or not, or a class:

```fly
import fly.data.*

T maxOf<T : Comparable<T>>(const T a, const T b) {
    if a.compare(b) >= 0 {
        return a
    }
    return b
}

int bucket<K : Hashable<K>>(const K key, const int n) {
    return (key.hash() & 2147483647) % n
}

class Pen<T : Animal> {      // Animal or a subclass of it
    T a
}
```

**Each instance is checked where it is named.** The constraint is read with `T` replaced by the type argument (`Comparable<T>` with `T = Person` is `Comparable<Person>`), and the error is at the line that names the instance — the call of a generic function, the type of a variable, a field, a signature, a `new`:

```fly
Socket s = maxOf(s1, s2)    // error: 'Socket' does not implement 'Comparable<Socket>'
Pen<Socket> p = null        // error: 'Socket' is not 'Animal' or a subclass of it
```

- **An interface** is satisfied by a class that implements it, directly or through a base.
- **A class** is satisfied by that class or a subclass.
- In the body of a generic function or class, a method called on a value of type `T` is looked up in its constraint ([6.7.6](#6-7-6-a-template-s-body)): `a.compare(b)` above is `Comparable<T>`'s `compare`. Each instance still calls the real method of its type directly, never through the interface: there is no run-time cost.
- The constraints travel in the text of a generic that a library ships in its `.fly.h`: a program instantiating it is checked against them.
- A type parameter has **one** constraint: `T : A & B` is an error (`a type parameter has one constraint`).
- Up to 0.17.0 a constraint was read and dropped: an instance that did not satisfy it compiled, and a method called on a `T` value was not found (`maxOf` above: `no function or method named 'compare' matches this call`).

**`Equatable`, `Comparable` and `Hashable`.** `fly.data` declares three interfaces the compiler knows:

```fly
interface Equatable<T>  { bool equals(const T o) }
interface Comparable<T> { int compare(const T o) }    // < 0, 0, > 0
interface Hashable<T>   { int hash() }
```

| Type | Satisfies them | `equals` / `compare` / `hash` |
|---|---|---|
| numbers, `bool`, `pointer` | on its own | by value; signed or unsigned as the type; `-0.0` equal to `0.0`, every NaN equal and after every number; `false < true` |
| `string` | on its own | byte by byte, a prefix before the longer string |
| enums | on its own | by the value of the entry |
| structs | when every member does (its bases' included) | member by member, in declaration order |
| classes | only by implementing the interface | the class's own method |

A value of the first four kinds has the three methods without declaring them: `x.compare(y)`, `x.equals(y)` and `x.hash()` with `y` of the type of `x` compile to the code the `fly.data` containers use (the hash is seeded per process, the same as `Map`'s). A struct with an object, an array or an interface among its members satisfies none of them: comparing it would compare references. A class satisfies one only by implementing it — two objects with equal fields may be two different things, and only the class knows:

```fly
class Person : Comparable<Person> {
    int age
    public int compare(const Person o) {
        return this.age - o.age
    }
}

Person p = maxOf(ann, bob)   // Person's compare
int    n = maxOf(3, 7)       // two integers compared, no call
```

#### 6.7.6 A Template's Body

A generic function or class is checked once, where it is written, with its type parameters left abstract (from 0.18.0, fly-lang/fly#383) — whether a program uses it or not. In the body, a value of type `T` does only what its constraint declares:

- **without a constraint**, it is declared, copied, assigned to a `T`, passed where a `T` goes and returned;
- **with an interface constraint**, it also calls the interface's methods (`a.compare(b)`);
- **with a class constraint**, it also calls the class's methods, reads its fields, and is stored where that class goes (`Animal x = t`).

No operator applies to a `T` — `a + b`, `a < b`, `a == b`, `-a`, `a == null` — because a constraint declares methods: `Comparable<T>` gives `compare`, not `<`. A `T` converts to nothing but itself, and is stored only where a `T` goes. No static method is called through a type parameter: an interface declares none. A `nofail` template is checked like a `nofail` function.

```fly
class Sum<T> {
    T total
    public void add(const T x) {
        this.total = this.total + x    // error: no operator applies to the type parameter 'T': call a method its constraint declares
    }
}

class Runner<T> {
    T job
    public void go() {
        this.job.run()                 // error: no function or method named 'run' matches this call
    }
}

int asInt<T>(const T a) {
    return (int)a                      // error: cannot convert 'T' to 'int': a type parameter converts to nothing but itself
}

T make<T>() {
    return T.create()                  // error: no static method is called through the type parameter 'T'
}
```

`Runner` needs the constraint it relies on: `class Runner<T : Job>`, or an interface that declares `run`.

- An error in a template is reported where the template is written, to whoever compiles it: a library's templates are checked when the library is built, not in the program that uses them.
- Each instance is still compiled on its own, with the real types: a call through a constraint is a direct call.
- The `fly.llvm` intrinsics of the std (`slotCmpT`, `slotHashT`, …) accept any `T`.
- Up to 0.17.0 the body of a generic class was checked only in its instances (an unused one with an error compiled), and a generic function's body could use a `T` as any type (`a + b`, `(int)a`) as long as every instance could.


#### 6.7.7 Methods That Restrict the Class's Type Parameter

A method of a generic class may ask more of `T` than its class does (from 0.18.0, fly-lang/fly#386). It restates the class's type parameter, with a constraint, between `<>` after its name; no keyword:

```fly
import fly.data.*

public class Pair<T> {
    T a
    T b
    public Pair(const T a, const T b) {
        this.a = a
        this.b = b
    }
    public T first() {                         // every T
        return this.a
    }
    public T max<T : Comparable<T>>() {        // only when T is Comparable
        if this.a.compare(this.b) >= 0 {
            return this.a
        }
        return this.b
    }
}

Pair<int> nums = new Pair<int>(3, 7)
int m = nums.max()                              // 7
Pair<Socket> socks = new Pair<Socket>(s1, s2)   // fine: Pair<T> asks nothing of T
Socket f = socks.first()                        // fine
Socket x = socks.max()                          // error: 'max' needs 'Socket' to implement 'Comparable<Socket>'
```

- The `T` of `max` is not a new type: it is the class's `T`, restricted for this method. The method exists only for the instances that satisfy the constraint; calling it on another is an error at the call, and that instance has no code for it.
- In its body `T` satisfies the class's constraint and the method's. Each place writes one constraint, so `Table<K : Hashable<K>, V>` with `List<K> sortedKeys<K : Comparable<K>>()` has a `K` that is `Hashable` and, in `sortedKeys`, `Comparable` too. If both constraints declare a method of the same name and parameters, calling it is ambiguous: `both constraints of the type parameter 'K' declare 'key': the call is ambiguous`.
- A method that does not restrict `T` cannot call one that does: its body is checked with `T` as the class declares it ([6.7.6](#6-7-6-a-template-s-body)) — `'max' needs 'T' to implement 'Comparable<T>'`. One that restricts `T` the same way can.
- Written without a constraint (`T get<T>()`) it restricts nothing: `'T' is a type parameter of its class: a method restates it only to add a constraint`.
- It may declare type parameters of its own as well: `public U choose<T : Comparable<T>, U>(const U x, const U y)`. Its type arguments name only its own (`choose<string>(…)`): the restricted `T` is never written.
- Like a generic method ([6.7.4](#6-7-4-generic-methods)) it is **not virtual**: an interface does not declare one, it is not `abstract`, it stands for no method of a base, and no method of a subclass stands for it (`it is a method of 'Box' that restricts its class's type parameter, and such a method is not overridden`).
- **A method without a slot of an instance is compiled only when it is called.** In an instance of a generic class (`List<int>`), a `private` method and one that restricts `T` get code only when some call reaches them (a `static` one is the generic class's own, above); the methods with a slot of the table of virtual methods are always compiled. This is the C++ rule for the members of a class template.
- Up to 0.17.0 a method could not restate `T`: the constraint went on the class (`class Pair<T : Comparable<T>>`), and then `Pair<Socket>` was refused altogether, even to call `first()`.

#### 6.7.8 Managing a List of Strings — fly.data.List\<string\> Pattern

`fly.data.List` is an untyped dynamic array that stores `long` values (raw integers or object addresses). To maintain a **typed list of strings**, wrap each string in a `Wrapper<string>` and store the wrapper reference in the list. Retrieve the wrapper and call `.get()` to recover the string.

```fly
import fly.data.list
import fly.data.wrapper

void main() {
    List lst = new List()

    // Box each string into a Wrapper<string>
    Wrapper<string> a = new Wrapper<string>("apple")
    Wrapper<string> b = new Wrapper<string>("banana")
    Wrapper<string> c = new Wrapper<string>("cherry")

    lst.add(a)
    lst.add(b)
    lst.add(c)

    // Iterate — retrieve wrapper, then unwrap the string
    int total = lst.size()   // total = 3
    for int i = 0; i < total; i++ {
        Wrapper<string> item = lst.get(i)
        string text = item.get()
        // use text …
    }

    delete a
    delete b
    delete c
    delete lst
}
```

The same pattern applies to any heap-allocated type: `Wrapper<int>`, `Wrapper<MyClass>`, etc.

| Goal | Approach |
|---|---|
| Store strings in a list | `Wrapper<string>` + `List` |
| Store ints in a list | `Wrapper<int>` + `List` (or raw `long` directly) |
| Single typed value | `Wrapper<T>` alone |

---

## 7. Enumerations

### 7.1 Enum Declaration

Enumerations define a set of named constants. Enums **cannot extend** any other type.

An enum has at least one constant (a variable of the enum starts at the first one), each constant is named once, and neither the enum nor a constant may be named by a reserved word ([2.1](#2-1-keywords)). From 0.16.0 each is a compile error: `enum 'Mode' declares no constant: an enum has at least one`, `constant 'ON' is declared twice in enum 'Mode'`, `'while' is a reserved word and cannot be used as a name`. Up to 0.15.x they were accepted.

**Syntax:**
```
Enum ::= [ Modifiers ] 'enum' Identifier '{' EnumEntryList '}'
EnumEntryList ::= EnumEntry ( ',' EnumEntry )*
EnumEntry ::= Identifier [ '=' Expr ]
```

**Written values** (from 0.20.0, fly-lang/fly#443). A constant may be given its
value: a constant integer expression that fits an `int` (literals, constants of
other enums through `.value`, `static const` fields, operators over them). A
constant without one takes the value after the previous constant's; the first
takes `0`, so an enum with no written value is numbered `0, 1, 2…` as before.
Two constants of one enum with the same value are an error
(`the enum constants 'A' and 'C' have the same value, 1`), and so is a value
that is not a constant or does not fit an `int`. Written values never move when
a constant is added, which is what a set of error codes needs (see
[Fail Statement](#9-7-2-fail-statement)).

```fly
public enum StrError {
    NOT_A_NUMBER = 1,
    OUT_OF_RANGE,          // 2
    TOO_LONG = 10
}
```

**Examples:**
```fly
// Simple enum with comma-separated entries
enum Color {
    RED, GREEN, BLUE
}

// Public enum
public enum Status {
    IDLE, RUNNING, STOPPED, FAILED
}


// Multi-line enum for readability
enum Direction {
    NORTH,
    SOUTH,
    EAST,
    WEST
}
```

### 7.2 Using Enums

**Examples:**
```fly
void processColor() {
    // Declare and initialize
    Color c = Color.RED
    
    // Assignment
    c = Color.BLUE
    
    // Pass to function
    setColor(Color.GREEN)
    
    // Compare
    if c == Color.RED {
        // handle red
    }
}

void setColor(const Color c) {
    // use color
}
```

Every constant has a **`.value`** — the number written for it, else the one after
the previous constant's, from `0` (`Color.RED.value` is 0, `Color.BLUE.value` is
2) — and a **`.name`**, the declared identifier (`"RED"`); both work on a constant
and on a variable. An enum variable declared **without an initializer holds `0`**:
the first constant of an enum with no written values (after `Color c`,
`c == Color.RED` is true). In an enum where no constant is `0` (`StrError` above)
such a variable equals none of them, and its `.name` is `""`. Up to v0.15.2 values
started at 1 and an uninitialized enum variable equalled none of the constants.

---

## 8. Expressions

### 8.1 Primary Expressions

#### 8.1.1 Literals

```fly
42              // integer literal
3.14            // float literal
true            // boolean literal
"string"        // string literal
null            // null literal
```

#### 8.1.2 Identifiers

```fly
myVariable      // simple identifier
obj.field       // member access
array[0]        // array access
```

#### 8.1.3 Array Subscript

`xs[i]` reads or writes one element of an array. The index is any integer expression; the element takes the array's element type.

```fly
int[] k = {5, 6, 7}

int x = k[1]        // read  → 6
k[0] = 40           // write
int y = k[x - 5]    // the index is an ordinary expression
```

**Both forms are bounds-checked at run time**, and on both sides: the index is compared against the array's `size` field and must satisfy `0 <= i < size`. A negative index is caught as surely as one past the end — the check is signed precisely so it can be.

An out-of-range access **fails** with the dedicated error code `2989` (`0x0BAD`; a shift count out of range fails with `2990`, a conversion from a floating-point value out of range with `2991`, a sized array declared with a negative size with `2992`, from 0.16.0), which behaves like any other `fail`: it propagates to the caller, sets the exit code of `main`, and can be intercepted with `handle`. Its message says where: uncaught, the program prints `error 2989: index out of range at main.fly:4:5`.

> **Reading the code from a shell.** `main` returns 2989 on every platform, but POSIX passes only the low 8 bits of a process status through `wait()`, so a Unix shell reports `173`. Windows preserves the full value. Intercepting with `handle` — below — is unaffected and is the portable way to inspect the code.

```fly
void demo() {
    int[] k = {5, 6, 7}

    handle {
        int bad = k[9]      // out of range → fail 2989
    }
    bool caught = error     // ← true; execution continues after the handle
}
```

A caught failure leaves the array — and every other local — untouched and still usable: control resumes in the same scope, so nothing is released early.

What the subscript yields depends on the element type, and follows the ownership rules of §6.6: a **number** is a value, a **class** element is the instance itself (a reference), a **struct** element is copied by value, and a **string** element is a borrow that takes a reference of its own when it is bound to a slot.

> **Note.** Chaining a subscript directly into a member access — `cells[0].set(7)` — is accepted by the self-host compiler but **not** by the reference, whose subscript does not chain. For code that must build with either, bind the element first: `Cell c = cells[0]` then `c.set(7)`.

#### 8.1.4 Parenthesized Expressions

```fly
(a + b)
(x * y + z)
```

### 8.2 Unary Expressions

**Syntax:**
```
UnaryExpr ::= ( '++' | '--' | '!' | '-' ) Expression
            | Expression ( '++' | '--' )
```

Unary `-` negates any numeric operand (`-5`, `-x`, `-(a * 2)`, `-2.5`).
There is **no** unary `+`. Postfix `++`/`--` bind **same-line only** — a
`++`/`--` at the start of a line is always a prefix statement.

**Examples:**
```fly
// Pre-increment/decrement
++counter
--index

// Post-increment/decrement
value++
count--

// Logical negation
!flag
!isActive

// Unary minus/plus
-value
+number
```

### 8.3 Binary Expressions

#### 8.3.1 Arithmetic Operators

```fly
a + b           // addition
x - y           // subtraction
m * n           // multiplication
p / q           // division
r % s           // modulo
```

Integer `/` truncates toward zero and `%` takes the sign of the dividend
(`-17 / 5` is `-3`, `-17 % 5` is `-2`). From 0.15.0 both are **checked in every
build**:

- a zero divisor stops the program with
  `error 134: division by zero at main.fly:2:5` and exit code 134;
- the minimum value of a signed type divided by `-1` (`-2147483648 / -1`, whose
  result does not fit) stops it with `error 134: integer overflow: the minimum
  value divided by -1 at …`;
- `%` by `-1` is always `0`, the minimum value included.

The compound forms `/=` and `%=` are checked the same way. A constant divisor
(`x / 2`) costs nothing: the check is resolved at compile time. Floating-point
division follows IEEE 754 instead: `1.0 / 0.0` is infinity, not a trap.
On `float` and `double`, `%` is the remainder of the division with the sign of the
dividend, like C's `fmod`: `7.5 % 2.0` is `1.5`, `-7.5 % 2.0` is `-1.5` (from 0.16.0;
up to 0.15.x it stopped the compiler with an internal error).

`+`, `-` and `*` on integers are **checked in every build** from 0.15.0 too, like
`++`, `--` and unary `-`: a result that does not fit its type stops the program
with `error 134: integer overflow in '+' at main.fly:2:5`. That covers signed and
unsigned types alike (`uint` `3 - 5` stops), and a compound assignment computed in
a wider type must still fit its variable (`short s = 32000; s += 1000` stops with
`the result does not fit in 'short'`). Not checked: `pointer` arithmetic (address
offsets wrap by design), shifts and bitwise operators, and explicit casts
(`(byte)300` is `44`). When the wrapping result is the point — a hash, a checksum,
a random generator — ask for it: `math.wrapAdd(a, b)` and its siblings in `fly.math`.

**What is certain to stop is a compile-time error** (from 0.16.0, fly-lang/fly#200).
An expression whose operands are constants is computed by the compiler, and where
the program would stop on it, the compiler stops instead, at the operator:

```fly
int a = 2147483647 + 1       // error: integer overflow in '+': the result of these
                             //        constants does not fit 'int'
long l = 2147483647 + 1      // the same error: the sum is computed in int;
long ok = (long)2147483647 + 1   // computed in long: 2147483648
int b = -(-2147483647 - 1)   // error: integer overflow in '-'
int c = x % 0                // error: division by zero in '%' (any dividend)
int d = 1 << 40              // error: shift count 40 out of range for 'int'
```

The same rule as at run time decides: the operator's type is the type of its
operands, not of where the result is stored. Up to 0.15.x an overflow between
constants wrapped silently (`2147483647 + 1` was `-2147483648`, `65536 * 65536`
was `0`), and a division by the constant 0 or a constant shift count out of range
stopped only when the program ran.

**What an operator computes with** (from 0.24.0, fly-lang/fly#519). An operand of
another kind is an error at the operator:

| Operators | Operands |
|---|---|
| `+` `-` `*` `/` `%`, `-x`, `x++`, `x--` | numbers, a `pointer` included; `+` also joins two strings |
| `<<` `>>` | two integers |
| `&` `\|` `^` | two integers, or two `bool` |
| `&&` `\|\|` `!` | `bool` and numbers (a [truth value](#3-1-4-numeric-conversions)) |

A struct, an object, an array, an enum value and `null` are none of these, and a `bool`
is no number. The compound assignments follow their operator. On a `float` or a `double`
`x++` is `x += 1` and `x--` is `x -= 1`.

```fly
Time a = time.monotonic()
Time b = time.monotonic()
Time d = b - a               // error: this operator cannot be applied to operands
                             //        of type 'Time' and 'Time'
int n = 3 + true             // error: 'int' and 'bool': write 3 + (int)true
double e = 1.5 << 1          // error: 'double' and 'int': a shift works on bits
Color c = Color.RED + 1      // error: 'Color' and 'int'; Color.RED.value is an int
bool both = isOpen & isFull  // ok: both operands are evaluated
```

Up to 0.23.0 most of these stopped the compiler with an internal error, and some
compiled: `true + true` was `false`, and `Color.BLUE + Color.BLUE` gave a value that
is no constant of `Color`.

#### 8.3.2 Comparison Operators

```fly
a == b          // equal to
x != y          // not equal to
m < n           // less than
p > q           // greater than
i <= j          // less than or equal
k >= l          // greater than or equal
```

Numbers of different types compare in their common type (`int` with `long` as `long`,
an integer with a `double` as `double`). On floating-point values the comparisons follow
IEEE 754: NaN is unordered, so every comparison with it is `false` except `!=`, which
is always the opposite of `==` (`n != n` is `true` when `n` is NaN; up to 0.15.x it was
`false`). A `bool` orders `false` before `true`.

Two strings compare byte by byte (from 0.16.0): `==` when they have the same bytes,
`<` `<=` `>` `>=` in the order of `str.compare` — the first byte that differs decides,
read as unsigned (for UTF-8 text, the order of the code points), and a prefix sorts
first:

```fly
"abc" < "abd"   // true
"ab" < "abc"    // true: a prefix sorts first
"b" > "abc"     // true: the first byte decides
"abc" <= "abc"  // true
```

Up to 0.15.x `<` `<=` `>` `>=` on strings compiled as `==`.

Two objects compare by identity, and an object with `null`. An object or a string
next to a value of another kind (`obj == 5`, `s == n`) is an error at the operator
(from 0.24.0; up to 0.23.0 an internal error of the compiler). A `pointer` compares with
`null` as with `0` (from 0.24.0).

**An enum value compares with its own enum** (from 0.24.0, fly-lang/fly#526), and with a
number through `.value`:

```fly
c == Color.RED       // ok
c == 1               // error: 'Color' and 'int'
c.value == n         // ok, n of any integer type
c == Size.SMALL      // error: 'Color' and 'Size'
```

`error.code` compares with a constant of any enum ([9.7.4](#9-7-4-handle-statement)); once
in an `int` variable it is a number, `code == AppError.NO_USER.value`. Up to
0.23.0 an enum also compared with an `int`; next to a `long` the compiler stopped.

Arrays are not compared: `a == b`, `a < b` and the others on an array are a compile
error (`this operator cannot be applied to operands of type 'array' and 'array'`,
from 0.16.0; up to 0.15.x an internal error of the compiler). Compare the elements
in a loop.

#### 8.3.3 Logical Operators

```fly
flag1 && flag2  // logical AND
cond1 || cond2  // logical OR
```

Both operators **short-circuit**: the right operand is evaluated only when the
left one does not already decide the result. `a && f()` never calls `f()` when
`a` is `false`, and `a || f()` never calls `f()` when `a` is `true` — so the
right operand may safely guard on the left (`p != null && p.ready()`).

#### 8.3.4 Bitwise Operators

```fly
a & b           // bitwise AND
x | y           // bitwise OR
m ^ n           // bitwise XOR
p << 2          // left shift
q >> 1          // right shift
```

A shift count must be at least 0 and less than the width of the type (32 for an
`int`): `1 << 32` and `1 << -1` **fail** (from 0.16.0) with the code `2990` and
`shift count out of range at main.fly:4:12`, like an index out of range (a
`handle` catches it). `>>` is arithmetic on a signed type (`-8 >> 1` is `-4`) and
logical on an unsigned one. Up to 0.15.x the result was undefined: the CPU's
masked count at `-O0` (`1 << 40` was `256`), whatever the optimizer derived above it.

### 8.4 Assignment Expressions

**Syntax:**
```
Assignment ::= Identifier AssignOp Expression
AssignOp   ::= '=' | '+=' | '-=' | '*=' | '/=' | '%=' 
             | '&=' | '|=' | '^=' | '<<=' | '>>='
```

**Examples:**
```fly
// Simple assignment
x = 10
name = "Fly"

// Compound assignment
a += 5          // a = a + 5
b -= 3          // b = b - 3
c *= 2          // c = c * 2
d /= 4          // d = d / 4
e %= 7          // e = e % 7

// Bitwise compound assignment
f &= mask       // f = f & mask
g |= flag       // g = g | flag
h ^= toggle     // h = h ^ toggle
i <<= 2         // i = i << 2
j >>= 1         // j = j >> 1

// Appending to a string
s += "!"        // s = s + "!"
```

`+=` appends to a `string` variable, field or array element, as `s = s + t`
does, with `s` evaluated once; the old value is released after the new one is
built, so `s += s` doubles `s`. No other compound operator applies to a string.
Up to 0.15.x (the v0.15.2 seed included) `s += t` was refused with `compound
assignments on strings are not yet supported by the self-host compiler`.

**An object is not its address** (from 0.24.0, fly-lang/fly#519). No number, a `pointer` included, goes into a class or a struct variable, and neither goes into a number: `long n = obj`, `pointer p = obj`, `Node x = p` and `Node x = 5` are errors (`cannot assign a value of type 'Node' to a variable of type 'long'`), in an array literal too. Up to 0.23.0 they compiled: the number was the address of the object, and an object made from a number was read at that address.

**What a class or an enum variable takes.** A class value is accepted where its own class, one of its bases or one of its interfaces is expected: in a declaration, an assignment, a `return`, a field initializer and a struct literal. An unrelated class, or a base where a subclass is expected, is an error (`cannot assign a value of type 'Cat' to a variable of type 'Dog'`); two classes with the same short name from two namespaces are named in full (`probe.right.P`, `probe.left.P`). An enum variable takes only its own enum, not a number (`Color c = 7` is an error from 0.24.0; it made a value that is no constant of `Color`). `null` goes into any class variable. Up to 0.15.x (the v0.15.2 seed included) only the kind was checked, so any class went into any class variable and any enum into any enum variable.

```fly
class Animal {
}
class Dog : Animal {
}
class Cat {
}

Animal a = new Dog()    // ok: Dog derives from Animal
Dog d = new Cat()       // error: Cat is not a Dog
Dog e = a               // error: an Animal is not a Dog
```

**What can be assigned.** The left side of `=` and of a compound assignment
(`+=` …), and the operand of `++` and `--`, must be a variable, a parameter, a
field or an array element. Anything else is a compile error from 0.16.0:

```fly
3++             // error: cannot assign to a constant: only a variable, a field or an array element can be assigned
f() = 2         // error: cannot assign to the result of a call: …
x + 1 = 2       // error: cannot assign to the result of an expression: …
E.A = E.A       // error: cannot assign to a constant: …
this = other    // error: cannot assign to 'this': …
```

Up to 0.15.x most of these stopped the compiler with an internal error
(`backend module verification failed`), and `null = null` and `this = other` were
accepted (the second one rebound `this` for the rest of the method).

#### 8.4.1 Assignment vs Equality: Important Distinction

Fly clearly distinguishes between the **assignment operator** `=` and the **equality comparison operator** `==`:

- **`=` (Assignment)**: Stores a value into a variable. This is a statement-level operation.
- **`==` (Equality)**: Compares two values for equality. This is an expression that evaluates to a boolean.

**Examples:**
```fly
// Assignment: stores the value 5 into variable x
x = 5

// Equality comparison: compares x with 5, evaluates to boolean
if x == 5 {
    // x is equal to 5
}

// Assignment with equality comparison on right side
result = x == 5    // result gets true or false

// Complex example
a = a + 1          // a = (a + 1) - addition then assignment
b = a == 10        // b = (a == 10) - comparison then assignment
```

**Parser Representation:**
Under the hood, the parser creates different AST structures:
- Assignment `a = expr` creates `ASTBinaryOp(OP_BINARY_ASSIGN)` with left=`a` and right=`expr`
- Equality `a == b` creates `ASTBinaryOp(OP_BINARY_EQ)` with left=`a` and right=`b`
- Assignment with equality `a = (b == c)` creates nested structure:
  - Outer: `ASTBinaryOp(OP_BINARY_ASSIGN)` with left=`a`
  - Right child: `ASTBinaryOp(OP_BINARY_EQ)` with left=`b` and right=`c`

**Common Mistake:**
```fly
// WRONG: Using = instead of == in condition
if x = 5 {        // This assigns 5 to x, then evaluates the result
    // ...
}

// CORRECT: Using == for comparison
if x == 5 {       // This compares x with 5
    // ...
}
```

### 8.5 Ternary Conditional Expression

**Syntax:**
```
TernaryExpr ::= Condition '?' TrueExpr ':' FalseExpr
```

**Examples:**
```fly
result = condition ? valueIfTrue : valueIfFalse
max = a > b ? a : b
status = isActive ? Status.RUNNING : Status.IDLE
```

The two branches need a **common type**, which is the type of the expression:
two numbers (the wider one; a `double` beats any integer; at one width a
signed and an unsigned mix only as in arithmetic, see [3.1.4](#3-1-4-numeric-conversions),
and `c ? 1 : aUint` is a `uint`), two strings, two `bool`s, two arrays of one
type, two values of one enum, or two classes of which one derives from the
other (the base: `c ? aDog : anAnimal` is an `Animal`). `null` goes with a
class or a `pointer`, and with nothing else (an error from 0.24.0). From 0.22.0 two function values go together when their parameters and
returns are the same: named functions, lambdas, variables, in any mix. When only
one side is `nofail`, the result can fail (fly-lang/fly#504):

```fly
(int)(const int) f = up ? twice : half
int r = apply(up ? twice : (const int x) {
    return x + step
}, 4)
```

In a call argument one side must say the type: two lambdas there are an error (`a
lambda needs a function type to go to`); declare a variable first. Anything else is an error from 0.16.0: `int x = c ? 1 : "two"` gives
`the two branches of '?:' have no common type: 'int' and 'string'`. Up to 0.15.x
(the v0.15.2 seed included) it compiled, and read one branch as the other
type: garbage, or an invalid memory access.

### 8.6 Function Call Expressions

**Examples:**
```fly
// Function call without arguments
result = calculate()

// Function call with arguments
sum = add(10, 20)
process(x, y, z)

// Method call
obj.doSomething()
person.getName()

// Call through a function value (3.5)
cmp(a, b)
```

### 8.7 Array Value Expressions

**Examples:**
```fly
// Empty array
empty = {}

// Array with values
values = {1, 2, 3, 4, 5}
matrix = {% raw %}{{1, 2}, {3, 4}}{% endraw %}
```

Each literal allocates its **own** reference-counted buffer, and a nested literal allocates one per level — `matrix` above is three buffers, the outer one holding the two rows. They are released like any other array (see [6.6](#6-6-allocation-and-lifetime)).

An empty literal allocates nothing at all.

### 8.8 Limits: Nesting and Expression Length

From 0.16.0 the compiler has two documented limits, so that no source, however it
was written or generated, can overflow its stack:

- **Nesting: at most 256 levels**, blocks and expressions together. Each statement
  inside a block is a level deeper than the block, an expression a level deeper
  than its statement, and inside an expression each parenthesis, argument list,
  prefix operator (`!`, `-`, `++`, `--`), cast and assignment adds a level.
  Past it: `nesting too deep (limit 256): blocks and expressions nest at most 256 levels`.
- **Expression length: at most 4096 operators** in one expression: binary
  operators, assignments, `? :`, `.` and `[ ]`, the sub-expressions included. A
  long chain (`x + x + x + …`) is a level of the tree for each operator, though it
  is not nested. Past it: `expression too long (limit 4096 operators): split it with intermediate variables`.

```fly
int total = a1 + a2 + … + a5000     // 4999 operators: error
int part = a1 + … + a2500           // split: each expression under the limit
int total = part + a2501 + … + a5000
```

Both limits fit the compiler's stack with room to spare: like every Fly program
it reserves 8 MB for its main thread (see [Stack](#stack-size)).

Up to 0.15.x (the v0.15.2 seed included) there was no limit, and on Windows
about 450 nested parentheses, or a chain of about 1,500 operators, stopped the
compiler with `fatal error: stack overflow`.

---

## 9. Statements

### 9.1 Expression Statements

Any expression can be used as a statement.

**Examples:**
```fly
// Function call
doSomething()
calculate()

// Increment/decrement
counter++
--index

// Assignment
x = 42
```

### 9.2 Block Statements

**Syntax:**
```
Block ::= '{' Statement* '}'
```

**Examples:**
```fly
{
    int x = 10
    int y = 20
    int z = x + y
}
```

### 9.3 If Statements

**Syntax:**
```
IfStmt ::= 'if' Expression Statement
           ( 'elsif' Expression Statement )*
           [ 'else' Statement ]
```

The condition is a `bool` or a number, which is `false` when it is `0`
(from 0.16.0, see [Numeric Conversions](#3-1-4-numeric-conversions)).

The condition is written **without parentheses around it**: `if (x > 0) {` is an
error (the compiler suggests `if x > 0 {`). Parentheses inside it group as usual —
`if (a + b) * 2 > c {` is fine. The same holds for `elsif`, `while`, `switch`, `for`
and for-in.

**Examples:**
```fly
// Simple if
if condition {
    // code
}

// If-else
if x > 0 {
    positive = true
} else {
    positive = false
}

// If-elsif-else
if a == 1 {
    b = 0
} elsif a == 2 {
    b = 1
} elsif a == 3 {
    b = 2
} else {
    b = -1
}

// Inline if (without braces)
if condition doSomething()
```

### 9.4 Switch Statements

**Syntax:**
```
SwitchStmt  ::= 'switch' Expression '{' CaseClause* [ DefaultClause ] '}'
CaseClause  ::= 'case' Expression ( ',' Expression )* ':' Statement+
DefaultClause ::= 'default' ':' Statement*
```

**Examples:**
```fly
switch value {
    case 1:
        result = "one"
    case 2:
        result = "two"
    case 3, 4:
        result = "three or four"
    default:
        result = "other"
}

switch value {
    case 0:
        result = "zero"
        if strict {
            break              // leaves the switch early
        }
        result = "zero, relaxed"
    default:
        result = "other"
}
```

**No fall-through** (from 0.15.0): when a case body ends, the switch ends — it
never continues into the next case or into `default`, so a `break` at the end of
a case is not needed (it is still allowed, and `break` in the middle of a body
leaves the switch early). Several values share one body by being listed in one
case: `case 3, 4:`. A case with **no statements** is a compile-time error: up to
0.14 it shared the next case's body (C stacking), and the same text must not
quietly turn into a case that does nothing. Case bodies may be braced:
`case 1: { r = 10 }`.

**Subject and labels** (checked from 0.16.0): the value a switch selects on is
an integer, a `bool` or an enum value — not a `string`, a floating value, a
`pointer` or an object. Each label is a **constant** of that type: a literal,
an enum constant (`Color.RED`), a `static const` field, a local constant (from
0.18.0: a `const` local whose initializer is itself a constant,
[4.1](#4-1-local-variables)), or an expression over them (`2 * 3 + 1`,
`(byte)300`, `WIDTH * 2`); a variable is not a label, and neither is a `const`
local whose initializer is not a constant (`const int k = compute()`). A
label must fit the type of the value (`case 300:` over a `byte` is an error, as
is `case -1:` over a `uint`), an enum switch takes only the constants of its own
enum, and no value may appear as a label twice, in one case's list or across
cases. Up to 0.15.x none of this was checked: most mistakes stopped in the LLVM
backend, and a label outside the type was cut to it and matched (a `byte` 44
took `case 300:`).

**A switch over an enum handles every value** (from 0.18.0). With no
`default`, its cases must name every constant of the enum; one that leaves a
constant out is a compile error that lists what it misses:
`switch over 'Shape' has no default and does not handle: TRI`. A constant
counts however its label is written (`Shape.TRI`, a `static const` or a local
constant holding it).
A switch that handles every constant, and whose case bodies all `return` or
`fail`, counts as returning on every path ([5.4](#5-4-return-values)): the
function needs no `return` after it, and one written there is still accepted.
A `default` still opts out: the cases may then leave constants to it. A
switch over an integer or a `bool` needs neither.

```fly
enum Shape { CIRCLE, RECT, TRI }

int sides(const Shape s) {
    switch s {
        case Shape.CIRCLE:
            return 0
        case Shape.RECT:
            return 4
        case Shape.TRI:
            return 3
    }
}
```

Up to 0.17.0 a missing constant was only a warning (`non-exhaustive-switch`),
the values left out went through the switch doing nothing, and `sides` above
was refused: `'sides' must return a value on every path`.

> Up to 0.14.x the `switch` was C-style: a case body that did not end in
> `break`, `return` or `fail` fell through into the next case body, and stacked
> empty labels (`case 3:` `case 4:`) shared the following body.

### 9.5 Loop Statements

#### 9.5.1 While Loop

**Syntax:**
```
WhileStmt ::= 'while' Expression Statement
```

**Examples:**
```fly
// While
while count < 10 {
    count++
}

// Infinite loop
while true {
    // loop body
    if shouldBreak break
}

// Inline while
while condition doSomething()
```

#### 9.5.2 For Loop

**Syntax:**
```
ForStmt ::= 'for' VarDecl ( ',' VarDecl )* ';' Expression ';' 
            Expression ( ',' Expression )* Statement
```

**Examples:**
```fly
// Standard for loop
for int i = 0; i < 10; i++ {
    // loop body
}

// Multiple initialization and post expressions
for int i = 0, int j = 10; i < j; i++, j-- {
    // loop body
}

// Over an array
for int i = 0; i < length; i++ {
    process(array[i])
}
```

#### 9.5.3 For-In Loop

Fly also provides a **for-in** loop that iterates a loop variable over the elements of a collection expression.

**Syntax:**
```
ForInStmt ::= 'for' Identifier 'in' Expression [ '..' Expression ] Statement
```

**Examples:**
```fly
// Iterate over the elements of a list
for item in items {
    process(item)
}
```

The collection is evaluated once. It is an **array** (the loop walks its elements, see [Arrays](#arrays-reference-counted-freed-automatically)) or an object of a class that is or implements `Iterable<T>` of `fly.data` (from 0.18.0, fly-lang/fly#394; see [the API](@/docs/Fly-API-data.md#iterable)). For such an object the loop is

```fly
Iterator<T> it = items.iterator()
while it.hasNext() {
    T item = it.next()
    process(item)
}
```

and the iterator is **deleted when the loop is left** — at its end, by a `break`, a `return`, or a failure from the body or from the iterator itself; a destructor of the iterator that fails is a failure of the loop (attached to the failure in flight when there is one). The item has the type `T` and is a copy of what `next()` gives, as a local initialized from it. Any other type is an error: `for-in requires an array or a class that implements 'Iterable<T>' (fly.data); type 'Box' does not`. Up to 0.17.0 a class was walked when it had a `pointer size()` and a `get(pointer)` method, by index; `List` now implements `Iterable<T>`, and a class of your own with those two methods implements it to be walked (see [the API](@/docs/Fly-API-data.md#iterable)).

**The loop variable is read-only** (from 0.18.0, fly-lang/fly#397). The variable of a `for … in` — over an array, an `Iterable<T>` or a range — is a copy of the element, or the counter's value: a new value in it would change neither the collection nor the count, so assigning it is a compile error, `cannot assign to 'x': it is the variable of a 'for … in'`. The same holds for `+=` and the other compound assignments, `++` and `--`, a receiver of a multi-assignment, and passing it to a parameter that is not `const`. What it refers to stays writable: a field (`c.count = 1`), an element (`row[0] = 9`), and `delete c` deletes the object it holds. To change the value, copy it into a variable of your own (`int n = i`). Up to 0.17.0 the assignment compiled and changed only the copy.

```fly
for x in xs {
    x = 10            // error: cannot assign to 'x': it is the variable of a 'for … in'
}
```

**Ranges** (from 0.18.0, fly-lang/fly#396). `for i in a..b` gives every integer from `a` to `b`, **`b` included**:

```fly
for i in 0..3 {
    io.print("{i} ")          // 0 1 2 3
}

for i in 0..xs.size() - 1 {   // the indices of a non-empty list
    use(xs.get(i))
}
```

- A range is written only after `for x in`: it is not a value, nothing is allocated, and the loop compiles to a counter. Anywhere else it is an error: `a range 'a..b' is written only after 'for x in': it is not a value`.
- The bounds are integers, each evaluated once, before the loop. `i` has the wider of their two types, and each bound goes into it as an initializer would: an integer literal takes the other bound's type (`0..xs.size()` counts in `pointer`), a signed bound with an unsigned one is the usual error that asks for a cast, and a bound that is not an integer is `the bounds of a range 'a..b' are integers; here 'int' and 'double'`.
- `a > b` runs nothing. The loop never steps past `b`, so `b` may be the largest value of its type (`0..255` over a `byte`) without an overflow.
- `..` binds looser than arithmetic: `n - 1..n + 1` is `(n - 1)..(n + 1)`.
- A number stops before `..`: `0..3` is `0`, `..`, `3`. A `double` may still end in a dot (`1.`), and `2.5.3` is still an invalid number.
- Counting down or by steps stays with the C-style `for`. On an empty list `0..xs.size() - 1` stops at the subtraction (`pointer` cannot go below 0): walk the list itself, `for x in xs`.

### 9.6 Jump Statements

#### 9.6.1 Return Statement

`return` leaves the function. In a function that declares a return type it carries the value — one expression per declared type — and every path through the body must reach one. In a `void` function it takes no value and is used to exit early.

**Syntax:**
```
ReturnStmt ::= 'return' [ Expr { ',' Expr } ]
```

A value must begin on the same line as the keyword: Fly has no statement
terminator, so that is what separates `return` followed by a value from a bare
`return` followed by the next statement.

**Examples:**
```fly
// Hand a value back
return n * n

// One value per declared return type
return a / b, a % b

// Early exit from a void function
if done {
    return
}
```

#### 9.6.2 Break Statement

**Syntax:**
```
BreakStmt ::= 'break'
```

**Examples:**
```fly
while true {
    if condition {
        break  // exit loop
    }
}

switch value {
    case 1:
        doSomething()
        break  // exit switch
}
```

#### 9.6.3 Continue Statement

**Syntax:**
```
ContinueStmt ::= 'continue'
```

**Examples:**
```fly
for int i = 0; i < 10; i++ {
    if i % 2 == 0 {
        continue  // skip even numbers
    }
    process(i)
}
```

**Nothing runs after a jump.** A statement that follows `return`, `break` or
`continue` in the same block, or follows a nested `{ }` block that ends in one of
them, can never run, and is a compile error:

```fly
while true {
    break
    count++     // error: unreachable code: the statement before it always jumps away (return, break or continue)
}
```

After `return` this was already an error; after `break`, `continue` and a nested
block it is one from 0.16.0 (up to 0.15.x the compiler stopped with an internal
error). A `fail` is not counted as a jump: it is commonly followed by the `return`
that the every-path rule asks for.

### 9.7 Error Handling Statements

Fly error handling is built on two keywords — `fail` and `handle` — and a built-in `error` type. The mechanism is **not** exception-based stack unwinding. Instead, every function receives a hidden first parameter: a pointer to an `error` struct. When `fail` fires, it writes into that struct and either jumps past the surrounding `handle` block (if one exists in the same function) or returns immediately.

**A failure cannot be ignored** (since 0.15.1). After every call to a Fly function that can fail the caller checks the struct: if the callee failed, the caller stops right there and takes the same exit its own `fail` would take — out of the enclosing `handle`, or a return to *its* caller. So the error travels up the call stack, one frame at a time, until a `handle` stops it; an error nobody handles ends the program from `main`.

#### 9.7.1 The Error Type

A failure is a **code**, a **message** and a **trace**. The `error` type is the
built-in type that holds it; a program never declares one. The implicit `error`
variable reads the failure a `handle` consumed:

```fly
handle {
    n = parse(text)
}
if error {                      // did the block fail?
    int c = error.code          // its code
    string m = error.message    // its message, "" when it has none
    string t = error.trace      // where it comes from
}
```

`error.code`, `error.message` and `error.trace` (from 0.20.0) are described with
the [Handle Statement](#9-7-4-handle-statement).

#### 9.7.2 Fail Statement

`fail` signals an error. It takes a code, a message, or both, in any order.

**Syntax:**
```
FailStmt ::= 'fail' [ Expr [ ',' Expr ] ]
```

**Forms:**
```fly
fail                                  // code 1, no message
fail 404                              // code 404
fail "file not found"                 // code 1, message "file not found"
fail 404, "not found"                 // code 404, message "not found"
fail StrError.OUT_OF_RANGE, "out of the range of an int"
fail error                            // the handled failure again (see below)
```

**The code or the message starts on the line of the `fail`** (from 0.24.0,
fly-lang/fly#521). A `fail` alone on its line is the whole statement, and the
next line is a statement of its own; after a comma the message may go on the
next line:

```fly
void check(const bool ok) {
    if ok == false {
        fail
    }
    fail 404,
            "not found"
}
```

Up to 0.23.0 a bare `fail` read the next line as its code or its message.

**The code** is an `int` or an **enum value** (from 0.20.0, fly-lang/fly#443):

- An integer operand converts as an `int` declaration would take it, so
  `fail aLong`, `fail aUint` and `fail 3000000000` need a cast (`the code of a
  fail is an 'int': a 'long' needs a cast`).
- An enum constant or an enum variable is the code, and the failure
  **remembers its enum**: a `handle` tells `AppError.NO_USER` from the constant
  of another enum with the same number, and the report names it
  (`error AppError.NO_USER (2): no such user`). A program or a library keeps its
  codes in an enum with written values, and numbers them freely.
- **`0` is not a code**: it means "no failure". A constant `0` is a compile
  error (`the code of a fail cannot be 0, which means no failure ('0')`, the same
  for an enum constant whose value is `0`), and a variable that holds `0` at run
  time fails with the code `1`. Up to 0.19.0 `fail code` with `code` at `0`
  failed with nothing: the program went on and exited with `0`.

Any other operand is an error: a `float`, a `bool`, a struct, an array, two
codes or two messages (`fail takes at most one string message`). **A failure
carries no object** (from 0.20.0, fly-lang/fly#445): `fail new MyError()` and
`fail 1, "oops", new Ctx()` are compile errors, `a fail carries no object
('Ctx'): it takes a code (an integer or an enum value) and a string message`.
Up to 0.19.0 a failure could carry an object that no `handle` could read; the
handle deleted it, and the code after every `handle` had to check for a
destructor that failed. Up to 0.15.x (the v0.15.2 seed included) the compiler
took any operand: the last code or message won, a `bool` or a `float` became
code `1`, and `fail 3000000000` failed with a negative code while the process
exited `0`.

**Behavior of `fail`:**

| Context | What happens |
|---|---|
| Inside a `handle` block (same function) | Writes to error struct; jumps directly to the `safe` block (skips remaining handle body) |
| Outside any `handle` (no enclosing handle in the current function) | Writes to error struct; returns `void` immediately |

Any code after `fail` within the same basic block is unreachable.

The operands are evaluated first, all of them, and only then written to the
error: a message may be any string expression, a call included
(`fail 400, str.concat("bad field: ", name)`). The error keeps its own copy of
the message, so a temporary message is moved into it.

> **0.15.1 and 0.15.2** wrote the code before evaluating the message: when the
> message came from a call (a `+` with a `str.convert(...)` in it included, like
> the `fly.assert` messages), the check after that call saw the code already set
> and the message was lost — `error 1` instead of `error 1: …`. Fixed in 0.16.

```fly
void validate(const int age) {
    if age < 0 {
        fail 400, "age must be non-negative"
        // unreachable
    }
    if age > 150 {
        fail 1001
    }
    // continues here if no fail
}
```

#### 9.7.3 Automatic Error Propagation

Every function (except `main`) has a hidden first parameter: a pointer to the caller's error struct. When a function fails **without** a `handle` in its own body, it writes to that pointer and returns. Right after the call, the caller tests the struct's code; when it is set, the caller stops too:

- inside a `handle` block, it jumps past the block (the handle consumes the error);
- inside a suite `case`, it ends the case (reported as that case's failure);
- otherwise it frees its locals and returns, leaving the error for its own caller.

```fly
void fetchData() {
    fail 503, "service unavailable"   // writes the error, returns
}

void load() {
    fetchData()   // failed: load returns here, the error goes on up
    parse()       // NOT reached
}

void main() {
    load()        // failed: main stops here
    // main() prints "error 503: service unavailable" to stderr
    // and exits with code 503
}
```

Nothing has to be written for this: no annotation on the function, no marker at the call. The check is a load and a branch after the call, and costs nothing else on the success path. Calls into C (the `fly.bridge.c` bridge) and the runtime intrinsics take no error pointer and are not checked.

**Only a call that can bring a failure back is checked** (fly-lang/fly#317). The compiler follows what each function it compiles can do: a `fail` that leaves it, a run-time check whose failure leaves it (a null reference, an index, a shift, a conversion, an array size), a `new` whose constructor or field initializers can fail, a `delete` (a destructor can fail), a call to a function that can fail. A call to a function that can do none of these has no check: in the compiler itself most calls are of that kind. A call keeps its check when the function behind it is not known: a method an override can stand for (not `final`, of a class that is not `final`, or an interface method) and a function of a library whose header does not say `nofail` (next section). Up to 0.16.0 every call was checked. A run-time error that stops the program (integer overflow, division by zero, out of memory) is not a failure and never involved the check. A null reference is a failure since 0.17.0 (fly-lang/fly#367): an access the compiler cannot prove safe counts like an index, one it can (see [Null Initialization](#4-2-2-null-initialization)) does not.

##### Functions that cannot fail: `nofail`

`nofail` after the parameter list says that no failure leaves the function. Its callers do not check after the call — a call through an interface or an overridable method included — and the promise holds at run time: a failure that reaches the edge of a `nofail` function does not go on to its caller. The program prints the failure, then stops with exit code 134:

```fly
int at(int[] xs, int i) nofail {
    return xs[i]
}

void main() {
    int[] xs = {1, 2, 3}
    int v = at(xs, 7)
}
```

```text
error RuntimeError.INDEX (2989): index out of range at main.fly:2:5
  at at (main.fly:2:5)
error 134: a failure cannot leave the nofail function 'at'
```

- A failure handled inside does not leave: a `nofail` function may call functions that fail, inside a `handle`.
- A `fail` written in a `nofail` function outside every `handle` is a compile error, since it certainly leaves: `'fail' cannot leave the nofail function 'check': handle it inside, or drop 'nofail'`.
- An override of a `nofail` method, and the method that stands for a `nofail` interface method — the class's own or one it inherits from a base class — repeat `nofail`: `'area' must be declared 'nofail': the method it overrides of 'Shape' is, and its callers do not check for a failure`. An override may add `nofail` to a method that can fail.
- A constructor can be `nofail` too: `public Box() nofail { }`.
- `nofail` does not change how the function is called: it still receives the error pointer.

**Libraries.** The `.fly.h` of a library writes `nofail` after the functions declared so, and after the ones the compiler found unable to fail that no override can stand for (a function, a constructor, a `static`, `final` or `private` method, a method of a `final` class). A program built against the header skips their check. So whether a library function can fail is part of the library's interface: when it changes, the programs that use the library are compiled again against the new header. An overridable method is never marked by the compiler, since that would bind every override in other libraries; written `nofail` there, it binds them on purpose.

> **Before 0.15.1** a failing callee returned and the caller went on with the next statement, so an error could be silently ignored. Code that relied on that now stops at the call; to go on after a failure on purpose, put the call in a `handle`.

#### 9.7.4 Handle Statement

`handle` creates a guarded region. Failures raised inside it — directly or in
a callee — are **consumed** by the handle instead of reaching the caller.
After the block, the implicit **`error`** variable tells whether the guarded
region recorded a failure.

**Syntax:**
```
HandleStmt ::= 'handle' Block
```

**How it works:**

The compiler emits two LLVM basic blocks for each `handle`:
- **`handle`** — the guarded code
- **`safe`** — the continuation (code after the handle)

When `fail` fires **directly inside the handle body** (same function), execution jumps to `safe`, skipping the rest of the handle body. When `fail` fires **in a callee** (at any depth), the callee returns, and the call inside the handle body jumps to `safe` the same way: the rest of the body is skipped.

**The scopes a failure leaves are cleaned up** (from 0.16.0). On its way to `safe` the failure releases the strings and arrays of every scope it leaves — the handle body and the blocks nested in it, innermost first — as a `return` does. The same holds for a failing `new` and an index out of range. Only the locals declared before the failure count; one whose own initializer failed holds nothing and is skipped. Up to 0.15.x those strings and arrays leaked. An object is never released by the jump (fly-lang/fly#321): code that must release it declares it before the `handle` and deletes it after.

```fly
Res r = new Res()
handle {
    int v = boom()          // fails: execution goes on after the handle
}
delete r                    // on both paths
```

On exit the handle **consumes** the error: the failure never propagates to
the caller, and the implicit `error` variable — automatically in scope after
any handle, no declaration needed — holds the outcome. It reads as a boolean:
`true` when the guarded block recorded a failure, `false` otherwise. Each
`handle` opens a fresh window: a later handle that stays clean resets `error`
to `false`.

The handle consumes the **whole** failure — its code, its message and its trace
— and the failures attached to it: those raised by a destructor while it was in
flight (see [A destructor that fails](#class-heap-allocated-released-with-delete)).
Consuming a failure cannot fail (from 0.20.0: up to 0.19.0 the destructor of the
failure's object could), so no check follows a `handle`, and a function whose
only failures are handled lets none out. A later failure starts empty.

**Reading the failure** (from 0.20.0, fly-lang/fly#444). After a `handle`,
`error.code`, `error.message` and `error.trace` read the failure it consumed,
until the next `handle` or the end of the block that holds the handle. They are
read-only. After a block that did not fail they are `0`, `""` and `""`. Anywhere
else they are a compile error (`no handled failure to read here: 'error.code' is
read after a handle, before the next one and in the block that holds it`). The
failure is kept after the handle only where the code reads it: a `handle`
followed by `if error` alone costs nothing more.

```fly
handle {
    user = find(name)
}
if error {
    switch error.code {
        case AppError.NO_USER:
            io.printLn("no such user")
        case RuntimeError.INDEX, RuntimeError.NULL:
            io.printLn("a bug: {error.message}")
        default:
            io.printLn(error.trace)
            fail error                   // the same failure goes on
    }
}
```

- **Compared with an enum constant** (`error.code == AppError.NO_USER`, `!=`, a
  `case` label of `switch error.code`), `error.code` matches the enum **and** the
  number: two libraries that both use `1` never meet. The labels of one
  `switch error.code` may come from several enums, and may be integers.
- **Compared with an integer**, or copied into an `int`, it is the number alone.
- The enum is known by its full name (namespace and name), so the program and a
  library, static or dynamic, agree on it, and two enums of the same name in two
  namespaces are two enums.
- The failures the language raises by itself have the enum
  `fly.error.RuntimeError`: `CONTAINER_CHANGED` (2988), `INDEX` (2989), `SHIFT`
  (2990), `CONVERSION` (2991), `ARRAY_SIZE` (2992), `NULL` (2993).
- The failures of the standard library have one enum per module (from 0.21.0):
  `FsError`, `NetError`, `JsonError`, `StrError`, `DataError` and the others,
  listed in the [API reference](@/docs/Fly-API.md#error-codes). An index out of
  range in a string or a container of the library is `RuntimeError.INDEX`.

**Failing again: `fail error`** (from 0.20.0, fly-lang/fly#428). Inside
`if error`, `fail error` fails with the failure the handle consumed: the same
code, enum, message and trace, and the failures attached to it. It is how a
function releases what it built and lets the real failure go on:

```fly
List<int> halves(const List<int> xs) {
    List<int> out = new List<int>()
    handle {
        for x in xs {
            out.add(half(x))       // half(5) does: fail 22, "odd"
        }
    }
    if error {
        delete out
        fail error                 // error 22: odd
    }
    return out
}
```

It is allowed only inside `if error`, for the last handle, and takes nothing
else; elsewhere it is a compile error (`'fail error' raises a handled failure
again: it is allowed only inside 'if error', after the handle and in the block
that holds it`). After another `handle` inside that block, `error` is the new
one and needs its own `if error`. A bare `fail` is a **new** failure with code
`1`: it does not carry the handled one.

**Forms:**

**1. Detect and recover:**
```fly
void main() {
    handle {
        riskyOperation()
    }
    if error {
        // failure recorded — take the fallback path
        return
    }
    // success path
}
```

**2. Discard — swallow any failure:**
```fly
void main() {
    handle {
        riskyOperation()
        anotherOp()
    }
    // execution always reaches here; a failure was consumed silently
}
```

**3. Nested handles — the innermost intercepts first:**
```fly
void process() {
    handle {
        handle {
            deepOp()      // a failure here sets the INNER window
        }
        if error {
            fail error    // the same failure, to the outer handle
        }
        followupOp()
    }
    if error {
        // handle the top-level failure
    }
}
```

> **Legacy form.** Older code may name the variable explicitly —
> `error err handle { … }` followed by `if (err)`. The unnamed form with the
> implicit `error` variable is the canonical syntax; the named form is
> deprecated and will be removed.

#### 9.7.5 Where a Failure Comes From

From 0.20.0 a failure knows where it was raised and the calls it went through
(fly-lang/fly#446):

```text
error AppError.BAD_PORT (1): empty port
  at parsePort  (config.fly:5:9)
  at loadConfig (config.fly:11:13)
  at main       (main.fly:21:5)
```

- **The first line** is where the failure was raised: the function and the
  position of the `fail`, or of the statement whose check failed. A method reads
  `Class.method`, a constructor `Class.Class`, a destructor `Class.delete`, a
  lambda `lambda`.
- **The other lines** are the calls the failure left, the innermost first, each
  with the position of the call.
- **`error.trace`** gives the same lines to the program, as a string built when
  it is read. `fail error` keeps the trace and goes on adding to it. A failure of
  a thread keeps its lines through `join`, `Group.wait` and a `wait` function,
  followed by the calls of the thread that took it.
- **The depth is bounded**: the 32 calls nearest to the failure are kept, and a
  last line says how many are missing (`  ... 9 more`).
- **What it costs.** Nothing runs for it while nothing fails: a `fail` points at
  a constant, and only the failing side of the check after a call stores the
  call's position. A failure that happens allocates nothing for its trace. The
  cost is size: measured on the compiler itself (Windows, `-O2`), +6.0% for the
  compiler library and +3.4% for `fly`, and about 10 ns more per function a
  handled failure leaves.
- **Without it.** `--no-error-trace`, or `errorTrace = false` in a profile of
  `Manifest.fly`, builds without the trace: no origin, no calls, and none of the
  names of files and functions it needs in the program. `error.trace` is then
  `""`; the code, the enum and the message stay. A library built without it adds
  no line for its functions.
- File names follow `--debug-prefix-map`, so a build does not carry the paths of
  the machine that made it.

#### 9.7.6 Complete Examples

**Example 1: Propagation without handle**
```fly
void openFile(const string path) {
    if path == "" {
        fail 400, "empty path"
    }
}

void main() {
    openFile("")       // fails with 400: main stops here
    openFile("/tmp")   // NOT called
    // main prints "error 400: empty path" and exits with code 400
}
```

**Example 2: Intercepting with handle**
```fly
void openFile(const string path) {
    if path == "" { fail 400, "empty path" }
}

void main() {
    handle {
        openFile("")       // fails: the handle body stops here
        openFile("/tmp")   // NOT called
    }
    if error {
        // the 400 failure was recorded and consumed here
    }
    openFile("/tmp")       // runs: the error did not get past the handle
}
```

**Example 2b: Going on after a failure, on purpose**
```fly
void main() {
    handle { openFile("") }      // a failure here is expected and dropped
    handle { openFile("/tmp") }  // runs whatever happened above
}
```

**Example 3: Direct fail in handle — jumps immediately**
```fly
void main() {
    handle {
        if someCondition {
            fail 500    // jumps directly to safe block
        }
        neverReached()  // skipped when fail fires above
    }
    if error { /* the failure (code 500) was recorded */ }
}
```

**Example 4: Re-raise to caller**
```fly
void inner() {
    fail 503
}

void outer() {
    handle {
        inner()
    }
    if error {
        fail error    // outer's caller sees the same failure: 503
    }
}
```

**Example 5: Codes in an enum**
```fly
public enum NetError {
    REFUSED = 1,
    TIMED_OUT = 2
}

void connect(const string host) {
    fail NetError.REFUSED, "cannot reach {host}"
}

void main() {
    handle {
        connect("db")
    }
    if error.code == NetError.REFUSED {
        // retry elsewhere
    }
}
```

#### 9.7.7 The Main Function and Exit Codes

`main()` has its own error. When a failure nobody handled is still there at
its end, the program reports it and exits with its code; `0` means a clean
exit. See [Section 5.5](#5-5-the-main-function) for the full behaviour table.

**A failing program never exits with `0`** (from 0.20.0, fly-lang/fly#447). On
Linux and macOS the system keeps the low 8 bits of an exit code, so a failure
whose code has them at zero (`fail 256`, `fail 512`) would read as a success to
a shell or a CI job: it exits with `1`. The report still prints the real code
(`error 256: broken`). Windows keeps the whole code. The same holds for a suite
`case` that runs in a process of its own (`expect fail 256`).

After the error is printed, each failure attached to it is printed after it
(`  also: error 43: free`, with its own trace: a destructor that failed while the
error was in flight, [§6.6](#class-heap-allocated-released-with-delete)); then
the end-of-`main` report lists the objects the program never deleted
([§6.6](#objects-never-deleted-the-report-at-the-end-of-main)). A destructor that
fails in that release sets the exit code when `main` ended cleanly, and is
reported as attached when it failed.

#### 9.7.8 Key Differences from try-catch

| Feature | Fly `fail`/`handle` | Traditional `try`/`catch` |
|---|---|---|
| Signal error | `fail` | `throw` |
| Intercept | `handle { }` | `try { } catch { }` |
| Payload | a code (an integer or an enum constant) and a message; the trace comes by itself | typed exception object |
| Stack unwinding | **No** — each frame returns normally (locals freed), one after the other | **Yes** — stack frames are unwound by the runtime |
| Callee fail bypasses rest of caller? | **Yes** (since 0.15.1) | **Yes** |
| Error propagation | automatic through the hidden pointer parameter, until a `handle` | automatic until caught |
| Overhead | one load + branch after each call; ordinary returns on failure | zero-cost on success; unwinder on failure |

---

### 9.8 Testing Constructs

Fly has built-in testing support based on three constructs: inline `test` blocks, `suite` declarations, and `case` labels. These are compiled **only when the compiler runs in test mode** (the `--test` driver flag, also implied by `--suite`, which additionally builds and runs the suite). Outside test mode, `test` blocks are stripped during semantic analysis and have no effect on the produced binary. See the **Testing** guide for the full runner, `--suite=Name`/`--test=Method` filters, and assertion reference.

#### 9.8.1 Inline `test` Block

A `test { … }` block embeds test-only code inside ordinary functions. The body is parsed normally but is included in code generation only under `--test`.

**Syntax:**
```
TestStmt ::= 'test' Block
```

```fly
void compute() {
    int result = doWork()

    test {
        // Only runs when compiled with --test
        assert.assertEqI(result, 42, 1)
    }
}
```

A `test` block is code of the function that holds it: it uses what that
function can use (the private members of its class, the private functions of
its file, its namespace) and nothing more. The freedom of a suite
([9.8.2](#9-8-2-suite-declaration)) does not extend to it.

#### 9.8.2 `suite` Declaration

A `suite` is a declaration that groups related tests. It is declared like a class (same modifiers and member syntax) but uses the `suite` keyword and has **no constructors**.

**Syntax:**
```
Suite ::= [ Modifiers ] 'suite' Identifier '{' SuiteMember* '}'
```

```fly
public suite MathTests {

    void additionsTest() {
        case "adds positives": {
            assert.assertEqI(add(2, 3), 5, 1)
        }
        case "adds negatives": {
            assert.assertEqI(add(-2, -3), -5, 2)
        }
    }
}
```

A method whose name ends in `Test` is a test method and runs automatically;
`setup()` and `teardown()` run once before and after them; any other method is a
helper. See the [Testing](@/docs/Fly-Testing.md) guide.

**A suite is not subject to visibility** (from 0.16.0). A suite exists to use
the code that ships, the parts that code hides included, so inside a `suite`
declaration no visibility check applies: a `private` or `protected` member of
a class, a `private` function or type of another file, and a function or type
without a modifier of another namespace are all usable. What a suite reaches
is still what its file names: the namespace it declares, if any, and the
namespaces it imports. See [11.1](#11-1-visibility-modifiers).

#### 9.8.3 `case` Label (inside a suite method)

Inside a suite test-method body, a standalone `case "label": …` statement names an individual test scenario. Consecutive `case` statements in the same block each describe a labelled scenario. (The same `case` keyword is also used inside `switch` statements — see [§9.4](#9-4-switch-statements).)

**Syntax:**
```
SuiteCase ::= 'case' StringLiteral ':' Statement [ Expect ]
Expect    ::= 'expect' ( 'fail' IntegerLiteral [ ',' StringLiteral ] | 'crash' )
```

An `Expect` says that the case must end the process it runs in
(fly-lang/fly#309): `expect fail <code>` with that exit code (a run-time error,
an out-of-memory stop, or a failure that leaves the case), optionally with a
fragment its stderr must contain; `expect crash` with a crash. Such a case runs
in a process of its own. `expect` must start on the line where the case's
statement ends, the code is a number from 1 up, and `expect crash` takes no
message; anything else after `expect` is a compile error. `expect` is not a
keyword: anywhere else it is an ordinary name. The
[Testing](@/docs/Fly-Testing.md) guide describes how such a case runs and is
reported.

> The standard library, the runtime, the compiler and the tools are tested this way: every `*Suite.fly` under `std/test`, `compiler/test` and `tools/*/test` is a `suite` run by `fly --suite` in the bootstrap's test stages.

---

## 10. Namespaces and Imports

### 10.1 Namespace Declaration

Namespaces organize code and prevent name conflicts.

**Syntax:**
```
Namespace ::= 'namespace' Identifier ( '.' Identifier )*
```

**Examples:**
```fly
// Single namespace
namespace mylib

// Nested namespace (dotted notation)
namespace my.library

namespace company.project.module
```

**Rules:**
- A namespace declaration must appear before any imports or top-level declarations
- Only one namespace declaration per file
- If no namespace is declared, the file is in the **default namespace**. The files without a `namespace` are one namespace like any other, under the same rules (from 0.16.0): they are found under the source directories and read together, what one declares is visible in the others without an `import`, a function or a type may be defined once among them, and a `private` one belongs to its file. The default namespace has no name, so no `import` reaches it and nothing in it can be written with a prefix: give a file a `namespace` when another namespace must use what it declares. A program whose `main.fly` has no namespace is built with every other file without one under its source directories, its suites included (outside test mode a suite is compiled but never run); the project's `Manifest.fly` is not one of them. Several one-file programs without a namespace in one source directory are several `main` in one namespace, an error: give each its own directory (or project), or a `namespace`. In the compiled program the symbols of such a file carry the file's base name. Up to 0.15.x (the v0.15.2 seed included) each file without a namespace was a namespace of its own: only the entry file was read, nothing it declared was visible from another file, and two such files compiled together (a library, a run of every suite) could declare the same class, function or enum, sharing their symbols: an object could be initialized or released as the other file's class.
- **A namespace is one scope spread over files.** The files that declare the same `namespace` see each other's classes, functions and enums without an `import`, by their bare names (`Counter`, `twice(3)`), or fully qualified (`probe.samens.twice(3)`). The compiler reads those files from the project's sources (the current directory or each `--src-dir`) because the namespace is the file's own, as it reads the files of an imported namespace. An explicit `import` of a symbol of the same namespace stays legal. A short prefix of the file's own namespace (`samens.twice(…)` inside `namespace probe.samens`) is not: a prefix comes from an import of another namespace. Up to 0.15.x (the v0.15.2 seed included) the other files of the namespace were read only when something imported it, so a file used a sibling's class only after `import probe.samens.Counter`.
- **A namespace is the list of its segments.** `a.b_c` and `a_b.c` are two namespaces, and so are `x.z` and `y.z`: each may declare a function `f()` or a class `P`, and every caller reaches its own. In the compiled program a symbol carries the namespace as it is written, with its dots, and the file of a `private` declaration after them, so no two namespaces spell one symbol (from 0.16.0). Up to 0.15.x (the v0.15.2 seed included) the segments were joined with `_`, a character a segment may contain, and the symbols of a class carried the last segment only: the second `f` was reported as already defined, a namespace could spell the symbols another one kept private (`app._f_p` and the `private` names of `p.fly` in `namespace app`), and two libraries with a class `P` in `x.z` and in `y.z` did not link together (`duplicate symbol: vtable.z.P`). A type named in a symbol (the type of a parameter, the argument of a generic specialization) is spelled the same way, with its namespace, and a specialization as it is written (`Box<int>`): two overloads that differ by which `P` they take are two symbols, in a library too. A library built by 0.15.x does not link into a 0.16.0 program.
- **A source file is UTF-8, with or without a byte order mark** (from 0.16.0: up to 0.15.x a file that opened with one did not compile). An empty file is a module without declarations, like a file of blank lines (up to 0.15.x: `cannot read input file`). Only declarations live at the top level: a variable there (`int calls = 0`) is an error that says so — declare it inside a function, or as a static field of a class (fly-lang/fly#343).
- **A source file is identified by its path.** Two files with the same base name in different directories (`a/p.fly` in `namespace a`, `b/p.fly` in `namespace b`) are two files and both are read; a file in a subdirectory may be named like the entry file too. Up to 0.15.x (the v0.15.2 seed included) the compiler listed the files it had read by base name and skipped the second one: what it declared was missing (`unknown type 'P'`, `cannot find 'b' in this scope`), with no message about the file.
- **A source file is named after what it holds** (from 0.19.0, fly-lang/fly#210): the last segment of its namespace, or a class, struct, interface, enum or suite it declares, or a function it declares, compared exactly. `json/parser.fly` in `namespace json.parser`, `Map.fly` declaring `class Map` and `parse.fly` declaring `parse()` are named after what they hold; `helpers.fly` in `namespace json` that declares `parse()` is not, and compiles with a warning ([CLI: Warnings](@/docs/Fly-CLI.md#warnings)):

  ```text
  helpers.fly:1:1: warning: file name 'helpers' is not the namespace, a type or a function of this file [module-name]
  ```

  A name is never an error. A header and a file with no namespace and no declaration are not checked.

```fly
// parts.fly
namespace probe.samens

public int twice(const int n) {
    return n * 2
}
```

```fly
// main.fly
namespace probe.samens

void main() {
    int t = twice(3)        // no import: same namespace
}
```

- **One definition per name in a namespace.** Two functions of one namespace with the same name and the same parameter types are an error from 0.16.0, whether they are in one file or in two: the error is on the second, with a note at the first. Two types of the same name (class, struct, interface or enum, in any mix) in one namespace are an error in the same way. The files without a `namespace` are one namespace too, the default one, and checked together: the error then says `in the default namespace`. Overloads stay legal: they differ in their parameter types. Two classes or enums with the same short name in two namespaces (`probe.left.P`, `probe.right.P`) are two types, so `h(probe.left.P)` and `h(probe.right.P)` are two overloads, as are `k(Box<probe.left.P>)` and `k(Box<probe.right.P>)`, and each call picks its own; up to 0.15.x types were compared by their short name and the second `h` was reported as already defined. Up to 0.15.x (the v0.15.2 seed included) only two functions in one file were reported; across files the program compiled and which body ran depended on the link order, and a type declared twice was taken without a word.
- **A `private` function or type stays in its file.** A top-level `private` function, class, struct, interface or enum is not part of what the namespace shares: the other files of the namespace do not see it, and neither does a file that imports the namespace (see [11.1](#11-1-visibility-modifiers)). Two files of one namespace may each declare a `private` function or type of the same name, each using its own; a `private` one and one of the same name that the whole namespace sees are still two definitions of a name, and an error. Up to 0.15.x (the v0.15.2 seed included) `private` at the top level was not checked.

### 10.2 Import Declaration

Imports make symbols from other namespaces available. Fly supports four import forms, all modelled on Java-style imports.

**Syntax:**
```
Import ::= 'import' Name ( '.' Name )*                           // namespace import
         | 'import' Name ( '.' Name )* '.' '*'                   // wildcard import
         | 'import' Name ( '.' Name )* 'as' Name ( '.' Name )*  // alias import
```

#### 10.2.1 Namespace import

Brings the last namespace segment into scope. Access symbols with the segment prefix.

```fly
import fly.str          // 'str' is in scope
import fly.os.time      // 'time' is in scope

void main() {
    int n   = str.len("hello")    // qualified access
    Time t  = time.now()
}
```

The prefix names the namespace's types as well as its functions, in every type position: a declaration, a parameter, a return type, a field, a type argument, an array (`left.P[] ps` as a parameter, `left.P[2] all` or `probe.left.P[] some = {}` as a local) and a `new` (`left.P p = new left.P()` after `import probe.left`). `new` also takes the full path (`new probe.left.P()`). A dotted type name must start with a namespace, in full or as the prefix of an import: `zzz.P`, where `zzz` is neither, is an unknown type. Up to 0.15.x (the v0.15.2 seed included) the prefix of a namespace with more than one segment named only functions, `new` took no dotted name, and an unknown prefix fell back to the bare name (`zzz.P` was any `P` in scope); a local array with a dotted element type was not read as a declaration (`probe.left.P[2] all` was taken for an index into a member, `left.P[] some = {}` did not parse).

The prefix also reaches what a type holds. An enum value takes it wherever a value is written — an initializer, an assignment, a comparison, a `case` label, an argument, a `return` — by the full path (`probe.left.Mode.ON`) or through the import (`left.Mode.ON`), and so does a static member of a class (`left.P.count`, `left.P.twice(2)`). A local variable named like the prefix shadows it, as for a call. Up to 0.15.x (the v0.15.2 seed included) the type itself had to be in scope (`import probe.left.Mode`, then `Mode.ON`): with a prefix the value was an error (`'probe' is a namespace, not a value`, `cannot find 'left' in this scope`).

A namespace import binds **only the prefix** — it does not bring the namespace's
members into scope, so bare calls are an error:

```fly
import fly.str

void main() {
    int n = len("hello")    // → compile error: no function 'len' in scope
                            //   (use str.len(...), or import fly.str.*)
}
```

A prefix that names a namespace of the program in full and, through an import, another
namespace is **ambiguous**, and an error wherever it is written (a call, a type, a `new`, an enum
value): the full name says which one is meant. The other namespace counts when the program has it,
as the root of a longer one too (from 0.16.0):

```fly
namespace app

import probe.util       // binds the prefix `util`
import util.extra       // the program also has the namespace `util`

void main() {
    int a = util.twice(2)        // → compile error: 'util' is a namespace and also the
                                 //   import of 'probe.util': write the full name
    int b = probe.util.twice(2)  // OK: the full name
    int c = util.extra.one()     // OK: `util.extra` names a namespace in full
}
```

Up to 0.15.x (the v0.15.2 seed included) the namespace written in full won and the import was
not tried: `util.twice(2)` was `no function or method named 'twice'`, and the same shadowing
hit a library whose code used the short prefix when the program had a namespace of that name.

#### 10.2.2 Class import (Java style)

When the last component of the path names a **class** (or enum/struct), that type is placed directly in the current scope — no prefix needed. This is the Fly equivalent of Java's `import java.util.List`.

```fly
import fly.data.List    // 'List' class is in scope
import fly.data.Stack   // 'Stack' class is in scope

void main() {
    List<int>  l = new List<int>()    // no 'data.' prefix needed
    Stack<int> s = new Stack<int>()
}
```

There is no coupling between the filename and the class name. The import path navigates the **namespace hierarchy**; the filename is irrelevant. By convention, stdlib files use the capitalized class name (`list.fly` → `List`), but this is optional for user code.

#### 10.2.3 Wildcard import

`.*` brings **all public symbols** (classes, enums, structs, functions) declared directly in the target namespace into the current scope. The target must be a namespace — using `.*` on a class or function is a compile-time error.

```fly
import fly.data.*       // List, Stack, Queue, Deque, Map, Set, Tree all in scope

void main() {
    List<int>        l = new List<int>()
    Map<string, int> m = new Map<string, int>()
}
```

```fly
// Error: fly.data.List is a class, not a namespace
import fly.data.List.*  // → compile error: wildcard requires a namespace target
```

A wildcard import brings in the **symbols**, never the namespace prefix — the
two forms are complementary, not overlapping:

```fly
import fly.str.*

void main() {
    int n = len("hello")        // OK: bare call, 'len' is in scope
    int m = str.len("hello")    // → compile error: 'str' is not defined in this
                                //   scope (a wildcard does not bind the prefix;
                                //   add `import fly.str` for prefixed calls)
}
```

#### 10.2.4 Alias import

Binds the imported namespace or symbol under a different local name. Cannot be combined with wildcard (`.*`). An aliased class or function is in scope under the alias only (`import geom.Circle as C` … `C c = new C()`); up to 0.15 the alias of a class or function import was ignored.

```fly
import fly.str as s     // 's' is in scope
import fly.data.List as L

void main() {
    int n = s.len("hello")
    L<int> myList = new L<int>()
}
```

### 10.3 Using Imported Symbols

**Full example:**
```fly
// File: shapes.fly
namespace geom

public class Circle {
    public int radius
}

public int area(const int r) {
    return r * r
}
```

```fly
// File: main.fly — class import (Java style)
import geom.Circle

void main() {
    Circle c = new Circle()
    c.radius = 5
}
```

```fly
// File: main.fly — namespace import
import geom
import geom.Circle

void main() {
    int a = geom.area(5)    // functions: through the prefix
    Circle c = new Circle() // types: through a class import
}
```

From 0.16.0 the prefix names the type too (`geom.Circle c = new geom.Circle()`,
see above); up to 0.15.x it was for calls only. A type comes into scope under
its bare name through a class import, a wildcard import or an alias import.

```fly
// File: main.fly — wildcard import
import geom.*

void main() {
    Circle c = new Circle()
    int a = area(5)      // function in scope too
}
```

---

### 10.4 Reserved namespaces

From 0.15.0, two namespaces of the standard library are **reserved to the standard
library and the toolchain** — that is, to modules whose namespace is `fly` or starts
with `fly.`:

- `fly.llvm.*` — compiler intrinsics (raw string and pointer access, atomics, …);
- `fly.runtime.*` — the operating-system primitives under the std.

A call to either from any other module is an error:

```text
main.fly:2:17: error: 'fly.runtime.proc_exit' can only be called from the standard library
(namespace fly.*): use fly.mem or a std function
```

User code reaches raw memory through **`fly.mem`**, and everything else through a std
function that wraps the primitive; what is missing is added to the std as a wrapper.
The unsafe code of a program is therefore found by searching for its calls to
`fly.mem`. Generic templates of the std (`List<T>`, …) keep using `fly.llvm`
internally: their bodies are std code wherever they are instantiated.

Inside the standard library these calls follow the usual import style: the module imports
the namespace and writes the short prefix (fly-lang/fly#355).

```fly
namespace fly.os.env

import fly.runtime

public void exit(const int code) {
    runtime.proc_exit(code)
}
```

The full name stays where the prefix could be ambiguous ([Section 10.2.1](#10-2-1-namespace-import)):
in the generic templates, which are compiled inside the user's program, where a namespace `llvm`
or `runtime` may exist; in the toolchain itself, which has a namespace `llvm.api`; and in
`fly.runtime`, which never prefixes its own namespace. The long form needs no import.

---

## 11. Modifiers

### 11.1 Visibility Modifiers

Control the accessibility of declarations.

| Modifier    | Scope                                          | Applies To                    |
|-------------|------------------------------------------------|-------------------------------|
| `private`   | The file (a function, a type); the class (a member) | Functions, classes, members   |
| `protected` | Within the class and every class derived from it | Methods and attributes of a class |
| `public`    | Accessible from anywhere                       | Functions, classes, members   |
| (none)      | The namespace (a function, a type)             | Functions, classes            |

For a function or a type declared outside a class the three levels nest:
`private` is the file, no modifier is the namespace, `public` is every
namespace.

**Examples:**
```fly
// Private function: this file only
private void internalHelper() {}

// Protected member
class Base {
    protected int value
}

// Public class
public class PublicAPI {
    public void exportedMethod() {}
}

// No modifier: this namespace only
void packageFunction() {}
class DefaultClass {}
```

**A top-level `private`, checked by the compiler.** A `private` function or
type (class, struct, interface, enum) declared outside a class is private to
its **file**: only the code of that file can call the function or name the
type. Another file gets an error that names the file, whether it belongs to the
same namespace or imports it, and however it writes the name (`helper()`,
`app.helper()`, `util.helper()` through an import, `new P()`, `P.count()`,
`E.A`).

```fly
// parts.fly
namespace app

private int helper() {
    return 5
}

int open() {
    return helper()         // ok: same file
}
```

```fly
// main.fly
namespace app

void main() {
    int a = open()          // ok: open is visible to the whole namespace
    int b = helper()        // error: 'helper' is private to 'parts.fly'
}
```

Because a `private` name never leaves its file, two files of one namespace may
each declare a `private` function or type of the same name: each file uses its
own, and the compiled program keeps them apart: their symbols carry the file,
by its base name or, when two files of the namespace share a base name in
different directories (`a/p.fly`, `b/p.fly`), by the path that tells them
apart. A `private` name and a name the whole namespace sees are still one
name defined twice, and an error ([10.1](#10-1-namespace-declaration)).

A library's header (`.fly.h`) declares the functions and types that are
`public`. Two exceptions. A type that is not `public` and that a declaration
of the header names — in a field, a signature, a base — is declared too, with
its own modifier, and stays as closed to the program as it is from source
(from 0.16.0, see [11.1](#11-1-access-modifiers)). And a
`private` function that a public generic function or class uses is shipped in
the header as source, with the `header-private` warning, because the code that
instantiates the generic must be able to call it. Its symbol carries the file
name from 0.16.0, so a library with such a function and the programs that use
it must be compiled by the same release line.

Up to 0.15.x (the v0.15.2 seed included) `private` at the top level was
accepted and not checked: every file that could see the namespace could use the
name, and two `private` functions of the same name in two files of a namespace
were one symbol defined twice.

**No modifier, checked by the compiler.** A function or a type (class, struct,
interface, enum) declared outside a class without a modifier is visible in its
**namespace**: every file of that namespace can use it, with no import
([10.1](#10-1-namespace-declaration)), and no file of another namespace can.
Only `public` opens a declaration to the other namespaces. The error names the
namespace, and it does not depend on how the name is written: through an import
prefix (`util.inner()`), by the full path (`lib.util.inner()`), or bare after
`import lib.util.inner` or `import lib.util.*`. An import brings a name in
scope; it does not make it public.

```fly
// lib/util.fly
namespace lib.util

int inner() {               // no modifier: lib.util only
    return 5
}

class Plain {               // no modifier: lib.util only
    public int v
}

public int open() {
    return inner()          // ok: same namespace
}
```

```fly
// main.fly
namespace app

import lib.util

void main() {
    int a = util.open()                 // ok: open is public
    int b = util.inner()                // error: 'inner' is not public in namespace 'lib.util'
    util.Plain p = new util.Plain()     // error: 'Plain' is not public in namespace 'lib.util'
}
```

A namespace is its full name: `lib` and `lib.util` are two namespaces, and
neither sees what the other declares without a modifier. The files with no
`namespace` are one namespace, the default one, under the same rule: they see
each other's declarations, and need `public` on what they use from a named
namespace.

The rule looks at where a **name** is written: a call of the function; the
type of a variable, a parameter, a field or a return value; `new`; a cast; a
base class; a type argument (`List<util.Plain>`); the receiver of a static
member or of an enum entry (`util.Plain.count()`, `util.Mode.ON`). A value
whose type has no modifier can still travel: when a `public` function of
`lib.util` returns a `Plain`, another namespace may use that value and its
`public` members without ever writing `Plain`. The members of a class follow
their own rule, below. Code that a generic function or class of `lib.util`
contains is code of `lib.util`, whichever namespace instantiates it.

Up to 0.15.x (the v0.15.2 seed included) a declaration without a modifier
could be used from every namespace of the same build. Across packages the rule
already held, because a library's header declared only what is `public`; from
0.16.0 a header may declare a type without a modifier that it has to name, and
the rule is applied to it as it is to source.

**Member access, checked by the compiler.** A `private` member (field, method,
constructor, static or not) is reachable only from the methods of the class that
declares it. A `protected` member is reachable from the methods of that class and
of every class derived from it, directly or not. The rule looks only at *where*
the code is, never at the receiver: inside a subclass, `this.v`, `super.v`, `o.v`
on another instance of the subclass and `b.v` on a plain `Base` are all allowed.
A `protected` constructor can be called with `super(...)` and with `new` from a
subclass only.

```fly
class Base {
    protected int v
    protected Base(const int v) {
        this.v = v
    }
}

class Derived : Base {
    public Derived() {
        super(1)
    }
    public int twice(const Base other) {
        return this.v + other.v     // ok: Derived derives from Base
    }
}

void main() {
    Derived d = new Derived()
    int x = d.v                     // error: 'v' is protected in 'Base'
}
```

`protected` is written only on the methods and attributes of a class. On a
function, a parameter or local variable, a type, or a member of an interface,
struct or suite it is an error: none of them has subclasses to open a member to.

**A `private` method is never overridden** (from 0.16.0). It belongs to its
class alone: a call of it always runs that class's method, whatever the object
is. A subclass may declare a method with the same name and parameters, and the
two are separate methods, each class calling its own. What a `private` method
cannot do is take the place of a method its class inherits — from a base class
or from an interface — because a call through the base would run one method
and a call through the class the other:

```fly
class Base {
    public Base() {
    }
    private int secret() {
        return 1
    }
    public int run() {
        return this.secret()        // always Base's secret()
    }
}

class Derived : Base {
    public Derived() {
    }
    private int secret() {          // ok: a method of Derived, not an override
        return 2
    }
    private int run() {             // error: private method 'run' cannot
        return 3                    //        override 'run' of 'Base'
    }
}
```

Up to 0.15.x (the v0.15.2 seed included) a `private` method was overridden
like any other: in the example `run()` on a `Derived` returned 2, and a
`private run()` replaced the inherited one.

**An override declares `const` as the method it overrides** (from 0.16.0).
`const` on a parameter decides how the argument travels: a `const` one by
value, a non-`const` one by reference, since the callee may write it back into
the caller's variable (§5.2). A call through a base class or an interface is
built from the method it names, so each parameter of an override, or of a
method implementing an interface method, must be `const` exactly when the
overridden one is:

```fly
interface Sink {
    void put(Box b)
}

class Log : Sink {
    public void put(const Box b) {  // error: parameter 'b' differs in 'const' from
    }                               //        the method it overrides of 'Sink'
}
```

Up to 0.15.x (the v0.15.2 seed included) the difference was not checked: the
override read its arguments one indirection off, a write through them was lost
and the program could end with `invalid memory access`.

**The same through a library** (from 0.16.0). A program that takes a library
from a `-L` directory reads its header instead of its source, and gets the
same answers. The header of a `public` class lists every field, because the
layout of an object needs them all, and every method and constructor that is
not `private`, each with the modifiers it was declared with: `protected`,
`static`, `const`, `final`, `abstract` (and `abstract` or `final` on the
class). So a `private` field of a library class is refused with the message
above, a `protected` member is open to a class the program derives from it, a
static member is reached through the class, a `const` field cannot be
assigned, a `final` method cannot be overridden, and a method or constructor
without a modifier is called as it is from source. A `private` method or
constructor is not in the header at all: calling it is `no function or method
named … matches this call`. A class whose constructors are all `private` says
so in its header, and `new` on it is refused as it is from source.

The methods a header lists are the ones a subclass can override, in the order
the class declares them. A program may therefore derive a class from a library
class and override its methods, wherever the library class declares its
`private` ones.

**A type that is not `public`, through a library** (from 0.16.0). A `public`
class may have a field whose type is a class, a struct or an enum of the
library that is not `public`; a `public` function or a listed method may take
or return one; a `public` class may derive from one. All of this is accepted
from source, and it is through `-L`: the header declares every such type, with
the modifier it has — none, or `private` — and with its members as it declares
those of a `public` class, and then the types that one names in turn. Types
that nothing in a header names are not declared.

```fly
// lib/shapes.fly
namespace lib.shapes

class Helper {              // no modifier: its namespace
    public int k
    public Helper() {
        this.k = 5
    }
}

private struct Size {       // private: its file
    int w
    int h
}

public class Shape {
    Helper helper
    Size size
    public Shape() {
        this.helper = new Helper()
    }
    public Helper help() {
        return this.helper
    }
    delete() {
        delete this.helper
    }
}
```

A program of another namespace uses a `Shape` through `-L` as it does from
source. It may use the value `s.help()` hands out, and its `public` members
(`s.help().k`); it may not write the type's name: `shapes.Helper` is `'Helper'
is not public in namespace 'lib.shapes'`, and `shapes.Size` is `'Size' is
private to 'shapes.fly'`, the two messages of the source. A struct field lies
inside the object, so the program needs the struct's own fields to place the
ones that follow it; that is why the declaration is complete.

Up to 0.15.x (the v0.15.2 seed included) the header named such a type without
declaring it, and no program could read it (`unknown type 'Helper'`).

Up to 0.15.x (the v0.15.2 seed included) a header wrote a field without any
modifier, a method without `static` or `final`, a class without `abstract` or
`final`, and only the `public` methods: through `-L` a program read and wrote
the `private` fields of a library class, could not call a `protected` method
from a subclass nor reach a static field, and was allowed what `const`,
`final` and `abstract` forbid. A library class that declared a method or a
constructor that was not `public` before a `public` method was unusable
through its header: the call ran another method, with no diagnostic, and a
class with only `private` constructors could be created with `new`.

**Inside a suite, no visibility applies** (from 0.16.0). The code of a `suite`
declaration ([9.8.2](#9-8-2-suite-declaration)) may use every declaration of
its own namespace and of the namespaces its file imports, whatever the
modifier: a `private` or `protected` member (field, method, constructor,
static or not), a `private` function or type of another file, a function or
type without a modifier of another namespace. The names are written as they
would be if they were public: bare, through the import prefix, or by the full
path.

```fly
// lib/shapes.fly
namespace lib.shapes

private int hush() {            // this file only
    return 11
}

int inner() {                   // lib.shapes only
    return 5
}

public class Box {
    private int secret
    private Box(const int v) {
        this.secret = v
    }
    protected int half() {
        return this.secret / 2
    }
}
```

```fly
// test/ShapesSuite.fly
import lib.shapes

suite ShapesSuite {

    void boxTest() {
        case "what lib.shapes hides": {
            shapes.Box b = new shapes.Box(8)            // a private constructor
            int v = b.secret + b.half()                 // a private field, a protected method
            delete b
            int n = shapes.hush() + shapes.inner()      // private to its file; without a modifier
        }
    }
}
```

The freedom has three limits.

- It belongs to the **suite declaration**: a function declared beside the
  suite in the same file is ordinary code, under every rule above, and so is
  a `test` block ([9.8.1](#9-8-1-inline-test-block)), which is code of the
  function that holds it.
- A suite reaches **what it imports**. The default namespace has no name, so
  no `import` reaches it, and a suite that declares no namespace is not part
  of it: code that a suite must test declares a `namespace`.
- A name must still say **one thing**. When two files of a namespace each
  have a `private` function of the same name and parameter types, or a
  `private` type of the same name, a suite that writes that name gets an
  error naming both files (`'pick' is private to 'one.fly' and to 'two.fly':
  inside a suite the name does not say which file is meant`). Private
  overloads that differ in their parameters are told apart by the arguments.

The rule covers code compiled from source with the suite. A library taken from
a `-L` directory shows what its header declares, to a suite as to any program:
the fields of its `public` classes and their methods that are not `private`,
which a suite may use whatever their modifier, and nothing else.

Up to 0.15.x (the v0.15.2 seed included) most of these checks did not exist, so
a suite could reach what it wanted for that reason; as each check arrived in
0.16.0 it applied inside a suite as anywhere else.

### 11.2 Constant Modifier

The `const` modifier marks values as immutable.

> **Status:** an assignment to a `const` variable or parameter is rejected from v0.14.9 — see [Conformance](@/docs/Fly-Conformance.md). `const` protects the variable itself, not the fields of an object it refers to.

**Examples:**
```fly

// Constant function parameter — const is optional on parameters,
// and marks the parameter read-only inside the body
void process(const int size) {
    // size cannot be modified
}

// Constant local variable
void func() {
    const int limit = 50
    // limit = 100  // not allowed: limit is const
}

// A const cannot go to a parameter that is not const: the callee could write it
void bump(int x) {
    x = x + 1
}

void caller() {
    const int k = 3
    // bump(k)      // error: cannot assign to 'k': it is declared 'const'
    int c = k
    bump(c)          // a copy: k stays 3
}
```

### 11.3 Static Modifier

The `static` modifier creates class-level members.

**Examples:**
```fly
class Counter {
    static int totalCount = 0
    
    public static int getTotal() {
        return totalCount
    }
    
    public void increment() {
        totalCount++
    }
}

void main() {
    Counter c = new Counter()
    c.increment()
    int total = Counter.getTotal()   // total = 1
}
```

Inside its class a static field is named bare (`totalCount`) or through the class (`Counter.totalCount`); elsewhere through the class. Its initializer is the field's initial value when it is a constant, and runs before `main` otherwise (see Field initializers in [§6.4](#6-4-class-members)).

### 11.4 Combining Modifiers

Multiple modifiers can be combined. Each is written once, and a declaration has at most one of `public`, `private` and `protected`: from 0.16.0 `private private int x` (`modifier 'private' is written twice`) and `public private int x` are errors. Up to 0.15.x they were accepted, and the last visibility won.

**Examples:**
```fly
// In a class context
class Configuration {
    // Public constant (class-level)
    public const int BUFFER_SIZE = 1024
    
    // Private static field
    private static int instanceCounter = 0
    
    // Public static constant
    public static const string APP_NAME = "FlyApp"
}

// In a function
void process() {
    // Constant local variable
    const int maxRetries = 3
}
```

### 11.5 Abstract and Final Modifiers

Two further modifiers apply mainly to type and method declarations:

| Modifier   | Meaning                                                        |
|------------|---------------------------------------------------------------|
| `abstract` | The declaration is incomplete and must be implemented by a subtype (e.g. an abstract class or method). |
| `final`    | The declaration cannot be further extended or overridden.     |

**Examples:**
```fly
// Abstract class — cannot be instantiated directly
public abstract class Shape {
    public abstract int area()
}

// Final class — cannot be subclassed
public final class Vector2 {
    int x
    int y
}
```

From 0.16.0 the compiler holds them to that meaning: an `abstract` method has no body (`'area': an abstract method has no body`), a method without a body (abstract, with or without the word) is declared only in an abstract class or an interface, and a class is not both `final` and `abstract` (`'Shape': a class cannot be both 'final' and 'abstract'`). Up to 0.15.x these were accepted.

---

## 12. Comments

### 12.1 Line Comments

Line comments start with `//` and continue to the end of the line. A newline
always terminates a line comment: Fly has **no line-splicing**, so a backslash
at the end of the line is an ordinary comment character and does **not**
continue the comment onto the next line.

**Examples:**
```fly
// This is a line comment
int value = 42  // End-of-line comment

// Multiple line comments
// can be used for
// multi-line documentation

// A trailing backslash does not extend this comment \
int next = 1    // this line is code, not comment
```

### 12.2 Block Comments

Block comments are enclosed between `/*` and `*/`.

**Examples:**
```fly
/* This is a block comment */

/*
 * Multi-line block comment
 * for detailed documentation
 */

void calculate() {
    /* inline comment */ return
}
```

**Note:** Block comments can span multiple lines; they are never documentation ([12.4](#12-4-documentation-comments)). A block comment ends only at a literal `*/`: since Fly has no line-splicing, a backslash-newline between `*` and `/` does not terminate the comment. A block comment, a string, a character or a raw string literal that the end of the file leaves open is a compile-time error, reported where it starts (`unterminated comment: the closing '*/' is missing`); from 0.16.0 that holds after the last declaration too, where up to 0.15.x an open comment was accepted (fly-lang/fly#343).

### 12.3 No Line Splicing

Unlike C and C++, Fly performs **no line-splicing** anywhere: a backslash
followed by a newline is never a line continuation. Inside comments it is
ordinary comment text; outside comments and string literals a stray backslash
is a lexical error.

### 12.4 Documentation Comments

The `//` lines **directly above** a declaration are its documentation: above a
class, a struct, an interface, an enum, a field, a constant of an enum, a
constructor, a method or a function. The ones above `namespace` present the
module. From 0.24.0 [`fly doc`](@/docs/Fly-CLI.md#fly-doc) writes the documentation
of what is `public` as Markdown.

```fly
// A bank account.                         documentation of the class
public class Account {

    // The balance, in cents.              documentation of the field
    public long balance    // never below 0: a private note

    // TODO: a better name                 private: a blank line detaches it

    // Adds `cents` to the balance.        documentation of the method
    //
    // A negative amount fails with `BankError.NEGATIVE`.
    public void deposit(const long cents) {
        // inside a body: private
    }
}
```

- A blank line between the comment and the declaration detaches it: the comment is
  a note for who reads the source.
- A comment inside a body, one on the same line as a declaration, and a `/* */`
  block are never documentation.
- A comment belongs to one declaration, the first one below it.
- The text is **Markdown**. The `//` and one space after it are taken away, and the
  rest of the line stays: a line with `//` alone starts a new paragraph, lists and
  blocks of code keep their indentation.
- The members of a struct and of an interface are part of the documentation unless
  they are `private`; those of a class when they are `public`.

The compiler itself reads none of this: a comment changes nothing in a program.

---

## 13. Grammar Summary

### 13.1 Program Structure

```
Program         ::= [ Namespace ] Import* TopDecl*

Namespace       ::= 'namespace' Name ( '.' Name )*

Import          ::= 'import' Name ( '.' Name )*
                  | 'import' Name ( '.' Name )* '.' '*'
                  | 'import' Name ( '.' Name )* 'as' Name ( '.' Name )*

TopDecl         ::= Comment 
                  | ClassDecl 
                  | EnumDecl 
                  | FunctionDecl

Modifiers       ::= ( 'public' | 'private' | 'protected'
                    | 'const' | 'static' | 'abstract' | 'final' )*
```

### 13.2 Type System

```
Type            ::= BuiltinType 
                  | NamedType 
                  | ArrayType
                  | FunctionType

BuiltinType     ::= 'void' | 'bool' | 'byte' 
                  | 'short' | 'ushort' | 'int' | 'uint' 
                  | 'long' | 'ulong' | 'float' | 'double' 
                  | 'string' | 'error'

NamedType       ::= Name ( '.' Name )*

ArrayType       ::= Type '[' [ Expression ] ']'

FunctionType    ::= '(' Type ( ',' Type )* ')' '(' [ ParamType ( ',' ParamType )* ] ')' [ 'nofail' ]

ParamType       ::= [ 'const' ] Type
```

### 13.3 Declarations

```
ClassDecl       ::= Modifiers ( 'class' | 'struct' | 'interface' | 'suite' )
                    Identifier [ '<' TypeParam ( ',' TypeParam )* '>' ]
                    [ ':' BaseType ( ',' BaseType )* ] '{' ClassMember* '}'

BaseType        ::= NamedType

TypeParam       ::= Identifier [ ':' Type ]

GenericFunc     ::= Modifiers ReturnType Identifier
                    '<' TypeParam ( ',' TypeParam )* '>'
                    '(' [ ParamList ] ')' Block

InterfaceDecl   ::= Modifiers 'interface' 
                    Identifier [ ':' Identifier ( ',' Identifier )* ] '{' InterfaceMember* '}'

EnumDecl        ::= Modifiers 'enum' Identifier '{' EnumEntryList '}'

EnumEntryList   ::= EnumEntry ( ',' EnumEntry )*

EnumEntry       ::= [ Modifiers ] Identifier

FunctionDecl    ::= Modifiers ReturnType Identifier
                    [ '<' TypeParam ( ',' TypeParam )* '>' ]
                    '(' [ ParamList ] ')' { 'nofail' | 'wipe' } ( Block | ';' )

ReturnType      ::= Type ( ',' Type )*

ParamList       ::= Param ( ',' Param )*

Param           ::= [ Modifiers ] Type Identifier [ '=' Value ]
```

Notes:
- `ReturnType` is **mandatory** (use `void` for no value). Constructors — a
  method named like its class —, destructors (`delete()`, from 0.16.0) and
  interface methods are the only declarations that omit it.
- A class may list **one or more** base types after `:` (a base struct and/or
  interfaces). Structs extend only structs, interfaces extend only interfaces
  (one or more), and enums cannot extend anything.

### 13.4 Statements

```
Statement       ::= Block 
                  | IfStmt 
                  | SwitchStmt 
                  | WhileStmt 
                  | ForStmt
                  | ForInStmt
                  | ReturnStmt 
                  | BreakStmt 
                  | ContinueStmt 
                  | FailStmt 
                  | HandleStmt
                  | TestStmt
                  | ExprStmt 
                  | VarDeclStmt 
                  | AssignStmt
                  | MultiAssignStmt

Block           ::= '{' Statement* '}'

IfStmt          ::= 'if' Expr Statement
                    ( 'elsif' Expr Statement )*
                    [ 'else' Statement ]

SwitchStmt      ::= 'switch' Expr '{'
                    CaseClause* [ DefaultClause ] '}'

CaseClause      ::= 'case' Expr ( ',' Expr )* ':' Statement+

WhileStmt       ::= 'while' Expr Statement

ForStmt         ::= 'for' VarDecl ( ',' VarDecl )* ';' Expr ';'
                    Expr ( ',' Expr )* Statement

ForInStmt       ::= 'for' Identifier 'in' Expr Statement

ReturnStmt      ::= 'return' [ Expr { ',' Expr } ]   (* one value per declared
                       return type; the first must start on the keyword's line *)

BreakStmt       ::= 'break'

ContinueStmt    ::= 'continue'

FailStmt        ::= 'fail' [ Expr [ ',' Expr [ ',' Expr ] ] ]

HandleStmt      ::= 'handle' Block          (* implicit `error` var after the block; the
                                               named `error Ident handle` form is legacy *)

TestStmt        ::= 'test' Block

VarDeclStmt     ::= Modifiers Type Identifier [ '=' Expr ]

AssignStmt      ::= Identifier AssignOp Expr

MultiAssignStmt ::= Receiver ( ',' Receiver )+ '=' CallExpr
                    (* every receiver is an ALREADY-DECLARED variable, or
                       '_', which discards the value (from 0.18.0); the
                       call's return slots bind in order — see §5.4 *)

Receiver        ::= Identifier | '_'
```

### 13.5 Expressions

The grammar below reflects the compiler's **flat** precedence (six binary
levels). See [Appendix B](#appendix-b-operator-precedence) for the ordering and
the important note that bitwise/shift bind *looser* than comparisons.

```
Expression      ::= AssignExpr

AssignExpr      ::= TernaryExpr ( AssignOp AssignExpr )?

TernaryExpr     ::= LogicalExpr [ '?' Expr ':' Expr ]

// One level: logical, bitwise and shift operators together
LogicalExpr     ::= RelationalExpr
                    ( ( '||' | '&&' | '|' | '&' | '^' | '<<' | '>>' ) RelationalExpr )*

// One level: equality and relational operators together
RelationalExpr  ::= AddExpr
                    ( ( '==' | '!=' | '<' | '>' | '<=' | '>=' ) AddExpr )*

AddExpr         ::= MultExpr ( ( '+' | '-' ) MultExpr )*

MultExpr        ::= UnaryExpr ( ( '*' | '/' | '%' ) UnaryExpr )*

UnaryExpr       ::= ( '++' | '--' | '!' | '-' | '+' ) UnaryExpr 
                  | PostfixExpr

PostfixExpr     ::= PrimaryExpr ( '++' | '--' | '(' ArgList ')' 
                  | '[' Expr ']' | '.' Identifier )*

PrimaryExpr     ::= Literal 
                  | Identifier 
                  | '(' Expr ')' 
                  | Lambda
                  | 'new' NamedType [ '<' TypeArg ( ',' TypeArg )* '>' ] '(' ArgList ')'
                  | ArrayValue
                  | StructValue

Lambda          ::= '(' [ Param ( ',' Param )* ] ')' Block

ArrayValue      ::= '{' [ Expr ( ',' Expr )* ] '}'

StructValue     ::= '{' [ Identifier '=' Value ( ',' Identifier '=' Value )* ] '}'

Literal         ::= NumericLiteral | StringLiteral
                  | 'true' | 'false' | 'null'

AssignOp        ::= '=' | '+=' | '-=' | '*=' | '/=' | '%=' 
                  | '&=' | '|=' | '^=' | '<<=' | '>>='
```

---

## 14. Complete Example

Here's a comprehensive example demonstrating various Fly language features:

```fly
namespace myapp

import utils
import data.models as models


// Enum declaration (enums cannot extend anything)
public enum Status {
    IDLE, RUNNING, PAUSED, STOPPED
}

// Class declaration
public class Application {
    // Private fields
    private string name
    private int value
    private Status currentStatus
    
    // Static field
    static int instanceCount = 0
    
    // Constructor — same name as the class, no return type
    public Application(const string appName) {
        this.name = appName
        this.value = 0
        this.currentStatus = Status.IDLE
        instanceCount++
    }
    
    // Method with return type — `return` carries the result
    public int getValue() {
        return this.value
    }
    
    // Public void method with error handling
    public void process() {
        handle {
            this.calculateResult()
        }
        
        if error {
            // Error occurred
            this.currentStatus = Status.STOPPED
        }
    }
    
    // Private helper method that may fail
    private void calculateResult() {
        if this.value < 0 {
            fail "Invalid value"     // Fail with string message
        }
        if this.value > 1000 {
            fail 999                 // Fail with error code
        }
    }
    
    // Method demonstrating void error handling
    public void validate() {
        error validationErr handle {
            if this.name == "" {
                fail "Name cannot be empty"
            }
        }
        
        if validationErr {
            this.currentStatus = Status.STOPPED
        }
    }
    
    // Setter method
    public void setValue(const int newValue) {
        this.value = newValue
    }
    
    // Static method
    public static void incrementCount() {
        instanceCount++
    }
}

// Structure declaration (struct can extend only struct)
public struct Point {
    int x
    int y
}

// Struct extending another struct
public struct Point3D : Point {
    int z
}

// Interface declaration (interface can extend only interface)
public interface Drawable {
    void draw()
}

// Class implementing an interface
public class Shape : Drawable {
    private int width
    private int height
    
    public void draw() {
        // drawing logic
    }
}

// Main entry point
// Note: main() automatically returns 0 if all errors are handled,
// or returns 1 if an unhandled error occurs
void main() {
    // Create application instance (constructor invoked by new)
    Application app = new Application("MyApp")
    
    // Error handling example: validate the application
    handle app.validate()
    
    // Set status
    Status status = Status.RUNNING
    
    // Control flow with error handling
    if status == Status.RUNNING {
        error processErr handle {
            app.process()
        }
        
        if processErr {
            // Handle error gracefully
            status = Status.STOPPED
        } else {
            handleResult()
        }
    } elsif status == Status.PAUSED {
        // Handle paused state
    } else {
        // Handle other states
    }
    
    // Loop through array
    int[] numbers = {1, 2, 3, 4, 5}
    for int i = 0; i < 5; i++ {
        processNumber(numbers[i])
    }
    
    // While loop
    int count = 0
    while count < 10 {
        count++
    }
    
    // Switch statement
    switch count {
        case 10:
            // count is 10
            break
        default:
            // other value
    }
    
    // Create structure (stack-allocated)
    Point p = new Point()
    p.x = 10
    p.y = 20
    
    // Error handling with structure
    error distErr handle {
        int dist = p.x * p.x + p.y * p.y
        if dist > 1000 {
            fail "Distance too large"
        }
    }
}

// Private void helper function
private void handleResult() {
    // handle result logic
}

// Function with const parameter
private void processNumber(const int num) {
    if num % 2 == 0 {
        // even number
    } else {
        // odd number
    }
}
```

---

## 15. Best Practices

### 15.1 Naming Conventions

- **Classes, Structs, Enums**: Use PascalCase (e.g., `MyClass`, `StatusType`)
- **Functions, Variables**: Use camelCase (e.g., `calculateTotal`, `userName`)
- **Constants**: Use UPPER_SNAKE_CASE (e.g., `MAX_SIZE`, `DEFAULT_VALUE`)
- **Private members**: Prefix with underscore or use clear naming (e.g., `_internal`, `privateHelper`)

### 15.2 Code Organization

- One namespace per file
- Group related functionality in the same namespace
- Use imports to reference external code
- Keep functions focused and small

### 15.3 Error Handling

- Use `fail` for unrecoverable errors
- Use `handle` blocks to catch and recover from errors
- Validate inputs at function boundaries

### 15.4 Comments

- Write the documentation of every public declaration in the `//` lines right above
  it ([12.4](#12-4-documentation-comments)): what it gives back, when it fails and with
  what, who deletes what
- Keep notes about the implementation inside the body
- Explain complex algorithms and business logic

---

## Appendix A: Reserved Keywords

All keywords are reserved and cannot be used as declared names (variables, parameters,
fields, methods, functions, classes) — enforced from 0.15.0:

```
abstract    as          bool        break       byte
case        class       complex     const       continue
default     delete      double      else        elsif
enum        error       fail        false       final
float       for         handle      if          import
in          int         interface   long        namespace
new         null        pointer     private     protected
public      return      short       static      string
struct      suite       switch      test        true
uint        ulong       ushort      void        while
```

> `this` is **not** a reserved keyword (see [Section 2.1](#2-1-keywords)); `delete` is one from 0.15.0. Neither is `out`, which is now an ordinary identifier — the standard library still uses it as a parameter name for C-ABI output parameters. `unique`, `shared` and `weak` are ordinary names: `new unique`, `new shared` and `weak h` were removed in 0.16.0 and are compile errors (see [Releasing is written by the program](#releasing-is-written-by-the-program)).

---

## Appendix B: Operator Precedence

Fly uses a **flat** precedence scheme with only six binary levels. From highest to lowest precedence (tightest to loosest binding):

1. **Primary / postfix / unary**: literals, identifiers, calls `()`, subscript `[]`, member `.`, then prefix/postfix `++` `--`, `!`, unary `-`. Postfix `++`/`--` bind **same-line only**: a leading `++`/`--` on the next line is a new prefix statement, never the previous operand's postfix.
2. **Multiplicative**: `*`, `/`, `%`
3. **Additive**: `+`, `-`
4. **Relational & Equality** (one level): `==`, `!=`, `<`, `>`, `<=`, `>=`
5. **Logical, Bitwise & Shift** (one level): `||`, `&&`, `|`, `&`, `^`, `<<`, `>>`
6. **Ternary**: `?:`
7. **Assignment** (right-associative): `=`, `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`

> ⚠️ **Differs from C/C++/Java.** Bitwise (`&` `|` `^`) and shift (`<<` `>>`) operators sit at the *same, looser* level as the logical operators — below the comparison operators. Read the C way, `a & b == c` would be `(a & b) == c`; in Fly it is `a & (b == c)`.
>
> **From 0.15.0 the ambiguous forms are compile-time errors**, so the reading is always written out:
>
> - two **different** operators of level 5 chained without parentheses — `a || b && c`, `x << 2 | y`, `a & b | c` — are rejected: write `(a || b) && c` or `a || (b && c)`. The same operator repeated (`a && b && c`, `m & n & 7`) is fine;
> - a **comparison as the operand of a bitwise or shift operator** — `flags & mask == 0`, `a == b & c` — is rejected: write `(flags & mask) == 0`. Comparisons joined by `&&` or `||` (`a == b && c < d`) mean the same in every language and stay legal.
>
> ```
> main.fly:4:14: error: '&' binds looser than the comparison '==' in Fly ('a & b == c' means 'a & (b == c)'): add parentheses
> ```

---

## Appendix C: Error Handling Quick Reference

Fly uses `fail` and `handle` keywords for error handling, which differs from traditional try-catch mechanisms.

### Quick Comparison

| Concept | Fly Syntax | Traditional (Java/C++) |
|---------|------------|------------------------|
| Throw exception | `fail` | `throw` |
| Throw with message | `fail "Error message"` | `throw new Exception("Error message")` |
| Throw with code | `fail 404` | `throw 404` or custom exception |
| Catch exception | `handle { ... }` | `try { ... } catch { ... }` |
| Inspect the outcome | `handle { ... }` then `if (error)` | `catch (Exception err) { ... }` |
| Error type | `error` | `Exception` or custom class |

### Common Patterns

```fly
// Pattern 1: Simple fail
void operation() {
    fail                        // Throw exception
}

// Pattern 2: Fail with integer code
void check() {
    fail 404                    // Error code
}

// Pattern 3: Fail with string message
void load() {
    fail "File not found"       // Error message
}

// Pattern 4: Simple handle
handle operation()              // Catch and ignore

// Pattern 5: Handle with error capture
handle {
    riskyOperation()
}
if error {
    // Handle error
}

// Pattern 6: Handle with recovery
handle {
    computation()
}
if error {
    fallbackOperation()
}
```

### Error Types

- **void**: `fail` (no value)
- **integer**: `fail 404`, `fail 500`, `fail -1`
- **string**: `fail "Error message"`, `fail "Not found"`
- **object**: `fail errorObject`

### Key Points

1. **`fail`** immediately terminates function execution
2. **`handle`** catches exceptions in the enclosed block
3. **`error`** type stores exception information
4. Multiple operations can be wrapped in a single `handle` block
5. Error handling is more concise than traditional try-catch
6. No exception type hierarchy needed—use simple values
7. **`main()` function:** Unhandled errors cause the application to return exit code 1; handled errors allow return code 0

### Main Function and Exit Codes

The `main()` function has special error handling behavior:

```fly
void main() {
    // If no error occurs or all errors are handled: returns 0
    // If an unhandled error occurs: returns 1
}
```

**Examples:**

```fly
// Returns 0 (success)
void main() {
    handle mayFail()
}

// Returns 1 (failure)
void main() {
    mayFail()  // Error not handled
}

// Returns 0 (success) - error is caught and handled
void main() {
    handle {
        riskyOperation()
    }
    if error {
        // Handle gracefully
    }
}
```

---

**© Fly Project - https://flylang.org**  
**Licensed under Apache License v2.0**  
**Documentation Version 1.1 - June 2026** — revised to match the compiler (Parser / AST / Resolver): mandatory return types, constructors & `this`, for-in loops, generics with bounds, testing constructs, automatic memory management, and corrected operator precedence.

