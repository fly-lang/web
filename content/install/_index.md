+++
title = "Install"
template = "install.html"
sort_by = "weight"

[extra]
installer = """
<h2 id="installer">Install</h2>

<div class="install-os" data-os="linux macos">

**Linux and macOS**

```sh
curl -fsSL https://flylang.org/install.sh | sh
```

</div>
<div class="install-os" data-os="windows">

**Windows** (PowerShell)

```powershell
irm https://flylang.org/install.ps1 | iex
```

</div>

Open a new shell and run `fly --version`. The script downloads the latest release for
your system, checks it and puts it in `~/.flylang` (`%USERPROFILE%\\.flylang` on Windows);
it needs no administrator rights. [What it does, its options, upgrade and uninstall](#the-installer)
are below, and so are the [manual steps](#manual).
"""
+++

> **Status: pre-1.0.** Fly is under active development and is not yet recommended for
> production use. Until 1.0, the language, the standard library and the command line can
> change incompatibly from one 0.x release to the next.

## The Installer {#the-installer}

| System | Needs |
|---|---|
| Linux | x86_64, glibc 2.35 or later (Ubuntu 22.04, Debian 12), with the system's `libstdc++`, `libgcc_s`, `libz` and `libzstd`; to link programs, `gcc` and the development files of the C library (`sudo apt install gcc libc6-dev`) |
| macOS | Apple Silicon, macOS 13 or later; to link programs, the Command Line Tools (`xcode-select --install`) |
| Windows | x64; nothing else |

It installs Fly 0.17.0 and later. For a given version, or to leave `PATH` alone:

```sh
curl -fsSL https://flylang.org/install.sh | sh -s -- --version {{ config.extra.docs.latest }}
curl -fsSL https://flylang.org/install.sh | sh -s -- --no-modify-path
```

```powershell
& ([scriptblock]::Create((irm https://flylang.org/install.ps1))) -Version {{ config.extra.docs.latest }}
& ([scriptblock]::Create((irm https://flylang.org/install.ps1))) -NoModifyPath
```

### What it changes

```text
~/.flylang/
  versions/{{ config.extra.docs.latest }}/      the release archive, unpacked as it is
  current              a link to the version in use
  env                  the PATH line the shell profiles read (Linux, macOS)
  registry/            the local registry: releases made here, packages downloaded
```

- **Linux and macOS:** `~/.flylang/current/bin` goes on `PATH`, through one line in
  `~/.profile` and in the profiles of bash and zsh you have, and a file in the `conf.d` of fish.
  The script names every file it changed.
- **Windows:** `%USERPROFILE%\.flylang\current` goes on the `Path` of your user. The other
  entries stay as they are.
- Nothing is written elsewhere. Set `FLYLANG_HOME` to an absolute path for another directory,
  and keep it set: `fly` reads it to find the local registry.

### Upgrade and other versions

From 0.22.0 `fly` does it by itself:

```sh
fly upgrade              # install the latest release; the version before stays
fly versions             # the installed versions, and the current one
fly use 0.22.0           # switch to an installed version, without a download
fly uninstall 0.22.0     # remove one version, not the current one
fly uninstall --all      # remove Fly and its PATH entry; the local registry stays
```

Versions before 0.22.0 do not have these commands: run the install command again, with
`--version` (`-Version`) when you do not want the latest. A version already installed is not
downloaded again. The script removes Fly too, whichever version is current:

```sh
curl -fsSL https://flylang.org/install.sh | sh -s -- --uninstall
```

```powershell
& ([scriptblock]::Create((irm https://flylang.org/install.ps1))) -Uninstall
```

Up to 0.22.0 the packages were in `~/.flylang/cache`. Later versions do not read it: you can
delete that directory once you no longer use 0.22.0.

### What is checked

