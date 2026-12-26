<#
.SYNOPSIS
Installs the kit's sandbox bbrelay toolchain recipe, bbrelay.json, outside the
kit (README.md, Operators: Windows (Podman Machine)).

.DESCRIPTION
Nothing is built: the recipe pins one bbrelay release archive by HTTPS URL and
SHA-256, and --hull-toolchain add downloads, verifies and extracts it on
demand. The script checks the committed recipe with the host's Python 3, found
as "py -3" or "python", copies it unchanged to a private directory outside the
kit and publishes it with the Windows read-only attribute. It downloads
nothing, packs nothing, never calls Podman and never changes the sandbox
toolchain library. The sandbox reaches Windows files through drive letters
only (C:\ is /mnt/c), so the kit and the recipe directory must be on a local
drive letter. The script prints the command that registers the recipe.

.PARAMETER RecipeDir
Where to copy the recipe (default: %LOCALAPPDATA%\bbrelay-toolchain).

.PARAMETER NoRegisterHint
Omit installed paths and registration commands from the output.
#>
[CmdletBinding()]
param(
    [string]$RecipeDir = '',
    [switch]$NoRegisterHint
)

Set-StrictMode -Version 3
$ErrorActionPreference = 'Stop'

$Tool = 'bbrelay'
$RecipeFileName = $Tool + '.json'
$Wrappers = 'hull-core, hull-amber, hull-cobalt, hull-jade, hull-opal, hull-quartz or hull-slate'
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$OnWindows = ([IO.Path]::DirectorySeparatorChar -eq '\')

function Exit-Build([string]$Message) {
    [Console]::Error.WriteLine('build.ps1: ' + $Message)
    exit 1
}

function Get-FullPath([string]$Path) {
    return [IO.Path]::GetFullPath($Path).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
}

function Resolve-UserPath([string]$Path) {
    return Get-FullPath ($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path))
}

function Test-Inside([string]$Path, [string]$Directory) {
    $comparison = [StringComparison]::OrdinalIgnoreCase
    if ([IO.Path]::DirectorySeparatorChar -eq '/') { $comparison = [StringComparison]::Ordinal }
    if ([string]::Equals($Path, $Directory, $comparison)) { return $true }
    foreach ($separator in @([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)) {
        if ($Path.StartsWith($Directory + $separator, $comparison)) { return $true }
    }
    return $false
}

function Test-SandboxPath([string]$Path) {
    # Whether the sandbox's Windows entry can translate the full path: a drive
    # letter (C:\Kits is /mnt/c/Kits), or an absolute POSIX path, as PowerShell
    # 7 gives on Linux. \\server\share and \\?\C:\ are not translated.
    return ($Path -match '^[A-Za-z]:(?:[\\/]|\z)') -or ($Path -match '^/(?!/)')
}

function Find-Python {
    # "py -3" first (the Python launcher), then "python". Each candidate must
    # run and be Python 3.9 or later: the Microsoft Store alias for python
    # only prints a hint and fails.
    $probe = 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)'
    foreach ($candidate in @(@('py', '-3'), @('python'))) {
        $command = Get-Command $candidate[0] -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($null -eq $command) { continue }
        [string[]]$prefix = @($candidate | Select-Object -Skip 1)
        try {
            & $command.Source @prefix -c $probe 2>$null | Out-Null
            $status = $LASTEXITCODE
        } catch {
            $status = 1
        }
        if ($status -eq 0) {
            return [pscustomobject]@{ Path = $command.Source; Prefix = $prefix }
        }
    }
    return $null
}

