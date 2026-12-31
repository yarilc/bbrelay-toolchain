# bbrelay-toolchain Specification

## Purpose

Provides the schema 2 toolchain recipe that pins a bbrelay release and brings the `bbrelay` CLI and its bbrelay skills, the five role skills and `bbrelay-leave`, into the shared sandbox toolchain library of the Hull products, with the pin verification record, the build scripts, the session smoke test, the operator documentation and the release files every kit carries.

## Requirements

### Requirement: Recipe pins a bbrelay release
The kit SHALL commit one schema 2 recipe, `recipes/bbrelay.json`, named `bbrelay`, whose `version` is the pinned bbrelay version. Its only source SHALL be the HTTPS archive `https://github.com/yarilc/bbrelay/releases/download/v<version>/bbrelay-<version>.tar`, with its SHA-256 and `strip_components` set to `1`. The same recipe SHALL serve `x86_64` and `aarch64` sessions.

#### Scenario: Recipe fields
- **WHEN** a test inspects `recipes/bbrelay.json`
- **THEN** it has schema 2, name `bbrelay`, a version, and exactly one source: the HTTPS archive URL for that version, a SHA-256 of 64 hexadecimal digits, and `strip_components` 1

#### Scenario: URL and version disagree
- **WHEN** the recipe's `version` is `0.2.0` and its URL still names `v0.1.0`
- **THEN** the recipe test fails and names both versions

### Requirement: Recipe session settings
The recipe SHALL set:
- `path` to `["bin"]`;
- `check` to `["bbrelay", "--version"]`;
- `default` to `true`;
- `notes` naming the pinned bbrelay release;
- no `env`, `state`, `registries` or `requires`.

#### Scenario: Session with the toolchain registered
- **WHEN** a new session of any Hull wrapper starts after `add` of the installed recipe
- **THEN** `bbrelay` resolves to `/toolchains/bbrelay/bin/bbrelay`, and `bbrelay --version` prints the recipe's version

### Requirement: Pin verification record
Before the recipe pins a bbrelay release, `docs/validation.md` SHALL record the SHA-256 of the release asset as downloaded, the SHA-256 of the archive rebuilt with bbrelay's `tools/pack.py` from the tag, and the admission record of the update check. The two SHA-256 values and the recipe SHALL agree. For a bbrelay release before `1.0.0`, the admission record SHALL state that the 36-hour condition does not apply. From `1.0.0` on, every condition of the admission policy SHALL apply.

#### Scenario: First pin
- **WHEN** the recipe is written for bbrelay `0.1.0`
- **THEN** `docs/validation.md` holds the downloaded and the rebuilt SHA-256, both equal to the recipe's, and the admission record

#### Scenario: Release younger than 36 hours before 1.0.0
- **WHEN** the pin moves to a bbrelay `0.x` release published 3 hours before the update check
- **THEN** the release is admitted if every other condition holds, and the record states that the 36-hour condition does not apply before `1.0.0`

#### Scenario: Release younger than 36 hours from 1.0.0
- **WHEN** bbrelay `1.0.1` was published 3 hours before the update check
- **THEN** the pin stays on the current release, and the record states when `1.0.1` can become a candidate

### Requirement: Build installs the recipe outside the kit
`build.sh` (Linux, standalone WSL2, macOS) and `build.ps1` (Windows PowerShell 5.1 and 7) SHALL check the committed recipe and copy it unchanged to a private directory outside the kit. The default is `${XDG_CONFIG_HOME:-$HOME/.config}/bbrelay-toolchain`, mode `0700`, on Unix, and `%LOCALAPPDATA%\bbrelay-toolchain` on Windows. Neither script SHALL download anything, call Podman or change a sandbox library.

#### Scenario: Default build on Linux
- **WHEN** an operator runs `./build.sh` from a kit release extracted under `~/kits/`
- **THEN** `~/.config/bbrelay-toolchain/bbrelay.json` equals the committed recipe, the directory has mode `0700`, and no network access happens

#### Scenario: Recipe directory inside the kit
- **WHEN** an operator runs `./build.sh --recipe-dir` with a directory inside the kit
- **THEN** the script exits nonzero and writes nothing

#### Scenario: Malformed committed recipe
- **WHEN** the committed recipe's URL does not match its version
- **THEN** the script exits nonzero, names both versions, and writes nothing

### Requirement: Windows recipe is read-only
`build.ps1` SHALL leave the published recipe with the Windows read-only attribute before it reports success.

#### Scenario: Recipe after a Windows build
- **WHEN** `build.ps1` completes on Windows
- **THEN** the published recipe has the read-only attribute and `--hull-toolchain add` accepts it under default DrvFS permissions

