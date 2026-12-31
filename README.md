# bbrelay-toolchain

A toolchain kit that brings [bbrelay](https://github.com/yarilc/bbrelay)
`0.3.0` into the shared sandbox toolchain library of the seven Hull products
(see [Linux and WSL2](#linux-and-wsl2) for their names).

## What a session gets

The kit carries one architecture-independent schema 2 recipe,
`recipes/bbrelay.json`, and no bbrelay sources or archive. Its only source is
the published bbrelay release archive:

- release: https://github.com/yarilc/bbrelay/releases/tag/v0.3.0
- archive: https://github.com/yarilc/bbrelay/releases/download/v0.3.0/bbrelay-0.3.0.tar
- SHA-256: `4559ff07e5073ee6a893a3d2736d50eccb12c695e1646b85aede8e892d353584`

The recipe is a default toolchain with `"path": ["bin"]`: in a new session of
any Hull wrapper, `bbrelay` resolves to `/toolchains/bbrelay/bin/bbrelay` and
`bbrelay --version` prints `bbrelay 0.3.0`. It declares no environment
variables, state paths, registries or required toolchains.

The toolchain gives a session the `bbrelay` CLI and its six bbrelay skills,
the five role skills and `bbrelay-leave`. Setting up a group, starting
sessions and using the commands are documented in the
[bbrelay README](https://github.com/yarilc/bbrelay#readme); this README covers
only building and registering the toolchain.

## Operators

Every Hull product shares one toolchain library. The extracted toolchains live
on the host on Linux and standalone WSL2, and inside the `hull` Podman Machine
on macOS and Windows; there, the wrappers keep each registered recipe on the
host under `~/.config/hull/shared/toolchains/` or
`%USERPROFILE%\.config\hull\shared\toolchains\`, for `--hull-toolchain restore`.
`build.sh` (Linux, standalone WSL2 and macOS) and `build.ps1` (Windows
PowerShell 5.1 and PowerShell 7) check the committed recipe and copy it
unchanged to a private directory outside the kit. They download nothing, pack
nothing, never call Podman and never change the toolchain library: they print
the command that registers the recipe.

Prerequisites:
- a Hull wrapper with `--hull-toolchain` support;
- Python 3.9 or later on the host, including Windows, where `build.ps1` finds
  it as `py -3` or `python`;
- HTTPS access to `github.com` when `--hull-toolchain add` or
  `--hull-toolchain restore` downloads the pinned bbrelay archive. On a
  network that re-signs TLS, enable host CA trust in the wrapper's
  `--hull-setup`, or `--hull-install` on Windows, so that `add` and `restore`
  can verify the download.

Keep the kit and the recipe directory outside every sandbox workspace, and do
not run `add` from your home directory: `--hull-toolchain add` refuses files
inside the directory it runs from. Run the commands as the build prints them.

### Releases

Install the kit from its [GitHub Releases](https://github.com/yarilc/bbrelay-toolchain/releases),
not from a clone: `main` can hold changes that no release has smoke-tested
yet. Each release publishes `bbrelay-toolchain-v0.3.0.tar.gz` and
`bbrelay-toolchain-v0.3.0.zip`, with `SHA256SUMS` and a build provenance
attestation for each archive. The archive holds the operator files; tests,
planning files and CI configuration stay in the repository.

The kit has its own release version, independent of the bbrelay version that
the recipe pins: a kit release can change the kit alone and keep the same
bbrelay pin. The archive names and paths below carry the kit version, and
"What a session gets" names the pinned bbrelay release.

Before you run the archive's files, verify both:
- **Checksum:** detects a damaged or incomplete download.
- **Attestation:** `gh attestation verify` checks, with the
  [GitHub CLI](https://cli.github.com/), that the archive was built by this
  repository's release workflow. The checksum alone still detects a damaged
  download, but does not prove where the archive came from.

Each archive extracts into its own versioned directory, such as
`bbrelay-toolchain-v0.3.0/`. Extract it under a kit directory such as
`~/kits/` or `C:\Kits\`, never directly in your home directory: the build
scripts stop there and ask you to move the kit into a subdirectory.

### Linux and WSL2

Use this on a native Linux host (`x86_64` or `aarch64`) or in a standalone
WSL2 distribution that runs its own rootless Podman and Linux wrapper. On
standalone WSL2, keep the kit and recipe directory on the WSL2 file system
(`~/...`), not under `/mnt/c`.

#### Install from a release

Download the release into `~/kits`, verify it and extract it:

```bash
mkdir -p ~/kits && cd ~/kits
curl -fLO https://github.com/yarilc/bbrelay-toolchain/releases/download/v0.3.0/bbrelay-toolchain-v0.3.0.tar.gz
curl -fLO https://github.com/yarilc/bbrelay-toolchain/releases/download/v0.3.0/SHA256SUMS
grep ' bbrelay-toolchain-v0.3.0.tar.gz$' SHA256SUMS | sha256sum -c -
gh attestation verify bbrelay-toolchain-v0.3.0.tar.gz --repo yarilc/bbrelay-toolchain \
  --signer-workflow yarilc/bbrelay-toolchain/.github/workflows/release.yml
tar -xzf bbrelay-toolchain-v0.3.0.tar.gz
```

Then build from the extracted directory:

```bash
cd ~/kits/bbrelay-toolchain-v0.3.0
./build.sh
```

Options of `build.sh`:
- `--recipe-dir DIR`: install into another private directory outside the kit
  (default: `${XDG_CONFIG_HOME:-$HOME/.config}/bbrelay-toolchain`, created with
  mode `0700`). Every ancestor must belong to you or `root` and must not be
  writable by group or others;
- `--no-register-hint`: omit the installed path and registration command.

The script refuses to run as root. With the kit in
`~/kits/bbrelay-toolchain-v0.3.0`, it writes
`~/.config/bbrelay-toolchain/bbrelay.json` and prints the registration
command, for example:

```bash
cd /home/me/kits/bbrelay-toolchain-v0.3.0 && hull-core --hull-toolchain add /home/me/.config/bbrelay-toolchain/bbrelay.json
```

Any of the seven Hull products (`hull-core`, `hull-amber`, `hull-cobalt`,
`hull-jade`, `hull-opal`, `hull-quartz` or `hull-slate`) works in place of
`hull-core`. After registration, start a new session; `--hull-toolchain add`
downloads the pinned bbrelay archive from GitHub and verifies its SHA-256
before extracting it.

### macOS (Apple Silicon Podman Machine)

#### Install from a release

From a native macOS terminal, with the `hull` Podman Machine that a wrapper's
`--hull-setup` creates (it may be stopped: the wrappers start and stop it),
download the release into `~/kits`, verify it and extract it (macOS uses
`shasum -a 256` for the checksum):

```bash
mkdir -p ~/kits && cd ~/kits
curl -fLO https://github.com/yarilc/bbrelay-toolchain/releases/download/v0.3.0/bbrelay-toolchain-v0.3.0.tar.gz
curl -fLO https://github.com/yarilc/bbrelay-toolchain/releases/download/v0.3.0/SHA256SUMS
grep ' bbrelay-toolchain-v0.3.0.tar.gz$' SHA256SUMS | shasum -a 256 -c -
gh attestation verify bbrelay-toolchain-v0.3.0.tar.gz --repo yarilc/bbrelay-toolchain \
  --signer-workflow yarilc/bbrelay-toolchain/.github/workflows/release.yml
tar -xzf bbrelay-toolchain-v0.3.0.tar.gz
```

Then build from the extracted directory:

```bash
cd ~/kits/bbrelay-toolchain-v0.3.0
./build.sh
```

Keep the kit and the recipe directory under your home directory, which the
Podman Machine shares at the same path, so `add` can read the recipe. Run the
printed command from the macOS terminal.

If you recreate the Podman Machine, accept the restore that `--hull-setup`
offers, or run `hull-core --hull-toolchain restore`: it downloads and verifies
the pinned bbrelay archive again from the saved recipe.

### Windows (Podman Machine)

Prerequisites: `podman.exe` with WSL, and the `hull` Podman Machine that a
wrapper's `--hull-install` or `--hull-setup` creates (it may be stopped);
Windows PowerShell 5.1 or PowerShell 7 allowing local scripts (for
example `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`); Python 3.9 or
later from python.org, found as `py -3` or `python`; and the kit and recipe
directory on a local drive letter (`C:\...`; UNC paths are refused).

#### Install from a release

From PowerShell, download the release into `C:\Kits`, compare the archive with
its `SHA256SUMS` line, verify its attestation and extract it:

```powershell
New-Item -ItemType Directory -Force -Path C:\Kits | Out-Null
Set-Location -LiteralPath C:\Kits
Invoke-WebRequest -UseBasicParsing -OutFile bbrelay-toolchain-v0.3.0.zip -Uri https://github.com/yarilc/bbrelay-toolchain/releases/download/v0.3.0/bbrelay-toolchain-v0.3.0.zip
Invoke-WebRequest -UseBasicParsing -OutFile SHA256SUMS -Uri https://github.com/yarilc/bbrelay-toolchain/releases/download/v0.3.0/SHA256SUMS
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath bbrelay-toolchain-v0.3.0.zip).Hash.ToLowerInvariant()
if (-not (Get-Content -LiteralPath SHA256SUMS | Where-Object { $_ -eq "$hash  bbrelay-toolchain-v0.3.0.zip" })) { throw 'bbrelay-toolchain-v0.3.0.zip does not match SHA256SUMS' }
gh attestation verify bbrelay-toolchain-v0.3.0.zip --repo yarilc/bbrelay-toolchain --signer-workflow yarilc/bbrelay-toolchain/.github/workflows/release.yml
Expand-Archive -LiteralPath bbrelay-toolchain-v0.3.0.zip -DestinationPath C:\Kits
```

If you downloaded the archive with a browser instead, Windows marks the
extracted scripts as downloaded from the internet and `RemoteSigned` refuses to
run them. After verifying the archive, unblock them once:

```powershell
Get-ChildItem -LiteralPath C:\Kits\bbrelay-toolchain-v0.3.0 -Recurse | Unblock-File
```

Then build from the extracted directory:

```powershell
Set-Location -LiteralPath C:\Kits\bbrelay-toolchain-v0.3.0
.\build.ps1
```

Parameters of `build.ps1`: `-RecipeDir` (default
`%LOCALAPPDATA%\bbrelay-toolchain`) and `-NoRegisterHint`, with the same
meaning as for `build.sh`. The recipe is copied unchanged and published in
UTF-8 without BOM, LF line endings, and with the Windows read-only attribute,
so Hull accepts the generated `%LOCALAPPDATA%\bbrelay-toolchain\bbrelay.json`.
A rebuild replaces an existing read-only recipe atomically and leaves the new
recipe read-only; if replacement fails, the original recipe and its attribute
are restored and no command is printed. `-NoRegisterHint` also publishes a
read-only recipe. The script prints PowerShell commands, for example:

```powershell
Set-Location -LiteralPath 'C:\Kits\bbrelay-toolchain-v0.3.0'
hull-core --hull-toolchain add 'C:\Users\me\AppData\Local\bbrelay-toolchain\bbrelay.json'
```

If you recreate the Podman Machine, accept the restore that `--hull-setup`
offers, or run `hull-core --hull-toolchain restore`: it downloads and verifies
the pinned bbrelay archive again from the saved recipe.

### Managing the toolchain

```bash
hull-core --hull-toolchain list
hull-core --hull-toolchain verify bbrelay
hull-core --hull-toolchain remove bbrelay
```

Inside a new session, `bbrelay --version` prints `bbrelay 0.3.0` offline. For
setting up a group, the bbrelay skills and the commands, follow the
[bbrelay README](https://github.com/yarilc/bbrelay#readme).

## Upgrading and rolling back

- **Upgrade:** install the new kit release next to the current one, for
  example under `~/kits/bbrelay-toolchain-vX.Y.Z/` or
  `C:\Kits\bbrelay-toolchain-vX.Y.Z\`, run its `./build.sh` or `.\build.ps1`,
  then run the printed `--hull-toolchain add` command. Run `add` **between
  units, with no assignment open**. Running sessions receive the new CLI
  live; their next `bbrelay` command refuses the old board, because bbrelay
  boards are transient and are never upgraded. Remove `.bbrelay/` and run
  `bbrelay init`; the sessions join the new board again, and the coordinator
  queues the open units again. Keep the previous kit directory until you no
  longer need to roll back: rolling back builds from it.
- **Roll back:** run `./build.sh` or `.\build.ps1` again from the previous
  kit release directory, then run the `--hull-toolchain add` command it
  prints. Every kit release writes `bbrelay.json` to the same default recipe
  directory, so the upgrade's build replaced the previous recipe there.
  Register an earlier recipe directly only if its build wrote it to another
  directory with `--recipe-dir` or `-RecipeDir`, or you kept a copy of it.
  Run `add` **between units, with no assignment open**. Running sessions
  receive the previous CLI live; their next `bbrelay` command refuses the
  current board. Remove `.bbrelay/` and run `bbrelay init`; the sessions join
  the new board again, and the coordinator queues the open units again.

The bbrelay README's upgrade section has the operator steps; this kit only
changes which bbrelay version the toolchain provides.

## Maintainers: working from a clone

Kit maintainers work from a clone of `main`:

```bash
git clone https://github.com/yarilc/bbrelay-toolchain.git ~/kits/bbrelay-toolchain
cd ~/kits/bbrelay-toolchain
```

Update the clone with `git pull` and use `./build.sh` or `.\build.ps1` as an
operator does. The full unit suite runs with a hull checkout:

```bash
BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1 HULL_REFERENCE_DIR=/path/to/hull \
    python3 -m unittest discover -s tests -v
```

Set `BBRELAY_TOOLCHAIN_TEST_TMPDIR`, or else `HULL_TEST_TMPDIR`, to a private
`0700` directory on a file system that allows executables if the default
temporary directory does not. The recipe check skips without a hull checkout,
or fails under the gate above. In a registered offline session, run
`bash tests/smoke-bbrelay.sh` to check the resolved CLI, its version, `init`
and its six bbrelay skills, and a unit through all five roles.
PowerShell tests run with `tests\build_ps1_tests.ps1` on Windows PowerShell
5.1 or PowerShell 7. Release packaging runs
`.github/scripts/package_kit.py --check-version` and the unit tests before a
tag; a release needs the smoke record in `release-smoke.json`.

## License

MIT. See `LICENSE`.