function Write-RecipeFile([string]$Directory, [string]$FileName, [byte[]]$Bytes) {
    $target = Join-Path $Directory $FileName
    $staged = Join-Path $Directory ('.' + $FileName + '.' + [Guid]::NewGuid().ToString('N') + '.tmp')
    # On Windows a recipe is published with the read-only attribute: the sandbox
    # sees DrvFS files without it as group- and world-writable and refuses them.
    $protect = $OnWindows
    $clearedReadOnly = $false
    try {
        [IO.File]::WriteAllBytes($staged, $Bytes)
        if ([IO.File]::Exists($target)) {
            if ($protect -and (([IO.File]::GetAttributes($target) -band [IO.FileAttributes]::ReadOnly) -ne 0)) {
                # File.Replace cannot overwrite a read-only destination; clear it only
                # for the publication step and restore it below if replacement fails.
                [IO.File]::SetAttributes($target,
                    [IO.FileAttributes]([IO.File]::GetAttributes($target) -band (-bnot [IO.FileAttributes]::ReadOnly)))
                $clearedReadOnly = $true
            }
            # [NullString]::Value: a plain $null would reach .NET as an empty backup path.
            [IO.File]::Replace($staged, $target, [NullString]::Value)
        } else {
            [IO.File]::Move($staged, $target)
        }
        if ($protect) {
            [IO.File]::SetAttributes($target,
                [IO.FileAttributes]([IO.File]::GetAttributes($target) -bor [IO.FileAttributes]::ReadOnly))
        }
    } catch {
        $reason = $_.Exception.Message
        if ($clearedReadOnly -and [IO.File]::Exists($target)) {
            try {
                [IO.File]::SetAttributes($target,
                    [IO.FileAttributes]([IO.File]::GetAttributes($target) -bor [IO.FileAttributes]::ReadOnly))
            } catch {
                $reason += '; could not restore the read-only attribute on ' + $target + ': ' + $_.Exception.Message
            }
        }
        Remove-Item -LiteralPath $staged -Force -ErrorAction SilentlyContinue
        Exit-Build ('cannot write ' + $target + ': ' + $reason)
    }
    return $target
}

$RecipeValidator = @'
import json
import re
import sys
from pathlib import Path

TOOL = 'bbrelay'
VERSION_RE = re.compile(r'[A-Za-z0-9][A-Za-z0-9._+-]{0,63}')
SHA256_RE = re.compile(r'[0-9a-f]{64}')
URL_TEMPLATE = 'https://github.com/yarilc/bbrelay/releases/download/v{version}/bbrelay-{version}.tar'
URL_VERSION_RE = re.compile(r'/releases/download/v([^/]+)/bbrelay-([^/]+)\.tar$')


def fail(message):
    print(message)
    sys.exit(1)


source_recipe = Path(sys.argv[1])
try:
    recipe_bytes = source_recipe.read_bytes()
    recipe_obj = json.loads(recipe_bytes.decode('utf-8'))
except (OSError, UnicodeDecodeError, ValueError) as error:
    fail(f'cannot read {source_recipe}: {error}')
if not isinstance(recipe_obj, dict):
    fail(f'{source_recipe} must contain a JSON object')
if recipe_obj.get('schema') != 2:
    fail(f'{source_recipe} must be a schema 2 recipe')
if recipe_obj.get('name') != TOOL:
    fail(f'{source_recipe} does not name the toolchain {TOOL}')
version = recipe_obj.get('version')
if not isinstance(version, str) or not VERSION_RE.fullmatch(version):
    fail(f'{source_recipe} has no usable version: {version!r}')
sources = recipe_obj.get('sources')
if not isinstance(sources, list) or len(sources) != 1 or not isinstance(sources[0], dict):
    fail(f'{source_recipe} must name exactly one source')
source = sources[0]
url = source.get('url')
expected_url = URL_TEMPLATE.format(version=version)
if not isinstance(url, str) or url != expected_url:
    match = URL_VERSION_RE.search(url) if isinstance(url, str) else None
    if match:
        url_version = match.group(1) if match.group(1) != version else match.group(2)
        if url_version != version:
            fail(f'{source_recipe} version {version} does not match URL version {url_version} in {url}')
    fail(f'{source_recipe} URL for version {version} must be {expected_url}; got {url!r}')
sha256 = source.get('sha256')
if not isinstance(sha256, str) or not SHA256_RE.fullmatch(sha256):
    fail(f'{source_recipe} SHA-256 must be 64 lowercase hexadecimal digits')
print(version)
'@

$kit = Get-FullPath $PSScriptRoot
if (-not (Test-SandboxPath $kit)) {
    Exit-Build ('the kit ' + $kit + ' is not on a drive letter; the sandbox reaches Windows files only through ' +
        'drive letters, so copy the kit to a local drive')
}

