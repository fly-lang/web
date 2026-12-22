+++
aliases = ["/docs/fly-api-os-time/"]
title = "fly.os.time"
description = "The module fly.os.time of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 124

[extra]
api = true
+++

# fly.os.time

The clock of the system, the clock for measures, lengths of time, time zones, and times as
text.

```fly
import fly.os.io
import fly.os.time
import fly.os.time.Duration
import fly.os.time.Time

void main() {
    Time start = time.monotonic()
    Duration pause = {nsec = 100000000}
    time.sleep(pause)
    Duration took = time.diff(start, time.monotonic())
    io.printLn(time.durationFormat(took))                           // about 100ms
    io.printLn(time.format(time.now(), "2006-01-02 15:04:05"))      // in UTC
}
```

**Patterns.** `format` and `parse` take a pattern: the reference time, Mon Jan 2 2006
15:04:05 -07:00, written as the text should be.

| Token | Meaning |
|---|---|
| `2006` | the year, in 4 digits |
| `01` | the month, 01 to 12 |
| `02` | the day, 01 to 31 |
| `15` | the hour, 00 to 23 |
| `04` | the minute |
| `05` | the second |
| `-07:00` | the offset from UTC, `+02:00` (from 0.21.0) |

Everything else stands for itself. Names of months and days, and parts of a second, have no
token.

**Time zones** (from 0.21.0). The rules are those of the system, which keeps them up to
date: `/usr/share/zoneinfo` on Linux and macOS, `icu.dll` on Windows 10 version 1903 and
later. Two systems with a different version of the database can differ on the years to
come.

```fly
import fly.os.io
import fly.os.time
import fly.os.time.Time
import fly.os.time.Zone

void main() {
    Zone rome = time.zone("Europe/Rome")
    Time t = time.parse("2026-07-01 09:00", "2006-01-02 15:04", rome)
    io.printLn(time.format(t, "2006-01-02 15:04 -07:00"))           // 2026-07-01 07:00 +00:00
    io.printLn(time.format(t, "15:04", time.zone("Asia/Tokyo")))    // 16:00
    io.printLn(time.format(time.now(), "15:04", time.localZone()))
}
```

A time zone has two special hours a year. One the clocks show twice, when they go back, is
read as the first of the two; one they skip, when they go forward, moves forward as they
do: in Rome 02:30 of 29 March 2026 is 03:30.

### `Zone`

```fly
public struct Zone
```

A time zone: how far from UTC the clocks of a place are, at any instant. It is only data,
with nothing to delete. `zone`, `localZone` and `utc` give one. The first two read the
rules of the system: keep a zone, rather than asking for it at each use.

- `string name`: its name, `Europe/Rome`; `""` when the system does not say which its own is
- `string table`: its rules, in a form that only this module reads; `""` for UTC

### `utc`

```fly
public Zone utc()
```

The zone of UTC. It needs no data and never fails.

### `zone`

```fly
public Zone zone(const string name)
```

The time zone with this name in the IANA database, `Europe/Rome`. It fails with
`TimeError.NO_ZONE` when the name does not exist, when the system has no data, and, from
0.23.0, when the data of the zone is damaged.

### `localZone`

```fly
public Zone localZone()
```

The time zone this system is set to. On Linux and macOS the variable `TZ` comes first: a
name, the path of a zone file, or a rule (`CET-1CEST,M3.5.0,M10.5.0/3`), whose text is then
the name of the zone. A system that is set to none is on UTC.

It fails with `TimeError.NO_ZONE` when the data of the zone is missing or damaged, and when
`TZ` is not a zone. So does, from 0.23.0, a rule with an offset past 24 hours or the time
of a change past 167 hours.

### `offset`

```fly
public int offset(const Zone zone, const Time t)
```

How many seconds the clocks of the zone are ahead of UTC at the instant `t`: 7200 in Rome
in summer, -18000 in New York in winter.

### `TimeError`

```fly
public enum TimeError
```

The failures of `fly.os.time`.

- `BAD_FORMAT = 1`: a text that does not match its pattern, or a date that does not exist
- `NO_ZONE = 2`: a time zone that does not exist, or a system without the data of the zones

### `Time`

```fly
public struct Time
```

A point in time: the seconds and nanoseconds since the Unix epoch, 1970-01-01 00:00:00 UTC.
It has no time zone.

- `long sec`: whole seconds since the epoch; negative before 1970
- `long nsec`: the nanoseconds after `sec`, from 0 to 999999999, also before 1970

### `Duration`

```fly
public struct Duration
```

A length of time in nanoseconds; it can be negative.

