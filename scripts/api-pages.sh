#!/usr/bin/env bash
# Generate the draft pages of the standard library from its sources.
#
#   scripts/api-pages.sh <fly-checkout> [<fly>]
#
# <fly-checkout>  a checkout of fly-lang/fly at the commit the docs describe
# <fly>           the fly program to use; omitted = the checkout's own stage 2
#
# Runs `fly doc std/lib` and writes content/docs/Fly-API-<module>.md, one page for
# each namespace: fly.os.fs is Fly-API-os-fs.md. They are drafts like the other
# Fly-*.md, but nobody edits them and git does not keep them: to change a page,
# change the comment in the source and run this again. snapshot-docs.sh freezes
# them with the rest of the docs of a release.
#
# Fly-API.md, written by hand, must link every page: a module it does not name is
# an error here, a link to a page that is gone is an error of `zola build`.
set -euo pipefail

if [ $# -lt 1 ] || [ $# -gt 2 ]; then
    sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
checkout="$(cd "$1" && pwd)"
fly="${2:-}"
if [ -z "$fly" ]; then
    for f in bin/fly fly.exe; do
        if [ -x "$checkout/.fly/bootstrap/stage2/$f" ]; then
            fly="$checkout/.fly/bootstrap/stage2/$f"
        fi
    done
fi
if [ -z "$fly" ]; then
    echo "error: no fly in $checkout/.fly/bootstrap/stage2: name the program to use" >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
(cd "$checkout" && "$fly" doc --out-dir "$(cygpath -m "$tmp" 2>/dev/null || echo "$tmp")" std/lib)

rm -f "$root"/content/docs/Fly-API-*.md
weight=100
missing=0
for f in "$tmp"/*.md; do
    ns="$(basename "$f" .md)"
    page="Fly-API-$(echo "${ns#fly.}" | tr . -).md"
    if ! grep -qF "](@/docs/$page)" "$root/content/docs/Fly-API.md"; then
        echo "error: Fly-API.md has no link to $page ($ns)" >&2
        missing=1
    fi
    {
        echo '+++'
        echo "title = \"$ns\""
        echo "description = \"The module $ns of the Fly standard library: its types, functions and failures.\""
        echo 'template = "docs-page.html"'
        echo "weight = $weight"
        echo
        echo '[extra]'
        echo 'api = true'
        echo '+++'
        echo
        echo "# $ns"
        # the page's own heading replaces the first line of the file
        tail -n +2 "$f"
    } > "$root/content/docs/$page"
    weight=$((weight + 1))
done
exit $missing