# Validate every input before creating or writing anything.
if (-not $RecipeDir) {
    if (-not $env:LOCALAPPDATA) { Exit-Build 'LOCALAPPDATA is not set; pass -RecipeDir' }
    $RecipeDir = Join-Path $env:LOCALAPPDATA 'bbrelay-toolchain'
}
try {
    $RecipeDir = Resolve-UserPath $RecipeDir
} catch {
    Exit-Build ('cannot use the recipe directory ' + $RecipeDir + ': ' + $_.Exception.Message +
        '; choose a directory on a local drive (-RecipeDir)')
}
if (Test-Inside $RecipeDir $kit) {
    Exit-Build ('the recipe directory ' + $RecipeDir + ' is inside the kit; the sandbox refuses recipes inside a ' +
        "session's writable mounts, so choose a directory outside it (-RecipeDir)")
}
if (-not (Test-SandboxPath $RecipeDir)) {
    Exit-Build ('the recipe directory ' + $RecipeDir + ' is not on a drive letter; the sandbox reaches Windows ' +
        'files only through drive letters, so choose a directory on a local drive (-RecipeDir)')
}

$sourceRecipe = Join-Path (Join-Path $kit 'recipes') $RecipeFileName
try {
    $recipeBytes = [IO.File]::ReadAllBytes($sourceRecipe)
} catch {
    Exit-Build ('cannot read ' + $sourceRecipe + ': ' + $_.Exception.Message)
}

$python = Find-Python
if ($null -eq $python) {
    Exit-Build ('Python 3.9 or later is required to check the committed recipe, but neither "py -3" nor "python" ' +
        'runs it; install Python 3 from python.org (with the py launcher) and run build.ps1 again')
}

$validatorEncoded = [Convert]::ToBase64String($Utf8NoBom.GetBytes($RecipeValidator))
$validatorBootstrap = "import base64;exec(compile(base64.b64decode('" + $validatorEncoded + "'), '<recipe-check>', 'exec'))"
[string[]]$pythonArgs = @($python.Prefix) + @('-I', '-c', $validatorBootstrap, $sourceRecipe)
$validationOutput = @(& $python.Path @pythonArgs)
$validationStatus = $LASTEXITCODE
if ($validationStatus -ne 0) {
    $detail = (@($validationOutput | ForEach-Object { [string]$_ }) -join ' ').Trim()
    if (-not $detail) { $detail = 'the Python recipe check failed' }
    Exit-Build $detail
}
$recipeVersion = (@($validationOutput | ForEach-Object { [string]$_ }) -join "`n").Trim()
if (-not $recipeVersion) {
    Exit-Build 'the Python recipe check returned no version'
}

# Compute the registration directory before writing.
$recipePath = Join-Path $RecipeDir $RecipeFileName
$registerDir = $kit
$kitParent = [IO.Path]::GetDirectoryName($kit)
if ($kitParent) { $kitParent = Get-FullPath $kitParent }
if (-not $kitParent -or (Test-Inside $recipePath $kitParent)) {
    $registerDir = Join-Path $kit 'tests'
    if (-not (Test-Path -LiteralPath $registerDir -PathType Container)) {
        Exit-Build ('the kit has no tests directory (' + $registerDir + '); move the kit into a subdirectory such as C:\Kits\ and run the build again')
    }
}

try {
    [void][IO.Directory]::CreateDirectory($RecipeDir)
} catch {
    Exit-Build ('cannot create ' + $RecipeDir + ': ' + $_.Exception.Message)
}

$installedRecipe = Write-RecipeFile $RecipeDir $RecipeFileName $recipeBytes

Write-Output ''
Write-Output ('Installed the bbrelay toolchain recipe (bbrelay ' + $recipeVersion + ').')
if (-not $NoRegisterHint.IsPresent) {
    Write-Output ('Recipe: ' + $installedRecipe)
    Write-Output ''
    Write-Output ('Register the toolchain from PowerShell with any sandbox wrapper (' + $Wrappers + '), for example:')
    Write-Output ''
    Write-Output ("  Set-Location -LiteralPath '" + $registerDir.Replace("'", "''") + "'")
    Write-Output ("  hull-core --hull-toolchain add '" + $installedRecipe.Replace("'", "''") + "'")
    Write-Output ''
    Write-Output '`--hull-toolchain add` downloads the pinned archive from GitHub; this build installed only the recipe.'
    Write-Output 'Run the commands as printed, not from your home directory: the wrappers refuse files inside the directory they run from.'
}
