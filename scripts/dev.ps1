# Build and run riserbot-ui on a Windows PC (Qt 6 MinGW kit + CMake + Ninja).
# Usage:  .\scripts\dev.ps1 [-NoRun] [-Clean] [-- app args, e.g. --lang en --page 1 --fullscreen]
param(
    [switch]$NoRun,
    [switch]$Clean,
    [Parameter(ValueFromRemainingArguments = $true)] [string[]]$AppArgs
)

# Native tools (cmake) write warnings to stderr; judge success by exit code instead.
$ErrorActionPreference = 'Continue'

# Adjust QtRoot if Qt lives elsewhere.
$QtRoot  = if ($env:RISERBOT_QT_ROOT) { $env:RISERBOT_QT_ROOT } else { 'C:\Compiler\Qt' }
$QtVer   = if ($env:RISERBOT_QT_VER)  { $env:RISERBOT_QT_VER }  else { '6.8.3' }
$QtDir   = Join-Path $QtRoot "$QtVer\mingw_64"
$MinGW   = Get-ChildItem (Join-Path $QtRoot 'Tools') -Directory -Filter 'mingw*_64' |
           Sort-Object { [int]($_.Name -replace '\D', '') } -Descending | Select-Object -First 1
$CMakeBin = Join-Path $QtRoot 'Tools\CMake_64\bin'
$NinjaBin = Join-Path $QtRoot 'Tools\Ninja'

foreach ($p in $QtDir, $MinGW.FullName, $CMakeBin, $NinjaBin) {
    if (-not (Test-Path $p)) { throw "Not found: $p  (set RISERBOT_QT_ROOT / RISERBOT_QT_VER)" }
}

$env:PATH = "$QtDir\bin;$($MinGW.FullName)\bin;$CMakeBin;$NinjaBin;$env:PATH"

$Src   = Split-Path $PSScriptRoot -Parent
$Build = Join-Path $Src 'build\mingw-debug'
if ($Clean -and (Test-Path $Build)) { Remove-Item $Build -Recurse -Force }

cmake -S $Src -B $Build -G Ninja `
    -DCMAKE_BUILD_TYPE=Debug `
    -DCMAKE_PREFIX_PATH="$QtDir" `
    -DCMAKE_C_COMPILER="$($MinGW.FullName)\bin\gcc.exe" `
    -DCMAKE_CXX_COMPILER="$($MinGW.FullName)\bin\g++.exe"
if ($LASTEXITCODE) { throw 'cmake configure failed' }

cmake --build $Build
if ($LASTEXITCODE) { throw 'build failed' }

if (-not $NoRun) {
    & (Join-Path $Build 'riserbot-ui.exe') @AppArgs
}
