#!/usr/bin/env bash
# Publish a Fly release on the site: every step of "Adding a release" in README.md.
#
#   scripts/publish-release.sh [--wait <minutes>] <version> <fly-checkout> <fly>
#
# <version>       the published release of fly-lang/fly, e.g. 0.24.0 (no leading "v")
# <fly-checkout>  a checkout of fly-lang/fly at the tag v<version>
# <fly>           the fly program of that release (it runs `fly doc`)
# --wait <min>    wait up to <min> minutes for the benchmarks of the release
#                 (default 0: they must be there already)
#
# The release workflow of fly-lang/fly runs it at the end of each release, then commits
# and pushes what it changed; by hand it does the same in a checkout of this repo. It
# changes the working tree only, and stops at the first piece that is missing:
#
#   1. the pages of the standard library, with scripts/api-pages.sh;
#   2. the tables of the release v<version> of fly-lang/benchmarks, in place of the ones
#      at the end of content/docs/Fly-Benchmarks.md;
#   3. the specification (spec/Fly-Language-Reference.md of the release), the list of the
#      diagnostics (spec/Fly-Diagnostics.md, from 0.24.0) and the Conformance page
#      (scripts/conformance-page.sh) written into content/docs/, then the docs frozen in
#      content/docs/<version>/ and /docs/fly-*/ moved onto them, with scripts/snapshot-docs.sh;
#   4. config.toml: <version> in extra.docs.versions and in extra.docs.latest;
#   5. content/install/<version>.md, made from the page of the release before when it
#      was not written by hand (its text is to be read again);
#   6. static/install.sh and static/install.ps1 from the release, attestations verified;
#   7. `zola build`, and the pages of the release are in what it built.
#
# Only a release newer than every one on the site is published here: the drafts of
# content/docs/ describe the newest version. An older one (a fix of an older line) is an
# error: publish it by hand, freezing the drafts as they were at its release
# (scripts/snapshot-docs.sh <version> <git-ref>). A release already on the site is
# published again from its snapshot: when nothing changed, nothing changes.
#
# Needs gh (signed in, or GH_TOKEN), git and zola on PATH.
set -euo pipefail

usage() {
    sed -n '2,33p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
}

die() {
    echo "error: $*" >&2
    exit 1
}

wait_minutes=0
if [ "${1:-}" = "--wait" ]; then
    [ $# -ge 2 ] || usage
    wait_minutes="$2"
    shift 2
fi
[ $# -eq 3 ] || usage

version="$1"
checkout="$(cd "$2" && pwd)"
fly="$3"
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

case "$version" in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) die "give the version as <major>.<minor>.<patch>, without the leading v ($version)" ;;
esac
case "$wait_minutes" in
    ''|*[!0-9]*) die "--wait takes a number of minutes ($wait_minutes)" ;;
esac
for tool in gh git zola; do
    command -v "$tool" > /dev/null || die "$tool is not on PATH"
done
[ -x "$fly" ] || die "no fly program at $fly"

# The release is published.
published="$(gh release view "v$version" -R fly-lang/fly --json isDraft,publishedAt \
    --jq 'select(.isDraft == false) | .publishedAt' 2> /dev/null || true)"
[ -n "$published" ] || die "v$version is not a published release of fly-lang/fly"
date="${published%%T*}"

# Which releases the site has: the snapshots in content/docs/.
newest="$(cd content/docs && ls -d */ | tr -d / | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)"
dest="content/docs/$version"
if [ -d "$dest" ]; then
    if [ "$version" != "$newest" ]; then
        echo "$version is on the site and $newest is newer: nothing to do"
        exit 0
    fi
    echo "$version is on the site already: checking it"
    fresh=0
else
    if [ "$(printf '%s\n%s\n' "$newest" "$version" | sort -V | tail -1)" != "$version" ]; then
        die "$version is older than $newest, the newest release on the site: the drafts describe a later" \
            "version. Publish it by hand (README.md, \"Adding a release\") with the docs of its own time."
    fi
    fresh=1
fi

# The sources are those of its tag.
tag_sha="$(gh api "repos/fly-lang/fly/commits/v$version" --jq .sha)"
have_sha="$(git -C "$checkout" rev-parse HEAD)"
[ "$tag_sha" = "$have_sha" ] || die "$checkout is at $have_sha, the tag v$version at $tag_sha"

