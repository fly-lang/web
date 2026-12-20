#!/usr/bin/env bash
# Write content/docs/Fly-Conformance.md from a checkout of fly-lang/fly: what the release
# conforms to (fly-lang/fly#225).
#
#   scripts/conformance-page.sh <fly-checkout>
#
# The specification is <fly-checkout>/spec/Fly-Language-Reference.md, the conformance suite
# <fly-checkout>/conformance. The page gives the numbers of the suite, the divergences still
# open (one per diverges.txt: a test the compiler does not pass yet, and the issue that fixes
# it), then scripts/conformance-static.md: platforms, protections, how to report a difference.
# publish-release.sh runs it for each release; by hand it only changes the working tree.
set -euo pipefail

[ $# -eq 1 ] || { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
fly="$(cd "$1" && pwd)"
root="$(cd "$(dirname "$0")/.." && pwd)"
spec="$fly/spec/Fly-Language-Reference.md"
suite="$fly/conformance"
[ -f "$spec" ] || { echo "error: no $spec" >&2; exit 1; }
[ -d "$suite/probes" ] || { echo "error: no $suite/probes" >&2; exit 1; }

# Sections (normative ones) and checked examples of the specification.
read -r sections normative examples < <(awk '
    /^```/ {
        if (fence) { fence = 0 } else {
            fence = 1
            kind = substr($0, 4)
            if (kind ~ /^fly( |$)/ && kind !~ /fragment/) { ex++ }
        }
        next
    }
    fence { next }
    pending { if ($0 != "<!-- informative -->") { norm++ } pending = 0 }
    /^#+ .*\{#[^}]+\}[[:space:]]*$/ { sec++; pending = 1 }
    END { if (pending) { norm++ } print sec + 0, norm + 0, ex + 0 }
' "$spec")

probes=0
for family in "$suite"/probes/sema/* "$suite"/probes/errors "$suite"/probes/heap "$suite"/probes/lib; do
    [ -d "$family" ] || continue
    n=$(find "$family" -mindepth 1 -maxdepth 1 -type d | wc -l)
    probes=$((probes + n))
done
suites=$(find "$suite/suites" -name '*Suite.fly' | wc -l)
tests=$((probes + suites))

# The divergences: one row per diverges.txt.
rows=""
open=0
while IFS= read -r file; do
    [ -n "$file" ] || continue
    test="${file#"$suite"/probes/}"
    test="${test%/diverges.txt}"
    text="$(head -n 1 "$file" | tr -d '\r')"
    issue="$(printf '%s\n' "$text" | grep -o 'fly-lang/fly#[0-9]*' | head -n 1 || true)"
    what="$(printf '%s\n' "$text" | sed 's/^fly-lang\/fly#[0-9]*[^:]*: *//')"
    point="$(printf '%s\n' "$text" | sed -n 's/^fly-lang\/fly#[0-9]* \(point [0-9]*\):.*/\1/p')"
    link=""
    if [ -n "$issue" ]; then
        link="[$issue](https://github.com/fly-lang/fly/issues/${issue#fly-lang/fly#})"
        [ -n "$point" ] && link="$link, $point"
    fi
    rows="$rows| \`$test\` | $what | $link |"$'\n'
    open=$((open + 1))
done < <(find "$suite/probes" -name diverges.txt | sort)

out="$root/content/docs/Fly-Conformance.md"
{
    cat <<EOF
+++
title = "Conformance"
description = "What this release of Fly conforms to: the conformance suite, the divergences still open, platforms and protections."
template = "docs-page.html"
weight = 6
+++

# Conformance

The [Language Reference](@/docs/Fly-Language-Reference.md) is the specification of Fly. The
conformance suite (\`conformance/\` in the fly repository) checks the compiler against it on every
build: every normative section of the specification is named by tests, every test names the
sections it checks, and every example of the specification compiles and behaves as shown.

## This release {#this-release}

| | |
|---|---|
| Sections of the specification | $sections, $normative of them normative |
| Tests of the conformance suite | $tests ($probes programs, $suites suites) |
| Examples of the specification checked | $examples |
| Divergences still open | $open |

## Divergences still open {#divergences}

EOF
    if [ "$open" -eq 0 ]; then
        echo "None: the compiler does what the specification says, as far as the suite checks it."
    else
        cat <<EOF
Each is a program of the conformance suite that the compiler does not handle yet as the
specification says. It runs on every build and must still fail; the issue fixes the compiler.

| Test | Difference | Issue |
|---|---|---|
EOF
        printf '%s' "$rows"
    fi
    echo
    cat "$root/scripts/conformance-static.md"
} > "$out"
echo "wrote $out: $sections sections, $tests tests, $open divergences"
