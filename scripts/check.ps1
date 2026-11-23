# Smoke check for the Pi UI on PC (mock backend): launches the built exe over a matrix of
# pages / themes / languages / accents / dialogs / window sizes, saves screenshots to
# build\shots\, and fails on any crash or QML warning in the output.
#   .\scripts\check.ps1            full matrix
#   .\scripts\check.ps1 -Quick     home + settings, dark/light, zh_TW only
#   .\scripts\check.ps1 -Lint      also fail on hard-coded colours in qml (outside qml/theme)
# Build first:  .\scripts\dev.ps1 -NoRun        Exit code 0 = pass.
param(
    [switch]$Quick,
    [switch]$Lint
)

. "$PSScriptRoot\_qt.ps1"
if (-not (Test-Path $Exe)) { throw "Not built: $Exe  (run .\scripts\dev.ps1 -NoRun)" }

$ShotDir = Join-Path $Src 'build\shots'
if (Test-Path $ShotDir) { Remove-Item $ShotDir -Recurse -Force }
New-Item -ItemType Directory $ShotDir | Out-Null

$BadPattern = 'TypeError|ReferenceError|is not a type|Binding loop|Cannot assign|unavailable|qrc:/.*(Warning|Error)|font failed|unknown screen'
$script:failures = @()
$script:count = 0

function Invoke-Shot([string]$Name, [string[]]$AppArgs) {
    $out = Join-Path $ShotDir "$Name.png"
    $p = Start-Process $Exe -ArgumentList (@('--screenshot', $out) + $AppArgs) -Wait -PassThru `
            -RedirectStandardOutput "$out.log" -RedirectStandardError "$out.err"
    # The debug build occasionally crashes at startup (seen once in ~64 runs on the unmodified
    # baseline, access violation, not reproducible). Retry a crash once and note it.
    if ($p.ExitCode -lt 0) {
        Write-Host "note: $Name crashed (exit $($p.ExitCode)), retrying once" -ForegroundColor Yellow
        $p = Start-Process $Exe -ArgumentList (@('--screenshot', $out) + $AppArgs) -Wait -PassThru `
                -RedirectStandardOutput "$out.log" -RedirectStandardError "$out.err"
    }
    $script:count++
    if ($p.ExitCode -ne 0) { $script:failures += "${Name}: exit code $($p.ExitCode)" }
    if (-not (Test-Path $out)) { $script:failures += "${Name}: no screenshot" }
    foreach ($line in (Get-Content "$out.log", "$out.err" -ErrorAction SilentlyContinue)) {
        if ($line -match $BadPattern) { $script:failures += "${Name}: $line" }
    }
}

$langs = if ($Quick) { @('zh_TW') } else { @('zh_TW', 'en') }
$pages = if ($Quick) { @(0, 4) } else { 0..4 }
foreach ($mode in 'dark', 'light') {
    foreach ($lang in $langs) {
        foreach ($pg in $pages) {
            Invoke-Shot "p$pg-$mode-$lang" @('--page', "$pg", '--theme', $mode, '--lang', $lang)
        }
    }
}
if (-not $Quick) {
    # App screens (opened with --screen)
    foreach ($mode in 'dark', 'light') {
        foreach ($lang in 'zh_TW', 'en') {
            foreach ($s in 'weather', 'calendar', 'settings', 'pomodoro') {
                Invoke-Shot "screen-$s-$mode-$lang" @('--screen', $s, '--theme', $mode, '--lang', $lang)
            }
        }
        Invoke-Shot "screen-weather-$mode-1280x720" @('--screen', 'weather', '--theme', $mode, '--size', '1280x720')
        foreach ($sec in 0..5) {
            Invoke-Shot "screen-settings$sec-$mode" @('--screen', 'settings', '--section', "$sec", '--theme', $mode)
        }
    }
    foreach ($d in 1, 2) {   # picker / confirm over an App screen (they must be drawn above it)
        Invoke-Shot "screen-settings-dialog$d" @('--screen', 'settings', '--section', '3', '--dialog', "$d")
    }
    foreach ($mode in 'dark', 'light') {
        foreach ($accent in 'red', 'orange', 'yellow', 'green', 'blue', 'indigo', 'violet', 'white', 'black') {
            Invoke-Shot "accent-$accent-$mode" @('--page', '0', '--theme', $mode, '--accent', $accent, '--lang', 'en')
        }
        foreach ($d in 1..4) {
            Invoke-Shot "dialog$d-$mode" @('--page', '0', '--dialog', "$d", '--theme', $mode)
            Invoke-Shot "dialog$d-$mode-1280x720" @('--page', '0', '--dialog', "$d", '--theme', $mode, '--size', '1280x720')
        }
        Invoke-Shot "home-$mode-1280x720" @('--page', '0', '--theme', $mode, '--size', '1280x720')
    }
}

if ($Lint) {
    $qml = Join-Path $Src 'qml'
    Get-ChildItem $qml -Recurse -Filter *.qml | Where-Object { $_.FullName -notmatch '\\qml\\theme\\' } | ForEach-Object {
        $n = 0
        foreach ($line in (Get-Content $_.FullName)) {
            $n++
            if ($line -match '//\s*allow-lint') { continue }
            if ($line -match 'goTo\(\s*\d' -or $line -match 'navigate\(\s*\d') {
                $script:failures += "lint $($_.Name):${n}: numeric page index: $($line.Trim())"
            }
            if ($line -match 'railW|NavRail') {
                $script:failures += "lint $($_.Name):${n}: leftover nav rail: $($line.Trim())"
            }
            if ($line -match '//\s*allow-color') { continue }
            if ($line -match '#[0-9A-Fa-f]{6,8}\b|Qt\.rgba\(') {
                $script:failures += "lint $($_.Name):${n}: hard-coded colour: $($line.Trim())"
            }
        }
    }
}

if ($script:failures.Count) {
    $script:failures | ForEach-Object { Write-Host "FAIL $_" -ForegroundColor Red }
    Write-Host "$($script:failures.Count) problem(s) in $($script:count) run(s)."
    exit 1
}
Write-Host "ok: $($script:count) run(s), screenshots in $ShotDir"
exit 0
