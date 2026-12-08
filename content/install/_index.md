+++
title = "Install"
template = "install.html"
sort_by = "weight"
+++

## Installation Notes

> **Status: pre-1.0.** Fly is under active development and is not yet recommended for
> production use. Until 1.0, the language, the standard library and the command line can
> change incompatibly from one 0.x release to the next.

### What's in the archive

Releases 0.14.x and later are **self-contained**. The archive has `bin/` and `lib/` at its root, with no
enclosing folder, so unpack it into a directory of its own.

| Folder | Contents |
|---|---|
| `bin/` | `fly`, `fly-lsp`, `fly-registry`, the linker (`ld.lld`) and `lldb` |
| `lib/` | the runtime, the standard library and its headers |

Built from `release/0.17.X`, the compiler is a dynamic library, `fly_compiler`, which
`fly` and `fly-lsp` load at start-up, with the shared runtime `fly_runtime`. On Linux
and macOS they are in `lib/` (`fly_compiler.so`, `libfly_runtime.so`; `.dylib` on macOS).

Built from `release/0.17.X`, the Windows archive has **no `bin/`**: `fly.exe`, `fly-lsp.exe`,
`fly-registry.exe`, the linker, `lldb` and every DLL they load (`fly_compiler.dll`,
`fly_runtime.dll`, `LLVM-C.dll`, `liblldb.dll`) sit at its root, next to `lib\` and
`mingw\` (the UCRT sysroot programs are linked against). The folder you unpack it into is
the one that goes on `PATH`. Windows loads a DLL from the directory of the program, and
nothing installs Fly into a shared prefix there, so a `bin\` level would add nothing.

Keep the archive's layout as it is: `fly` finds its libraries by itself (`lib/` next to
it, else next to its `bin/`), with nothing to add to `PATH` or to the loader path but
the directory of `fly`.

The commands below install Fly in `~/fly` (`%USERPROFILE%\fly` on Windows). For another version, change `VERSION`.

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
`bin\` (releases up to 0.16.0) or at the root of the archive (built from `release/0.17.X`).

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
