# Host unit tests for build.ps1 (Windows PowerShell 5.1, PowerShell 7 on
# Windows, and PowerShell 7 on Linux).
#
# The host Python 3 that build.ps1 discovers is replaced by a stub on PATH: the
# stub answers the version probe, records its arguments, and parses the recipe
# for the version. Run from the repository root:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\build_ps1_tests.ps1
#   pwsh -NoProfile -File tests/build_ps1_tests.ps1
Set-StrictMode -Version 3
$ErrorActionPreference = 'Stop'

$kit = Split-Path -Parent $PSScriptRoot
$buildScript = Join-Path $kit 'build.ps1'
$onWindows = ([IO.Path]::DirectorySeparatorChar -eq '\')
$tempRoot = if ($env:BBRELAY_TOOLCHAIN_TEST_TMPDIR) {
    $env:BBRELAY_TOOLCHAIN_TEST_TMPDIR
} elseif ($env:HULL_TEST_TMPDIR) {
    $env:HULL_TEST_TMPDIR
} else {
    [IO.Path]::GetTempPath()
}
if ($PSVersionTable.PSEdition -eq 'Desktop') {
    $psExe = Join-Path $PSHOME 'powershell.exe'
} else {
    $psExe = (Get-Process -Id $PID).Path
}
$utf8 = New-Object System.Text.UTF8Encoding($false)
$validRecipe = @'
{
  "schema": 2,
  "name": "bbrelay",
  "version": "0.3.0",
  "sources": [
    {
      "url": "https://github.com/yarilc/bbrelay/releases/download/v0.3.0/bbrelay-0.3.0.tar",
      "sha256": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
      "strip_components": 1
    }
  ],
  "path": ["bin"],
  "notes": ["Pins bbrelay 0.3.0."],
  "check": ["bbrelay", "--version"],
  "default": true
}
'@
$validRecipeBytes = $utf8.GetBytes($validRecipe.Replace("`r`n", "`n"))
$script:Passed = 0
$script:Failed = 0
$script:Skipped = 0

$stubScript = @'
$a = @($args | ForEach-Object { [string]$_ })
if ($env:STUB_LOG) {
    Add-Content -LiteralPath $env:STUB_LOG -Value ($a -join '|') -Encoding UTF8
}
$cIndex = [array]::IndexOf($a, '-c')
if ($cIndex -ge 0) {
    $code = $a[$cIndex + 1]
    if ($code.Contains('version_info')) {
        $probeExit = 0
        if ($env:STUB_PROBE_EXIT) { $probeExit = [int]$env:STUB_PROBE_EXIT }
        exit $probeExit
    }
    if ($env:STUB_VALIDATION_ERROR) {
        [Console]::Out.WriteLine($env:STUB_VALIDATION_ERROR)
        exit 1
    }
    $recipePath = $a[$a.Count - 1]
    try {
        $recipe = [IO.File]::ReadAllText($recipePath) | ConvertFrom-Json
        $version = [string]$recipe.version
    } catch {
        [Console]::Out.WriteLine('cannot read ' + $recipePath + ': ' + $_.Exception.Message)
        exit 1
    }
    [Console]::Out.WriteLine($version)
    exit 0
}
exit 2
'@

function ConvertTo-PsLiteral([string]$Value) {
    return "'" + $Value.Replace("'", "''") + "'"
}

function Write-PythonStub([string]$Directory, [string[]]$Names) {
    [void][IO.Directory]::CreateDirectory($Directory)
    $stub = Join-Path $Directory 'stub-python.ps1'
    [IO.File]::WriteAllText($stub, $stubScript, $utf8)
    foreach ($name in $Names) {
        if ($onWindows) {
            $text = '@"' + $psExe + '" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + $stub + '" %*' +
                "`r`n@exit /b %ERRORLEVEL%`r`n"
            [IO.File]::WriteAllText((Join-Path $Directory ($name + '.cmd')), $text)
        } else {
            $path = Join-Path $Directory $name
            [IO.File]::WriteAllText($path, "#!/bin/sh`nexec '" + $psExe + "' -NoProfile -NonInteractive -File '" +
                $stub + "' `"`$@`"`n")
            & chmod 755 $path
        }
    }
}

function Write-TestKit([string]$Parent, [string]$RecipeText = $validRecipe, [switch]$WithoutTests) {
    $kitDir = Join-Path $Parent 'bbrelay-toolchain'
    $recipes = Join-Path $kitDir 'recipes'
    [void][IO.Directory]::CreateDirectory($recipes)
    if (-not $WithoutTests.IsPresent) {
        [void][IO.Directory]::CreateDirectory((Join-Path $kitDir 'tests'))
    }
    Copy-Item -LiteralPath $buildScript -Destination (Join-Path $kitDir 'build.ps1')
    [IO.File]::WriteAllBytes(
        (Join-Path $recipes 'bbrelay.json'),
        $utf8.GetBytes($RecipeText.Replace("`r`n", "`n")))
    return $kitDir
}

function Invoke-BuildScript(
    [string]$ScriptPath,
    [string]$ArgExpr,
    [string]$Work,
    [hashtable]$EnvOverrides = @{},
    [string[]]$Stubs = @('py', 'python')
) {
    $bin = Join-Path $Work 'bin'
    if (Test-Path -LiteralPath $bin) {
        Remove-Item -LiteralPath $bin -Recurse -Force
    }
    if ($Stubs.Count -gt 0) { Write-PythonStub $bin $Stubs } else { [void][IO.Directory]::CreateDirectory($bin) }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $psExe
    $psi.WorkingDirectory = Split-Path -Parent $ScriptPath
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $cmd = '& ' + (ConvertTo-PsLiteral $ScriptPath) + ' ' + $ArgExpr + '; exit $LASTEXITCODE'
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
    $psi.Arguments = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand ' + $encoded
    $systemPath = if ($onWindows) { Join-Path $env:SystemRoot 'System32' } else { '/usr/bin:/bin' }
    $psi.EnvironmentVariables['PATH'] = $bin + [IO.Path]::PathSeparator + $systemPath
    $psi.EnvironmentVariables['STUB_LOG'] = Join-Path $Work 'stub.log'
    $psi.EnvironmentVariables['LOCALAPPDATA'] = Join-Path $Work 'LocalAppData'
    foreach ($key in $EnvOverrides.Keys) {
        if ($null -eq $EnvOverrides[$key]) {
            if ($psi.EnvironmentVariables.ContainsKey($key)) { $psi.EnvironmentVariables.Remove($key) }
        } else {
            $psi.EnvironmentVariables[$key] = [string]$EnvOverrides[$key]
        }
    }
    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()
    $stderrTask = $proc.StandardError.ReadToEndAsync()
    $stdout = $proc.StandardOutput.ReadToEnd()
    $proc.WaitForExit()
    return [pscustomobject]@{ Code = $proc.ExitCode; Stdout = $stdout; Stderr = $stderrTask.Result }
}

function Get-StubCall([string]$Work) {
    $log = Join-Path $Work 'stub.log'
    if (-not (Test-Path -LiteralPath $log)) { return @() }
    return @(Get-Content -LiteralPath $log -Encoding UTF8)
}

function Confirm-Condition([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw ('Assertion failed: ' + $Message) }
}

function Confirm-WindowsReadOnly([string]$Path) {
    if ($onWindows) {
        Confirm-Condition ((Get-Item -LiteralPath $Path -Force).IsReadOnly) ('recipe is not read-only: ' + $Path)
    }
}

function Confirm-Refused($Result, [string]$StderrText, [string]$RecipeDir = '', [string]$Work = '') {
    Confirm-Condition ($Result.Code -ne 0) 'the build should fail'
    Confirm-Condition ($Result.Stderr.Contains($StderrText)) ('stderr lacks "' + $StderrText + '": ' + $Result.Stderr)
    Confirm-Condition (-not $Result.Stdout.Contains('--hull-toolchain add')) 'a failed build printed a command'
    Confirm-Condition (-not $Result.Stdout.Contains('Installed the bbrelay toolchain recipe')) 'a failed build reported success'
    if ($RecipeDir) {
        Confirm-Condition (-not (Test-Path -LiteralPath $RecipeDir)) ('the recipe directory was created: ' + $RecipeDir)
    }
    if ($Work) {
        Confirm-Condition (@(Get-StubCall $Work).Count -eq 0) 'Python ran before the input was refused'
    }
}

function Invoke-TestCase([string]$Title, [scriptblock]$Body, [switch]$WindowsOnly) {
    if ($WindowsOnly -and -not $onWindows) {
        $script:Skipped++
        Write-Output ('SKIP: ' + $Title + ' (Windows only)')
        return
    }
    $work = Join-Path $tempRoot ('bbrelay-tc-ps1-' + [Guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($work)
    try {
        & $Body $work
        $script:Passed++
        Write-Output ('PASS: ' + $Title)
    } catch {
        $script:Failed++
        [Console]::Error.WriteLine('FAIL: ' + $Title + ' -- ' + $_.Exception.Message)
    } finally {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Invoke-TestCase 'Default build installs the unchanged recipe with the py launcher' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $r = Invoke-BuildScript $scriptPath '' $work
    Confirm-Condition ($r.Code -eq 0) ('exit ' + $r.Code + ': ' + $r.Stderr)
    $outDir = Join-Path (Join-Path $work 'LocalAppData') 'bbrelay-toolchain'
    $recipePath = Join-Path $outDir 'bbrelay.json'
    $bytes = [IO.File]::ReadAllBytes($recipePath)
    Confirm-Condition ($bytes.Length -eq $validRecipeBytes.Length) 'recipe length differs'
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        if ($bytes[$i] -ne $validRecipeBytes[$i]) {
            throw ('Assertion failed: recipe byte differs at index ' + $i)
        }
    }
    Confirm-WindowsReadOnly $recipePath
    $names = @(Get-ChildItem -LiteralPath $outDir -Force | ForEach-Object { $_.Name })
    Confirm-Condition ($names.Count -eq 1 -and $names[0] -ceq 'bbrelay.json') ('files: ' + ($names -join ', '))
    $registerDir = Join-Path $testKit 'tests'
    Confirm-Condition ($r.Stdout.Contains('Installed the bbrelay toolchain recipe (bbrelay 0.3.0).')) 'missing summary'
    Confirm-Condition ($r.Stdout.Contains('Recipe: ' + $recipePath)) 'missing installed recipe path'
    Confirm-Condition ($r.Stdout.Contains("Set-Location -LiteralPath '" + $registerDir.Replace("'", "''") + "'")) 'missing Set-Location'
    Confirm-Condition ($r.Stdout.Contains("hull-core --hull-toolchain add '" + $recipePath.Replace("'", "''") + "'")) 'missing add command'
    Confirm-Condition ($r.Stdout.Contains('downloads the pinned archive from GitHub')) 'missing download note'
    foreach ($wrapper in @('hull-core', 'hull-amber', 'hull-cobalt', 'hull-jade', 'hull-opal', 'hull-quartz', 'hull-slate')) {
        Confirm-Condition ($r.Stdout.Contains($wrapper)) ('missing wrapper ' + $wrapper)
    }
    $calls = @(Get-StubCall $work)
    Confirm-Condition ($calls.Count -eq 2) ('Python calls: ' + $calls.Count)
    Confirm-Condition ($calls[0].StartsWith('-3|-c|')) ('probe did not prefer py -3: ' + $calls[0])
    Confirm-Condition ($calls[1].StartsWith('-3|-I|-c|')) ('validation did not use py -3: ' + $calls[1])
    Confirm-Condition ($calls[1].EndsWith('|' + (Join-Path (Join-Path $testKit 'recipes') 'bbrelay.json'))) 'validation did not name the recipe'
}

Invoke-TestCase 'python is used without py and -NoRegisterHint suppresses commands' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $r = Invoke-BuildScript $scriptPath '-NoRegisterHint' $work @{} @('python')
    Confirm-Condition ($r.Code -eq 0) ('exit ' + $r.Code + ': ' + $r.Stderr)
    $recipePath = Join-Path (Join-Path (Join-Path $work 'LocalAppData') 'bbrelay-toolchain') 'bbrelay.json'
    Confirm-Condition ([IO.File]::Exists($recipePath)) 'recipe missing'
    Confirm-Condition (-not $r.Stdout.Contains('--hull-toolchain add')) '-NoRegisterHint printed a command'
    Confirm-Condition (-not $r.Stdout.Contains('Recipe:')) '-NoRegisterHint printed the recipe path'
    Confirm-Condition (-not $r.Stdout.Contains('downloads the pinned archive')) '-NoRegisterHint printed the download note'
    $calls = @(Get-StubCall $work)
    Confirm-Condition ($calls.Count -eq 2) ('Python calls: ' + $calls.Count)
    Confirm-Condition ($calls[0].StartsWith('-c|')) ('probe did not use plain python: ' + $calls[0])
    Confirm-Condition ($calls[1].StartsWith('-I|-c|')) ('validation did not use plain python: ' + $calls[1])
    Confirm-WindowsReadOnly $recipePath
}

Invoke-TestCase 'RecipeDir with spaces and apostrophe is quoted for PowerShell' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $outDir = Join-Path $work "operator's recipes"
    $r = Invoke-BuildScript $scriptPath ('-RecipeDir ' + (ConvertTo-PsLiteral $outDir)) $work
    Confirm-Condition ($r.Code -eq 0) ('exit ' + $r.Code + ': ' + $r.Stderr)
    $recipePath = Join-Path $outDir 'bbrelay.json'
    Confirm-Condition ([IO.File]::Exists($recipePath)) 'recipe missing'
    Confirm-Condition ($r.Stdout.Contains("add '" + $recipePath.Replace("'", "''") + "'")) ('missing quoted add: ' + $r.Stdout)
    Confirm-Condition ($r.Stdout.Contains($outDir.Replace("'", "''"))) ('missing quoted recipe directory: ' + $r.Stdout)
    Confirm-WindowsReadOnly $recipePath
}

Invoke-TestCase 'A rebuild replaces a stale recipe atomically and keeps it read-only' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $outDir = Join-Path (Join-Path $work 'LocalAppData') 'bbrelay-toolchain'
    [void][IO.Directory]::CreateDirectory($outDir)
    $recipePath = Join-Path $outDir 'bbrelay.json'
    [IO.File]::WriteAllText($recipePath, '{"stale": true}')
    if ($onWindows) { (Get-Item -LiteralPath $recipePath -Force).IsReadOnly = $true }
    foreach ($pass in 1..2) {
        $r = Invoke-BuildScript $scriptPath '' $work
        Confirm-Condition ($r.Code -eq 0) ('build ' + $pass + ': exit ' + $r.Code + ': ' + $r.Stderr)
        $text = [IO.File]::ReadAllText($recipePath)
        Confirm-Condition (-not $text.Contains('stale')) ('stale recipe kept on build ' + $pass)
        Confirm-Condition ([IO.File]::ReadAllBytes($recipePath).Length -eq $validRecipeBytes.Length) 'recipe bytes changed'
        Confirm-WindowsReadOnly $recipePath
    }
    $leftovers = @(Get-ChildItem -LiteralPath $outDir -Force | Where-Object { $_.Name.EndsWith('.tmp') })
    Confirm-Condition ($leftovers.Count -eq 0) 'a staged file was left behind'
}

