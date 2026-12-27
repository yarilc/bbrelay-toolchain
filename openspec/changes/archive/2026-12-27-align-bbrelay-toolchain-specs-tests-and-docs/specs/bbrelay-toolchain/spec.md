## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: Registration commands
After a successful build, both scripts SHALL print the installed bbrelay version. Unless `--no-register-hint` or `-NoRegisterHint` is given, they SHALL also print the published recipe's path, the `--hull-toolchain add` command for it, and a note that `add` downloads the pinned archive from GitHub. They SHALL print nothing to register after a failure.

#### Scenario: Printed command
- **WHEN** `./build.sh` succeeds
- **THEN** it prints a `--hull-toolchain add` command that names the published recipe

#### Scenario: Build without the registration hint
- **WHEN** `./build.sh --no-register-hint` or `.\build.ps1 -NoRegisterHint` succeeds
- **THEN** it publishes the recipe and prints the installed bbrelay version, but no recipe path, `--hull-toolchain add` command or download note

### Requirement: Kit release files
The kit SHALL carry the release files that hull-core requires of every toolchain kit: `VERSION`, `CHANGELOG.md`, `release.json` listing `tests/smoke-bbrelay.sh`, `release-smoke.json`, and byte-identical copies of the shared `.github/` files at a `kit-ref-N` tag, checked by `tests/test_reference_copy.py`. `VERSION` SHALL be independent of the pinned bbrelay version, and no kit test SHALL require the two to be equal.

#### Scenario: Reference copy check
- **WHEN** `tests/test_reference_copy.py` runs
- **THEN** every file under `.github/` matches the SHA-256 recorded for the pinned `kit-ref-N` tag

#### Scenario: Kit-only release
- **WHEN** `VERSION`, the README's kit archives, `CHANGELOG.md` and `release-smoke.json` move to `0.2.1` while the recipe keeps bbrelay `0.2.0`
- **THEN** the kit unit tests and `package_kit.py --check-version` pass
