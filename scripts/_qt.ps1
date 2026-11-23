# Shared by shot.ps1 / check.ps1 (dot-source): put the Qt MinGW kit on PATH and
# set $Src (ui folder) and $Exe (built riserbot-ui.exe).
$QtRoot = if ($env:RISERBOT_QT_ROOT) { $env:RISERBOT_QT_ROOT } else { 'C:\Compiler\Qt' }
$QtVer  = if ($env:RISERBOT_QT_VER)  { $env:RISERBOT_QT_VER }  else { '6.8.3' }
$MinGW  = Get-ChildItem (Join-Path $QtRoot 'Tools') -Directory -Filter 'mingw*_64' |
          Sort-Object { [int]($_.Name -replace '\D', '') } -Descending | Select-Object -First 1
$env:PATH = "$QtRoot\$QtVer\mingw_64\bin;$($MinGW.FullName)\bin;$env:PATH"

$Src = Split-Path $PSScriptRoot -Parent
$Exe = Join-Path $Src 'build\mingw-debug\riserbot-ui.exe'