The script compares the archive with the `SHA256SUMS` of the release and stops when they
differ. That finds a damaged download; it does not protect from someone who can replace the
files of the release, `SHA256SUMS` included. From 0.22.0 each file of a release has an
[attestation](https://docs.github.com/en/actions/concepts/security/artifact-attestations) too: a
signature that says which repository, workflow and commit packaged it. With the
[GitHub CLI](https://cli.github.com) installed and signed in, the script verifies it and stops
when it fails; otherwise it says that only the checksum was checked.

`curl | sh` trusts flylang.org. To trust less, take the script from the release, verify it,
read it and run it:

```sh
gh release download v0.22.0 -R fly-lang/fly -p install.sh
gh attestation verify install.sh -R fly-lang/fly
sh install.sh
```

An attestation says where a file comes from, not that its source is good.

## Manual Installation {#manual}

### What's in the archive

Releases 0.14.x and later are **self-contained**. The archive has `bin/` and `lib/` at its root, with no
enclosing folder, so unpack it into a directory of its own.

| Folder | Contents |
|---|---|
| `bin/` | `fly`, `fly-lsp`, `fly-registry`, the linker (`ld.lld`) and `lldb` |
| `lib/` | the runtime, the standard library and its headers |

From 0.17.0 the compiler is a dynamic library, `fly_compiler`, which
`fly` and `fly-lsp` load at start-up, with the shared runtime `fly_runtime`. On Linux
and macOS they are in `lib/` (`fly_compiler.so`, `libfly_runtime.so`; `.dylib` on macOS).

From 0.17.0 the Windows archive has **no `bin/`**: `fly.exe`, `fly-lsp.exe`,
`fly-registry.exe`, the linker, `lldb` and every DLL they load (`fly_compiler.dll`,
`fly_runtime.dll`, `LLVM-C.dll`, `liblldb.dll`) sit at its root, next to `lib\` and
`mingw\` (the UCRT sysroot programs are linked against). The folder you unpack it into is
the one that goes on `PATH`. Windows loads a DLL from the directory of the program, and
nothing installs Fly into a shared prefix there, so a `bin\` level would add nothing.

Keep the archive's layout as it is: `fly` finds its libraries by itself (`lib/` next to
it, else next to its `bin/`), with nothing to add to `PATH` or to the loader path but
the directory of `fly`.

Download the archive [above](#download). The commands below install Fly in `~/fly` (`%USERPROFILE%\fly` on Windows). For another version, change `VERSION`.

<div class="install-os" data-os="linux">

### Linux (x86_64)

```sh
VERSION={{ config.extra.docs.latest }}
mkdir -p ~/fly
tar -xzf fly-$VERSION-linux-x86_64.tar.gz -C ~/fly
echo 'export PATH="$HOME/fly/bin:$PATH"' >> ~/.profile
export PATH="$HOME/fly/bin:$PATH"
fly --version
```

</div>
<div class="install-os" data-os="macos">

### macOS (Apple Silicon)

```sh
VERSION={{ config.extra.docs.latest }}
mkdir -p ~/fly
tar -xzf fly-$VERSION-macos-arm64.tar.gz -C ~/fly
echo 'export PATH="$HOME/fly/bin:$PATH"' >> ~/.zprofile
export PATH="$HOME/fly/bin:$PATH"
fly --version
```

</div>
<div class="install-os" data-os="windows">

### Windows (x64, PowerShell)

No Visual Studio is needed to use Fly. The commands work for both layouts: `fly.exe` in
`bin\` (releases up to 0.16.0) or at the root of the archive (from 0.17.0).

```powershell
$VERSION = "{{ config.extra.docs.latest }}"
Expand-Archive "fly-$VERSION-win-x64.zip" -DestinationPath "$HOME\fly"
$flyDir = if (Test-Path "$HOME\fly\bin\fly.exe") { "$HOME\fly\bin" } else { "$HOME\fly" }
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
[Environment]::SetEnvironmentVariable("Path", "$flyDir;$userPath", "User")
$env:Path = "$flyDir;$env:Path"
fly --version
```

</div>

### Verify the download

Every release publishes a `SHA256SUMS` file next to the archives. Download it into the same folder as the
archive, then:

```sh
sha256sum -c SHA256SUMS --ignore-missing          # Linux
shasum -a 256 -c SHA256SUMS --ignore-missing      # macOS
```

```powershell
# Windows: compare with the line in SHA256SUMS
(Get-FileHash "fly-$VERSION-win-x64.zip").Hash.ToLower()
```

From 0.22.0, its attestation says which repository, workflow and commit made it:

```sh
gh attestation verify fly-0.22.0-linux-x86_64.tar.gz -R fly-lang/fly
```

### Programs are not signed

Fly has no signature of Windows or of Apple.

- **Windows:** a file downloaded with a browser is marked as coming from the Internet, and
  SmartScreen warns about a program unpacked from it. A file downloaded by the installer does
  not get that mark. Smart App Control, where it is on, can block programs without a signature
  however they arrive. What will be signed, and by whom: [Code signing policy](/code-signing-policy/).
- **macOS:** a browser puts an archive in quarantine, and macOS then stops the programs unpacked from it. After
  checking the download, `xattr -dr com.apple.quarantine ~/fly` takes the mark away. `curl`, and so the
  installer, does not set it.
