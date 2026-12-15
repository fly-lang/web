+++
title = "Code Signing Policy"
+++

## Status

The Windows programs of Fly are **not signed yet**. We are applying to the free code signing program for open source
projects of [SignPath Foundation](https://signpath.org). This page will say when a release is the first to be signed.

Until then, Windows may show "Windows protected your PC" with an unknown publisher when a program from the zip is
started. To check what you downloaded, use the `SHA256SUMS` file and the attestations of the release, as described in
[Verify the download](/install/#verify-the-download).

## What will be signed

Fly's own Windows programs and libraries, built from [the Fly repository]({{ config.extra.github_repo }}) by GitHub
Actions and published on [its releases page]({{ config.extra.github_repo }}/releases):

- `fly.exe`, `fly-lsp.exe`, `fly-registry.exe`
- `fly_compiler.dll`, `fly_runtime.dll`
- `install.ps1`, the installer script

The zip also contains programs of other open source projects, built from their sources without changes: LLVM
(`LLVM-C.dll`, `ld.lld.exe`, `lldb.exe`, `liblldb.dll`, `lldb-dap.exe`) and the llvm-mingw libraries. We do not
sign them.

Programs you build with Fly are yours: they are not signed by this project.

Each release is signed once, by its release workflow, after a team member has approved the signing request. The
`SHA256SUMS` file and the attestations of a signed release are made after signing, so they match the signed files.

## Team roles

Fly is maintained by one person, who holds every role:

- Committers and reviewers: [fly-lang]({{ config.extra.github_org }})
- Approvers: [fly-lang]({{ config.extra.github_org }})

## Privacy

This program will not transfer any information to other networked systems unless specifically requested by the user
or the person installing or operating it.

For example, `fly` downloads the dependencies a project declares and, with `fly upgrade`, a new release of Fly from
GitHub. `fly-registry` is a package server: it answers the clients that connect to it and sends nothing on its own.
Fly sends no usage data. The website has its own [privacy policy](/privacy-policy/).

## Installing and uninstalling

The installer adds one directory to the user's `PATH` and says so. With `-NoModifyPath` it leaves the `PATH` alone.
`fly uninstall --all` removes Fly and its `PATH` entry. See [the installer](/install/#the-installer).