Invoke-TestCase 'Missing Python is refused before writing' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $bin = Join-Path $work 'bin'
    $outDir = Join-Path (Join-Path $work 'LocalAppData') 'bbrelay-toolchain'
    $r = Invoke-BuildScript $scriptPath '' $work @{ PATH = $bin } @()
    Confirm-Refused $r 'Python 3.9 or later is required' $outDir
    Confirm-Condition (@(Get-StubCall $work).Count -eq 0) 'a stub ran without Python'
}

Invoke-TestCase 'Too old Python is refused before writing' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $outDir = Join-Path (Join-Path $work 'LocalAppData') 'bbrelay-toolchain'
    $r = Invoke-BuildScript $scriptPath '' $work @{ STUB_PROBE_EXIT = '1' }
    Confirm-Refused $r 'Python 3.9 or later is required' $outDir
    $calls = @(Get-StubCall $work)
    Confirm-Condition ($calls.Count -eq 2) ('probe calls: ' + $calls.Count)
    Confirm-Condition (-not $calls[0].Contains('|-I|')) 'validation ran after a failed probe'
}

Invoke-TestCase 'A Python recipe check failure prints no command and writes no recipe' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $outDir = Join-Path (Join-Path $work 'LocalAppData') 'bbrelay-toolchain'
    $message = 'recipe version 9.9.9 does not match URL version 0.3.0'
    $r = Invoke-BuildScript $scriptPath '' $work @{ STUB_VALIDATION_ERROR = $message }
    Confirm-Refused $r $message $outDir
    Confirm-Condition ($r.Stderr.Contains('9.9.9') -and $r.Stderr.Contains('0.3.0')) 'both versions missing'
}