- `long nsec`: the nanoseconds

### `now`

```fly
public Time now()
```

The time of the system's clock.

### `monotonic`

```fly
public Time monotonic()
```

The time of a clock that only goes forward, for measuring how long something takes: `diff`
of two of them. It does not count from 1970, so it is no date.

### `sleep`

```fly
public void sleep(const Duration d)
```

Stop this thread for the duration `d`; one of 0 or less returns at once. On Windows the
duration is cut to whole milliseconds.

### `since`

```fly
public Duration since(const Time t)
```

The time passed from `t`, given by `now`, to now. It uses the system's clock, which can be
moved meanwhile: to measure, use `diff` of two `monotonic` times.

### `diff`

```fly
public Duration diff(const Time a, const Time b)
```

The time from `a` to `b`, which is `b - a`: negative when `b` is before `a`.

### `add`

```fly
public Time add(const Time t, const Duration d)
```

The time `d` after `t`, or before it when `d` is negative.

### `compare`

```fly
public int compare(const Time a, const Time b)
```

Compare two times: -1 when `a` is before `b`, 0 when they are the same, 1 when `a` is after
`b`.

### `unix`

```fly
public long unix(const Time t)
```

The seconds of `t` since 1970-01-01 00:00:00 UTC, without the nanoseconds.

### `unixNano`

```fly
public long unixNano(const Time t)
```

The nanoseconds of `t` since 1970-01-01 00:00:00 UTC. They fit in a `long` for the years
from 1678 to 2261.

### `fromUnix`

```fly
public Time fromUnix(const long sec)
```

The time of a number of seconds since 1970-01-01 00:00:00 UTC.

### `fromUnixNano`

```fly
public Time fromUnixNano(const long nsec)
```

The time of a number of nanoseconds since 1970-01-01 00:00:00 UTC, which may be negative.

### `format`

```fly
public string format(const Time t, const string pattern)
```

Write a time in UTC as the pattern says (the tokens are at the top of this page). A year
past 9999 takes more than 4 digits, and one before the year 0 has a minus sign. Times
before 1970 are right from 0.21.0.

```fly
public string format(const Time t, const string pattern, const Zone zone)
```

The same on the clocks of a time zone.

### `formatSec`

```fly
public string formatSec(const long sec, const string pattern)
```

`format` in UTC of an instant given in seconds since 1970.

### `parse`

```fly
public Time parse(const string s, const string pattern)
```

Read a time that `s` writes as the pattern says, in UTC. A field the pattern does not have
is that of 1970-01-01 00:00:00. With `-07:00` in the pattern the offset is the one in the
text.

It fails with `TimeError.BAD_FORMAT` unless `s` is what `pattern` describes: digits where
the pattern has a token, the pattern's own character everywhere else, and nothing after it.
From 0.23.0 the date must also exist: a month from 1 to 12, a day of that month, an hour up
to 23, minutes and seconds up to 59, an offset up to 23:59.

```fly
import fly.os.time
import fly.os.time.Time

Time t = time.parse("2026-03-09 14:05:00", "2006-01-02 15:04:05")
t = time.parse("09/03/2026", "2006-01-02")   // fails with TimeError.BAD_FORMAT
```

```fly
public Time parse(const string s, const string pattern, const Zone zone)
```

The same on the clocks of a time zone. An offset in the text comes before the one of the
zone. A time the clocks show twice is the first of the two; one they skip moves forward as
they do.

### `parseToSec`

```fly
public long parseToSec(const string s, const string pattern)
```

`parse` in UTC, with the instant given in seconds since 1970.

### `durationSecs`

```fly
public long durationSecs(const Duration d)
```

The whole seconds of a duration; the rest is cut.

### `durationMillis`

```fly
public long durationMillis(const Duration d)
```

The whole milliseconds of a duration; the rest is cut.

### `durationMicros`

```fly
public long durationMicros(const Duration d)
```

The whole microseconds of a duration; the rest is cut.

### `durationFormat`

```fly
public string durationFormat(const Duration d)
```

A duration as a short text. From one second on it has the hours, the minutes and the
seconds, without the parts of a second: `1h30m05s`, `2m07s`, `5s`. A shorter one has a
single unit, cut to a whole number: `500ms`, `200us`, `5ns`. No time at all is `0s`. The
sign of a negative duration is not written.

### `nowSec`

```fly
public long nowSec()
```

The time of the system's clock, in whole seconds since 1970.

### `durationFormatNsec`

```fly
public string durationFormatNsec(const long nsec)
```

`durationFormat` of a number of nanoseconds.
