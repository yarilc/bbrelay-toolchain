#!/usr/bin/env bash
# Install the kit's sandbox bbrelay toolchain recipe, bbrelay.json, outside
# the kit (README.md, Operators).
#
# Usage: ./build.sh [OPTIONS]
#
#   --recipe-dir DIR      where to copy the recipe
#                         (default: ${XDG_CONFIG_HOME:-$HOME/.config}/bbrelay-toolchain)
#   --no-register-hint    omit installed paths and registration commands
#   -h, --help            show this help text
#
# Nothing is built: the recipe pins one bbrelay release archive by HTTPS URL
# and SHA-256, and --hull-toolchain add downloads, verifies and extracts it on
# demand. The script checks the committed recipe and copies it unchanged to a
# private directory outside the kit; it downloads nothing, packs nothing, never
# calls Podman and never changes the sandbox toolchain library. It prints the
# command that registers the recipe.
set -Eeuo pipefail

WRAPPERS='hull-core, hull-amber, hull-cobalt, hull-jade, hull-opal, hull-quartz or hull-slate'

die() { printf 'build.sh: %s\n' "$*" >&2; exit 1; }

usage() {
    sed -n '2,/^[^#]/s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"
}

kit=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
default_config_root=${XDG_CONFIG_HOME:-${HOME:+$HOME/.config}}
recipe_dir=${default_config_root:+$default_config_root/bbrelay-toolchain}
register_hint=true