Invoke-TestCase 'Malformed recipe JSON is refused before writing' {
    param($work)
    $testKit = Write-TestKit $work -RecipeText '{not json'
    $scriptPath = Join-Path $testKit 'build.ps1'
    $outDir = Join-Path (Join-Path $work 'LocalAppData') 'bbrelay-toolchain'
    $r = Invoke-BuildScript $scriptPath '' $work
    Confirm-Refused $r 'cannot read' $outDir
}

Invoke-TestCase 'Recipe directory inside the kit is refused' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    foreach ($bad in @($testKit, (Join-Path $testKit 'out'))) {
        $r = Invoke-BuildScript $scriptPath ('-RecipeDir ' + (ConvertTo-PsLiteral $bad)) $work
        Confirm-Refused $r 'inside the kit' '' $work
    }
    Confirm-Condition (-not (Test-Path -LiteralPath (Join-Path $testKit 'out'))) 'a directory was created in the kit'
    Confirm-Condition (-not (Test-Path -LiteralPath (Join-Path $testKit 'bbrelay.json'))) 'a recipe was written in the kit'
}

Invoke-TestCase 'Missing LOCALAPPDATA is refused' {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $r = Invoke-BuildScript $scriptPath '' $work @{ LOCALAPPDATA = $null }
    Confirm-Refused $r 'LOCALAPPDATA is not set' '' $work
}

