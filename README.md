<p align="center">
  <a href="https://flylang.org">
    <img src="https://github.com/fly-lang/graphics/blob/main/logo/fly_logo_300.png?raw=true" alt="Fly Logo" width="180">
  </a>
</p>

<h3 align="center">flylang.org</h3>

<p align="center">
  Source code of the official <a href="https://flylang.org">Fly Programming Language</a> website.
  <br><br>
  <a href="https://flylang.org">flylang.org</a>
  ·
  <a href="https://github.com/fly-lang/web/issues">Report a Bug</a>
  ·
  <a href="https://github.com/fly-lang/web/discussions">Discussions</a>
</p>

<p align="center">
  <a href="https://github.com/fly-lang/web/actions/workflows/deploy.yml">
    <img src="https://github.com/fly-lang/web/actions/workflows/deploy.yml/badge.svg" alt="Deploy">
  </a>
  <a href="https://flylang.org">
    <img src="https://img.shields.io/website?url=https%3A%2F%2Fflylang.org&label=flylang.org" alt="Website">
  </a>
  <a href="https://github.com/fly-lang/web/blob/main/LICENSE.txt">
    <img src="https://img.shields.io/badge/license-Apache--2.0-blue.svg" alt="License">
  </a>
</p>

---

## About

This repository contains the source of [flylang.org](https://flylang.org), built with
[Zola](https://www.getzola.org/) (a static site generator) and deployed to
[Cloudflare Pages](https://pages.cloudflare.com/) on every push to `main`.

## Tech Stack

| Layer | Tool |
|-------|------|
| Static site generator | [Zola](https://www.getzola.org/) 0.23.6 (Tera 2 templates) |
| Styles | SCSS (compiled by Zola) |
| Hosting | [Cloudflare Pages](https://pages.cloudflare.com/) |
| CI/CD | GitHub Actions |

## Getting Started

### Install Zola

**macOS (Homebrew)**
```bash
brew install zola
```

**Linux (snap)**
```bash
snap install zola --edge
```

**Linux (manual)**
```bash
ZOLA_VERSION="0.23.6"
curl -sL "https://github.com/getzola/zola/releases/download/v${ZOLA_VERSION}/zola-v${ZOLA_VERSION}-x86_64-unknown-linux-gnu.tar.gz" | tar xz
sudo mv zola /usr/local/bin/
```

**Windows (winget)**
```bash
winget install getzola.zola
```

Verify the installation:
```bash
zola --version
```

### Local development

```bash
git clone https://github.com/fly-lang/web.git
cd web
zola serve
```

The site is available at `http://127.0.0.1:1111` with live reload on every change.

### Build

```bash
zola build
```

Output is written to the `public/` directory.

## Project Structure

```
web/
├── config.toml               # Zola configuration; [extra.docs] lists the doc versions
├── content/                  # Markdown pages
│   ├── _index.md             # Home
│   ├── docs/                 # Documentation (the canonical language spec)
│   │   ├── _index.md         # /docs/ = index of the latest release
│   │   ├── Fly-*.md          # Draft docs of the version in development (NOT published)
│   │   └── <version>/        # Published docs of each release (0.15.2, 0.15.0, …)
│   ├── install/              # Install page
│   │   ├── _index.md         # Notes shown on the page
│   │   └── <version>.md      # Build-from-source instructions of each release
│   ├── community.md
│   ├── code-of-conduct.md
│   ├── privacy-policy.md
│   └── licenses.md
├── templates/                # Tera 2 HTML templates
│   ├── base.html             # Shared layout (nav + footer)
│   ├── index.html            # Home page
│   ├── page.html             # Generic page
│   ├── docs.html             # Docs index of a version
│   ├── docs-page.html        # A docs page (sidebar + version picker)
│   ├── docs-components.html  # Version picker and banners
│   ├── install.html          # Install page (downloads + build instructions)
│   └── install-version.html  # /install/<version>/ → redirect to the install page
├── scripts/
│   ├── snapshot-docs.sh      # Publishes the docs of a release into content/docs/<version>/
│   └── preview-drafts.sh     # Serves the unpublished draft docs locally at /docs/draft/
├── sass/
│   └── main.scss             # All styles
├── static/                   # Copied as-is to public/
│   ├── img/
│   ├── fonts/
│   └── js/
│       ├── install.js        # Release downloads from the GitHub API, version switching
│       └── version-menu.js   # Keyboard / outside-click behaviour of the version menus
└── .github/
    └── workflows/
        └── deploy.yml        # Zola build → deploy to Cloudflare Pages
```

## Versions

The site publishes the documentation of **released** versions only, every release
and not just the latest. Nothing describing an unreleased version goes online.

- **Docs** — each release has its documentation frozen at `/docs/<version>/`; `/docs/`
  shows the latest release (`extra.docs.latest` in `config.toml`), and the
  version-less page URLs (`/docs/fly-cli/`, …) redirect to the latest release's pages.
  A picker on every docs page opens the same page in another release, and a banner on
  older releases points to the latest one.
- **Drafts** — `content/docs/Fly-*.md` are the working copy of the docs, edited along
  with the version in development. Zola skips them (`ignored_content` in
  `config.toml`), so they are published only when a release snapshots them. To preview
  them locally, run `scripts/preview-drafts.sh` (`zola serve` with the drafts at
  `/docs/draft/`, a gitignored copy removed on exit).
- **Install** — downloads default to the latest release; a picker (or `?version=<x>`
  in the URL) shows the packages of any other release, read from the GitHub releases
  API. The build-from-source instructions follow the chosen release, because each one
  builds from its own tag with the toolchain of its time. `/install/<version>/` links
  straight to them.

### The pages of the standard library

The page of each module (`Fly-API-str.md`, `Fly-API-os-fs.md`, …) is generated from the
sources of the library, never written by hand: to change one, change the comment above
the declaration in `std/lib` of fly-lang/fly. The script runs `fly doc` (from 0.24.0):

```bash
scripts/api-pages.sh ../fly_0.24.x          # a checkout with its stage 2 built
```

Git does not keep them in `content/docs/`; the snapshot of a release does. `Fly-API.md`,
with the conventions and the index of the modules, is written by hand.

### Adding a release

The release workflow of fly-lang/fly publishes each release here by itself: its last job,
`site`, runs `scripts/publish-release.sh` and pushes the result to `main`, whose deploy puts
it online. The job waits for the benchmarks of the release (a release of
[fly-lang/benchmarks](https://github.com/fly-lang/benchmarks), a few minutes after) and
writes nothing when a piece is missing; "Re-run failed jobs" once the piece is there. Run
again on the same release, it pushes nothing. It needs the secret `SITE_TOKEN` of
fly-lang/fly: a fine-grained token with Contents: read and write on fly-lang/web only.

What the drafts need before the release, by hand: `content/docs/Fly-*.md` describe it, except
`Fly-Language-Reference.md`, the specification, which lives in fly-lang/fly as
`spec/Fly-Language-Reference.md` and is copied from the release's tree, and `Fly-Conformance.md`,
which `scripts/conformance-page.sh` writes from the release's `conformance/` (edit
`scripts/conformance-static.md` for its platforms and protections);
`content/install/<version>.md` when its build changed (otherwise the script makes it from
the page of the release before, replacing the versions, the seed, the branch, the date and
LLVM); `content/install/_index.md` when installing changed.

By hand, the same steps, from a checkout of fly-lang/fly at the tag and the `fly` of the
release (signed in to `gh`, `zola` on PATH):

```bash
git clone --branch v0.24.0 --config core.autocrlf=false https://github.com/fly-lang/fly.git ../fly-0.24.0
scripts/publish-release.sh 0.24.0 ../fly-0.24.0 ~/.flylang/versions/0.24.0/bin/fly
git add -A && git commit -m "Release 0.24.0: docs, standard library pages, benchmarks, install page" && git push
```

The script:

1. generates the pages of the standard library (above);
2. puts the tables of the release `v<version>` of fly-lang/benchmarks at the end of
   `content/docs/Fly-Benchmarks.md`, in place of the ones below its line
   `<!-- The tables of the release ... -->`;
3. freezes the docs and moves the `/docs/fly-*/` redirects onto them:
   `scripts/snapshot-docs.sh <version>` copies `content/docs/Fly-*.md` into
   `content/docs/<version>/` and rewrites the internal links so the snapshot only links
   to itself; `scripts/snapshot-docs.sh --latest <version>` moves the redirects;
4. adds the version at the front of `extra.docs.versions` in `config.toml` and sets
   `extra.docs.latest`;
5. writes `content/install/<version>.md` when it is not there;
6. copies the installer of the release, the files behind <https://flylang.org/install.sh>
   and `install.ps1` (their source is `tools/installer/` in fly-lang/fly), and verifies
   their attestations:
   ```bash
   gh release download v<version> -R fly-lang/fly -p 'install.*' -D static --clobber
   gh attestation verify static/install.sh -R fly-lang/fly
   gh attestation verify static/install.ps1 -R fly-lang/fly
   ```
7. builds the site and checks that it has the pages of the release.

It publishes only a release newer than every snapshot in `content/docs/`. A release of an
older line (say 0.24.1 after 0.25.0) stops the job: the drafts describe a later version.
Publish it by hand with the steps above: freeze the docs as they were at its release
(`scripts/snapshot-docs.sh 0.24.1 <commit of this repo>`), and leave out `--latest`, its
installer in `static/` and `extra.docs.latest`, which stay on the newest release.

## Deployment

Deployments are automatic, through GitHub Actions:

- **Push to `main`** → build + production deploy to [flylang.org](https://flylang.org)
- **Pull request** → build + preview deploy with a unique URL

### Required GitHub secrets

| Secret | Where to find it |
|--------|------------------|
| `CLOUDFLARE_API_TOKEN` | Cloudflare → My Profile → API Tokens |
| `CLOUDFLARE_ACCOUNT_ID` | Cloudflare → right sidebar of the dashboard home |

## Contact

| | |
|-|-|
| Website | [flylang.org](https://flylang.org) |
| Email | [dev@flylang.org](mailto:dev@flylang.org) |
| Twitter / X | [@fly_lang](https://twitter.com/fly_lang) |
| Matrix | [#flylang:matrix.org](https://matrix.to/#/#flylang:matrix.org) |
| GitHub | [fly-lang](https://github.com/fly-lang) |

## License

Code — [Apache License 2.0](LICENSE.txt)  
Artwork — [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)