while (($#)); do
    case "$1" in
        --recipe-dir) (($# >= 2)) || die '--recipe-dir needs a directory'; recipe_dir=$2; shift 2 ;;
        --no-register-hint) register_hint=false; shift ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown argument: $1 (see ./build.sh --help)" ;;
    esac
done

[[ -n "$recipe_dir" ]] || die 'cannot determine default recipe directory (HOME and XDG_CONFIG_HOME are unset); pass --recipe-dir DIR'

if [[ "$(id -u)" == 0 ]]; then
    die 'run build.sh as your own user, the one that registers sandbox toolchains: root writes files to its own configuration directory'
fi

command -v python3 >/dev/null || die 'python3 is not installed; the sandbox wrappers need it on this host too'

python3 -I - \
    "$kit" \
    "$recipe_dir" \
    "$register_hint" \
    "$WRAPPERS" <<'PY'
import json
import os
from pathlib import Path
import re
import shlex
import stat
import sys
import tempfile

kit_arg, recipe_dir_arg, register_hint_arg, wrappers = sys.argv[1:]
register_hint = register_hint_arg == 'true'

TOOL = 'bbrelay'
RECIPE_NAME = 'bbrelay.json'
VERSION_RE = re.compile(r'[A-Za-z0-9][A-Za-z0-9._+-]{0,63}')
SHA256_RE = re.compile(r'[0-9a-f]{64}')
URL_TEMPLATE = 'https://github.com/yarilc/bbrelay/releases/download/v{version}/bbrelay-{version}.tar'
URL_VERSION_RE = re.compile(r'/releases/download/v([^/]+)/bbrelay-([^/]+)\.tar$')


def die(message):
    print(f'build.sh: {message}', file=sys.stderr)
    sys.exit(1)


def is_same_or_inside(path, root):
    return path == root or root in path.parents


def check_trusted_dir(target):
    """Mirror hull-core/setup/common.py:trusted() before creating or writing files."""
    uid = os.getuid()
    resolved = target.resolve(strict=False)
    for candidate in (target, *target.parents, resolved, *resolved.parents):
        if os.path.lexists(candidate):
            linfo = os.lstat(candidate)
            if stat.S_ISLNK(linfo.st_mode):
                if linfo.st_uid not in (0, uid):
                    die(f'unsafe symlink in recipe directory path: {candidate}')
                if not candidate.exists():
                    die(f'broken symlink in recipe directory path: {candidate}')
            info = os.stat(candidate)
            if candidate == target or candidate == resolved:
                if stat.S_ISLNK(linfo.st_mode):
                    die(f'recipe directory {target} must not be a symlink; choose a real private directory')
                if not stat.S_ISDIR(info.st_mode):
                    die(f'recipe directory {target} exists and is not a directory')
                if info.st_uid != uid:
                    die(f'recipe directory {target} is not owned by your user; choose another --recipe-dir')
            elif info.st_uid not in (0, uid):
                die(f'unsafe ancestor directory {candidate}: not owned by your user or root; choose another --recipe-dir')
            if info.st_mode & 0o022:
                die(f'unsafe directory permissions on {candidate} ({oct(stat.S_IMODE(info.st_mode))}): '
                    'sandbox --hull-toolchain requires ancestors not writable by group or others '
                    f'(fix with chmod 700 {shlex.quote(str(candidate))} or pass --recipe-dir)')


def write_atomic(directory, filename, data):
    fd, tmp_path = tempfile.mkstemp(prefix=f'.{filename}.', dir=str(directory))
    try:
        with os.fdopen(fd, 'wb') as handle:
            handle.write(data)
        os.chmod(tmp_path, 0o644)
        os.replace(tmp_path, str(directory / filename))
    except BaseException:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise


def validate_recipe(recipe_obj, source_recipe):
    if not isinstance(recipe_obj, dict):
        die(f'{source_recipe} must contain a JSON object')
    if recipe_obj.get('schema') != 2:
        die(f'{source_recipe} must be a schema 2 recipe')
    if recipe_obj.get('name') != TOOL:
        die(f'{source_recipe} does not name the toolchain {TOOL}')
    version = recipe_obj.get('version')
    if not isinstance(version, str) or not VERSION_RE.fullmatch(version):
        die(f'{source_recipe} has no usable version: {version!r}')
    sources = recipe_obj.get('sources')
    if not isinstance(sources, list) or len(sources) != 1 or not isinstance(sources[0], dict):
        die(f'{source_recipe} must name exactly one source')
    source = sources[0]
    url = source.get('url')
    expected_url = URL_TEMPLATE.format(version=version)
    if not isinstance(url, str) or url != expected_url:
        match = URL_VERSION_RE.search(url) if isinstance(url, str) else None
        if match:
            url_version = match.group(1) if match.group(1) != version else match.group(2)
            if url_version != version:
                die(f'{source_recipe} version {version} does not match URL version {url_version} in {url}')
        die(f'{source_recipe} URL for version {version} must be {expected_url}; got {url!r}')
    sha256 = source.get('sha256')
    if not isinstance(sha256, str) or not SHA256_RE.fullmatch(sha256):
        die(f'{source_recipe} SHA-256 must be 64 lowercase hexadecimal digits')
    return version


kit = Path(kit_arg).resolve(strict=True)
if not recipe_dir_arg.startswith('/'):
    recipe_dir_abs = Path(os.path.abspath(recipe_dir_arg))
else:
    recipe_dir_abs = Path(os.path.normpath(recipe_dir_arg))
recipe_dir_resolved = recipe_dir_abs.resolve(strict=False)

if is_same_or_inside(recipe_dir_abs, kit) or is_same_or_inside(recipe_dir_resolved, kit):
    die(f'the recipe directory {recipe_dir_abs} is inside the kit; the sandbox refuses recipes inside '
        "a session's writable mounts, so choose a directory outside it (--recipe-dir)")

source_recipe = kit / 'recipes' / RECIPE_NAME
try:
    recipe_bytes = source_recipe.read_bytes()
    recipe_obj = json.loads(recipe_bytes.decode('utf-8'))
except (OSError, UnicodeDecodeError, ValueError) as error:
    die(f'cannot read {source_recipe}: {error}')
version = validate_recipe(recipe_obj, source_recipe)

check_trusted_dir(recipe_dir_abs)

register_dir = kit
kit_parent = kit.parent
if kit_parent == Path('/') or is_same_or_inside(recipe_dir_abs, kit_parent) or is_same_or_inside(recipe_dir_resolved, kit_parent):
    register_dir = kit / 'tests'
    if not register_dir.is_dir():
        die(f'the kit has no tests directory ({register_dir}); move the kit into a subdirectory such as ~/kits/ and run the build again')

# Create missing directories privately (0700) so --hull-toolchain add trusts them.
old_umask = os.umask(0o077)
try:
    recipe_dir_abs.mkdir(mode=0o700, parents=True, exist_ok=True)
    os.chmod(recipe_dir_abs, 0o700)
finally:
    os.umask(old_umask)

write_atomic(recipe_dir_abs, RECIPE_NAME, recipe_bytes)
recipe_path = recipe_dir_abs / RECIPE_NAME

print(f'\nInstalled the bbrelay toolchain recipe (bbrelay {version}).')
if register_hint:
    print(f'Recipe: {recipe_path}')
    print(f'\nRegister the toolchain with any sandbox wrapper ({wrappers}), for example:\n')
    print(f'  cd {shlex.quote(str(register_dir))} && hull-core --hull-toolchain add {shlex.quote(str(recipe_path))}')
    print('\n`--hull-toolchain add` downloads the pinned archive from GitHub; this build installed only the recipe.')
    print('Run the command as printed, not from ~: the wrappers refuse files inside the directory they run from.')
PY