Invoke-TestCase 'A kit directly under home without tests is refused before writing' {
    param($work)
    $fakeHome = Join-Path $work 'home'
    [void][IO.Directory]::CreateDirectory($fakeHome)
    $testKit = Write-TestKit $fakeHome -WithoutTests
    $scriptPath = Join-Path $testKit 'build.ps1'
    $localAppData = Join-Path (Join-Path $fakeHome 'AppData') 'Local'
    $outDir = Join-Path $localAppData 'bbrelay-toolchain'
    $r = Invoke-BuildScript $scriptPath '' $work @{ LOCALAPPDATA = $localAppData }
    Confirm-Condition ($r.Code -ne 0) 'the build should fail'
    $expected = 'the kit has no tests directory (' + (Join-Path $testKit 'tests') + '); move the kit into a subdirectory such as C:\Kits\ and run the build again'
    Confirm-Condition ($r.Stderr.Contains($expected)) ('missing relocation guidance: ' + $r.Stderr)
    Confirm-Condition (-not $r.Stdout.Contains('--hull-toolchain add')) 'a failed build printed a command'
    Confirm-Condition (-not (Test-Path -LiteralPath $outDir)) 'the recipe directory was created'
}

Invoke-TestCase 'A kit below a subdirectory registers from the kit' {
    param($work)
    $kits = Join-Path $work 'kits'
    [void][IO.Directory]::CreateDirectory($kits)
    $testKit = Write-TestKit $kits
    $scriptPath = Join-Path $testKit 'build.ps1'
    $r = Invoke-BuildScript $scriptPath '' $work
    Confirm-Condition ($r.Code -eq 0) ('exit ' + $r.Code + ': ' + $r.Stderr)
    $recipePath = Join-Path (Join-Path (Join-Path $work 'LocalAppData') 'bbrelay-toolchain') 'bbrelay.json'
    Confirm-Condition ($r.Stdout.Contains("Set-Location -LiteralPath '" + $testKit.Replace("'", "''") + "'")) ('wrong registration directory: ' + $r.Stdout)
    Confirm-Condition ($r.Stdout.Contains("hull-core --hull-toolchain add '" + $recipePath.Replace("'", "''") + "'")) 'missing add command'
}

Invoke-TestCase 'UNC recipe directory is refused on Windows' -WindowsOnly {
    param($work)
    $testKit = Write-TestKit $work
    $scriptPath = Join-Path $testKit 'build.ps1'
    $r = Invoke-BuildScript $scriptPath "-RecipeDir '\\server\share\recipes'" $work
    Confirm-Refused $r 'drive letter' '' $work
}

Write-Output ('Passed: ' + $script:Passed + ', failed: ' + $script:Failed + ', skipped: ' + $script:Skipped)
if ($script:Failed -gt 0) { exit 1 }
exit 0