### Requirement: Build stops for a kit outside a subdirectory
`build.sh` and `build.ps1` SHALL print a registration command that enters the kit's `tests/` directory when the kit's parent is the file system root or holds the recipe directory. When that `tests/` directory is missing, as in a release archive extracted directly in the home directory, they SHALL stop before writing any file, name the missing directory, and tell the operator to move the kit into a subdirectory such as `~/kits/` or `C:\Kits\`.

#### Scenario: Archive extracted in the home directory
- **WHEN** an operator runs `./build.sh` from `~/bbrelay-toolchain-v0.2.0`, extracted from the release archive, with the default recipe directory under `~/.config`
- **THEN** the script exits nonzero, writes no recipe, names `~/bbrelay-toolchain-v0.2.0/tests`, and tells the operator to move the kit into a subdirectory such as `~/kits/`

#### Scenario: Archive extracted in the Windows profile directory
- **WHEN** an operator runs `.\build.ps1` from a kit extracted directly in the profile directory that holds `%LOCALAPPDATA%`, with the default recipe directory
- **THEN** the script exits nonzero, creates no recipe directory, prints no registration command, and tells the operator to move the kit into a subdirectory such as `C:\Kits\`

#### Scenario: Archive extracted under a kit directory
- **WHEN** the operator extracts the same archive under `~/kits/` or `C:\Kits\` and runs the build script
- **THEN** the script writes the recipe and prints a registration command that enters the kit directory

### Requirement: Build refuses untrusted locations
Before it writes any file, `build.sh` SHALL refuse to run as root, and SHALL refuse a recipe directory with an ancestor that is not owned by the operator or `root`, or that group or others can write. On Windows, `build.ps1` SHALL refuse a kit or recipe directory that is not on a drive letter, such as a UNC path. Each refusal SHALL exit nonzero and print no registration command.

#### Scenario: Build as root
- **WHEN** `./build.sh` runs as `root`
- **THEN** it exits nonzero before writing, and tells the operator to run it as the user that registers toolchains

#### Scenario: Group-writable ancestor
- **WHEN** `./build.sh --recipe-dir` names a directory below an ancestor with mode `0775`
- **THEN** it exits nonzero, names the ancestor and `chmod 700`, and writes nothing

#### Scenario: UNC recipe directory
- **WHEN** `.\build.ps1 -RecipeDir \\server\share\recipes` runs on Windows
- **THEN** it exits nonzero, says that the directory is not on a drive letter, and writes nothing

### Requirement: Registration commands
After a successful build, both scripts SHALL print the installed bbrelay version. Unless `--no-register-hint` or `-NoRegisterHint` is given, they SHALL also print the published recipe's path, the `--hull-toolchain add` command for it, and a note that `add` downloads the pinned archive from GitHub. They SHALL print nothing to register after a failure.

#### Scenario: Printed command
- **WHEN** `./build.sh` succeeds
- **THEN** it prints a `--hull-toolchain add` command that names the published recipe

#### Scenario: Build without the registration hint
- **WHEN** `./build.sh --no-register-hint` or `.\build.ps1 -NoRegisterHint` succeeds
- **THEN** it publishes the recipe and prints the installed bbrelay version, but no recipe path, `--hull-toolchain add` command or download note

### Requirement: Recipe passes the hull recipe check
The kit tests SHALL run hull's recipe check on the committed recipe and on the recipe the build installs, using the checkout in `HULL_REFERENCE_DIR` or else the sibling `hull`. Without a checkout the tests SHALL skip with the reason. With `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1` they SHALL fail instead.

#### Scenario: Reference checkout available
- **WHEN** the tests run with a hull checkout
- **THEN** the recipe check passes on every recipe

#### Scenario: Maintainer gate without a checkout
- **WHEN** `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1` is set and no hull checkout is found
- **THEN** the recipe check tests fail, naming the missing checkout

### Requirement: Session smoke test
The kit SHALL provide `tests/smoke-bbrelay.sh` to run offline in a session with the toolchain registered. It SHALL check that `bbrelay` resolves inside `/toolchains/bbrelay/bin` and prints the recipe's version, run `bbrelay init` in a temporary workspace and check the six bbrelay skills it installs, the five role skills and `bbrelay-leave`, take a unit through all five roles on a temporary board and Git repository, and remove its temporary files.

#### Scenario: Smoke test in an offline session
- **WHEN** a developer runs `bash tests/smoke-bbrelay.sh` in an offline session with `bbrelay` registered
- **THEN** the five role skills and `bbrelay-leave` are installed, a unit goes from queued to archived, the script exits `0`, and no temporary file remains

#### Scenario: Toolchain missing
- **WHEN** the session has no `/toolchains/bbrelay`
- **THEN** the script exits nonzero, naming the toolchain and pointing to `README.md`

#### Scenario: Leave skill missing
- **WHEN** `bbrelay init` installs no `bbrelay-leave` skill, or one that differs from the toolchain's copy
- **THEN** the script exits nonzero, naming the `bbrelay-leave` file, and removes its temporary files

### Requirement: Operator documentation
`README.md` SHALL describe:
- installation from the kit's published release on every supported platform, and registration;
- the pinned bbrelay version, and where its release and README are;
- upgrade and rollback, each of which starts from a new bbrelay board, because bbrelay does not upgrade boards.

It SHALL point to the bbrelay README for setting up a group and for the commands, rather than repeat them.

#### Scenario: README names the pinned version
- **WHEN** a test compares `README.md` with `recipes/bbrelay.json`
- **THEN** the bbrelay version and release URL in the README equal the recipe's

### Requirement: README separates the kit and bbrelay versions
`README.md` SHALL name the kit's own release version in its archive names and download paths, and the pinned bbrelay version in the bbrelay release it points to. It SHALL state that the kit release version is independent of the pinned bbrelay version.

#### Scenario: README separates the kit and bbrelay versions
- **WHEN** a test checks `README.md` against `VERSION` and against `recipes/bbrelay.json`
- **THEN** the kit's archive names and download paths name `VERSION`, the bbrelay release names the recipe's version, and the README states that the two versions are independent

#### Scenario: README of a kit-only release
- **WHEN** the README's kit archives and download paths name `9.9.9` while the recipe keeps its bbrelay pin
- **THEN** the README's kit release checks pass for `9.9.9`, and its bbrelay pin checks still pass

### Requirement: Rollback builds the previous kit release
The rollback step in `README.md` SHALL tell the operator to run `./build.sh` or `.\build.ps1` again from the previous kit release directory before `--hull-toolchain add`, because every build writes the same `bbrelay.json` to the default recipe directory. It SHALL register an earlier recipe directly only when that recipe was written to another `--recipe-dir` or `-RecipeDir`, or copied.

#### Scenario: Rollback after an upgrade
- **WHEN** an operator upgraded with the default recipe directory and reads the rollback step
- **THEN** it runs the previous kit release's build script before `--hull-toolchain add`, starts from a new bbrelay board, and does not register the recipe that the upgrade's build replaced

### Requirement: Kit release files
The kit SHALL carry the release files that hull requires of every toolchain kit: `VERSION`, `CHANGELOG.md`, `release.json` listing `tests/smoke-bbrelay.sh`, `release-smoke.json`, and byte-identical copies of the shared `.github/` files at a `kit-ref-N` tag, checked by `tests/test_reference_copy.py`. `VERSION` SHALL be independent of the pinned bbrelay version, and no kit test SHALL require the two to be equal.

#### Scenario: Reference copy check
- **WHEN** `tests/test_reference_copy.py` runs
- **THEN** every file under `.github/` matches the SHA-256 recorded for the pinned `kit-ref-N` tag

#### Scenario: Kit-only release
- **WHEN** `VERSION`, the README's kit archives, `CHANGELOG.md` and `release-smoke.json` move to `0.2.1` while the recipe keeps bbrelay `0.2.0`
- **THEN** the kit unit tests and `package_kit.py --check-version` pass

### Requirement: README describes the hull machine and its recreation
The macOS and Windows sections of `README.md` SHALL ask for the `hull` Podman Machine that a wrapper's setup creates, not for a running machine, because the wrappers start and stop it. They SHALL state that after the machine is recreated `--hull-toolchain restore` downloads and verifies the pinned bbrelay archive again from the saved recipe. The prerequisites SHALL tell operators on a network that re-signs TLS to enable host CA trust in the wrapper's setup.

#### Scenario: Stopped machine
- **WHEN** an operator reads the macOS or Windows prerequisites while `hull` is stopped
- **THEN** they ask for the `hull` machine that `--hull-setup` (or `--hull-install` on Windows) creates, and for no running machine

#### Scenario: Podman Machine recreated on macOS
- **WHEN** an operator reads the macOS section after recreating the Podman Machine
- **THEN** it says that `--hull-toolchain restore` downloads and verifies the pinned bbrelay archive again from the saved recipe

#### Scenario: Podman Machine recreated on Windows
- **WHEN** an operator reads the Windows section after recreating the Podman Machine
- **THEN** it says that `--hull-toolchain restore` downloads and verifies the pinned bbrelay archive again from the saved recipe

#### Scenario: Network that re-signs TLS
- **WHEN** an operator behind a TLS-intercepting proxy reads the prerequisites
- **THEN** they name host CA trust in `--hull-setup`, or in `--hull-install` on Windows, so that `add` and `restore` can download the archive