if [ "$fresh" = 1 ]; then
    # The benchmarks run on their own after the release, a few minutes.
    bench="$(mktemp -d)"
    trap 'rm -rf "$bench"' EXIT
    deadline=$(( $(date +%s) + wait_minutes * 60 ))
    until gh release download "v$version" -R fly-lang/benchmarks -p "fly-$version-*.md" -D "$bench" \
            --clobber 2> /dev/null; do
        if [ "$(date +%s)" -ge "$deadline" ]; then
            die "no release v$version of fly-lang/benchmarks: its Benchmarks workflow has not published" \
                "the tables (https://github.com/fly-lang/benchmarks/actions)"
        fi
        echo "waiting for the benchmarks of $version..."
        sleep 60
    done
    for os in linux windows; do
        [ -f "$bench/fly-$version-$os.md" ] || die "the benchmarks of $version have no table for $os"
    done

    # 1. The pages of the standard library.
    bash scripts/api-pages.sh "$checkout" "$fly"

    # 2. The tables of the release at the end of the benchmarks page.
    page=content/docs/Fly-Benchmarks.md
    marker='<!-- The tables of the release'
    [ "$(grep -c "^$marker" "$page")" = 1 ] || die "$page has no line starting with: $marker"
    {
        sed -n "1,/^$marker/p" "$page"
        for os in linux windows macos; do
            f="$bench/fly-$version-$os.md"
            [ -f "$f" ] || continue
            head -1 "$f" | grep -q '^## ' || die "$(basename "$f") does not start with a heading"
            echo
            sed -e 's/\r$//' -e "1s/^## /## Fly $version on /" "$f"
        done
    } > "$page.new"
    mv "$page.new" "$page"

    # 3. The docs of the release: the specification, the list of the diagnostics and the
    # conformance page come from the release's own tree (fly-lang/fly#225, fly-lang/fly#563),
    # the other pages are the drafts. The list exists from 0.24.0, and the specification of a
    # release that has it links to it.
    if [ -f "$checkout/spec/Fly-Language-Reference.md" ]; then
        cp "$checkout/spec/Fly-Language-Reference.md" content/docs/Fly-Language-Reference.md
        if [ -f "$checkout/spec/Fly-Diagnostics.md" ]; then
            cp "$checkout/spec/Fly-Diagnostics.md" content/docs/Fly-Diagnostics.md
        elif grep -q '@/docs/Fly-Diagnostics.md' content/docs/Fly-Language-Reference.md; then
            die "the specification of v$version links to Fly-Diagnostics.md, which it does not have"
        fi
        bash scripts/conformance-page.sh "$checkout"
    fi
    bash scripts/snapshot-docs.sh "$version"
fi
bash scripts/snapshot-docs.sh --latest "$version"

# 4. config.toml.
sed -i -E "s/^(latest *= *)\"[^\"]*\"/\1\"$version\"/" config.toml
if ! grep -E '^versions *=' config.toml | grep -qF "\"$version\""; then
    sed -i -E "s/^(versions *= *\[)/\1\"$version\", /" config.toml
fi
grep -qE "^latest *= *\"$version\"" config.toml || die "config.toml: extra.docs.latest is not $version"
grep -E '^versions *=' config.toml | grep -qF "[\"$version\"" ||
    die "config.toml: $version is not the first of extra.docs.versions"

# 5. The install page.
install="content/install/$version.md"
if [ ! -f "$install" ]; then
    before="$(cd content/install && ls | sed -n 's/\.md$//p' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' |
        sort -V | tail -1)"
    [ -n "$before" ] || die "no install page to start $install from"
    seed="$(sed -n 's/^FLY_VERSION="\${FLY_VERSION:-\([0-9.]*\)}"$/\1/p' "$checkout/ci/linux/stage0.sh")"
    llvm="$(sed -n 's/^LLVM_VERSION="\${LLVM_VERSION:-\([0-9.]*\)}"$/\1/p' "$checkout/ci/linux/stage0.sh")"
    [ -n "$seed" ] && [ -n "$llvm" ] || die "no FLY_VERSION or LLVM_VERSION in ci/linux/stage0.sh of v$version"
    before_seed="$(sed -n 's/^seed = "\(.*\)"$/\1/p' "content/install/$before.md")"
    [ -n "$before_seed" ] || die "content/install/$before.md has no seed"
    re() { printf '%s' "$1" | sed 's/\./\\./g'; }
    # the seed only where the page names it: another line may name the same version
    sed -e "/seed/s/$(re "$before_seed")/@SEED@/g" \
        -e "s/$(re "$before")/$version/g" \
        -e "s/@SEED@/$seed/g" \
        -e "s#release/$(re "${before%.*}")\.X#release/${version%.*}.X#g" \
        -e "s/^date = .*/date = \"$date\"/" \
        -e "s/LLVM [0-9][0-9.]*[0-9]/LLVM $llvm/g" \
        "content/install/$before.md" > "$install"
    echo "warning: $install was made from the page of $before: read its text again" >&2
fi
grep -qF "version = \"$version\"" "$install" || die "$install: its version is not $version"
grep -qF "ref = \"v$version\"" "$install" || die "$install: its ref is not v$version"

# 6. The installer of the release.
gh release download "v$version" -R fly-lang/fly -p 'install.*' -D static --clobber
gh attestation verify static/install.sh -R fly-lang/fly > /dev/null
gh attestation verify static/install.ps1 -R fly-lang/fly > /dev/null
echo "static/install.sh and static/install.ps1: those of v$version, attestations verified"

# 7. The site builds, and has the pages of the release.
out="$(mktemp -d)"
zola build --output-dir "$out/public"
for f in "docs/$version/fly-cli/index.html" "docs/$version/fly-api-str/index.html" \
         "docs/$version/fly-benchmarks/index.html" "install/$version/index.html"; do
    [ -f "$out/public/$f" ] || die "the site has no $f"
done
grep -qF "/docs/$version/fly-cli/" "$out/public/docs/fly-cli/index.html" ||
    die "/docs/fly-cli/ does not lead to the $version pages"
grep -qF "Fly $version on Linux" "$out/public/docs/$version/fly-benchmarks/index.html" ||
    die "the benchmarks page of $version has no table of $version"
rm -rf "$out"
echo "Fly $version is ready to publish: commit and push the working tree"
