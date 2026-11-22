# Save a screenshot of one page: .\scripts\shot.ps1 -Page 1 -Lang en -Out build\pc_en.png
param(
    [int]$Page = 0,
    [string]$Lang = 'zh_TW',
    [string]$Out = 'build\shot.png',
    [string[]]$Extra = @()   # e.g. --offline  --focus
)

$QtRoot = if ($env:RISERBOT_QT_ROOT) { $env:RISERBOT_QT_ROOT } else { 'C:\Compiler\Qt' }
$QtVer  = if ($env:RISERBOT_QT_VER)  { $env:RISERBOT_QT_VER }  else { '6.8.3' }
$MinGW  = Get-ChildItem (Join-Path $QtRoot 'Tools') -Directory -Filter 'mingw*_64' |
          Sort-Object { [int]($_.Name -replace '\D', '') } -Descending | Select-Object -First 1
$env:PATH = "$QtRoot\$QtVer\mingw_64\bin;$($MinGW.FullName)\bin;$env:PATH"

$Src = Split-Path $PSScriptRoot -Parent
$Exe = Join-Path $Src 'build\mingw-debug\riserbot-ui.exe'
$OutFull = if ([IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path $Src $Out }

$Extra = @($Extra | ForEach-Object { $_ -split ',' } | Where-Object { $_ })   # allow "--section,2" under -File
$argList = @('--lang', $Lang, '--page', "$Page", '--screenshot', $OutFull) + $Extra
$p = Start-Process $Exe -ArgumentList $argList `
        -Wait -PassThru -RedirectStandardOutput "$OutFull.log" -RedirectStandardError "$OutFull.err"
Get-Content "$OutFull.log", "$OutFull.err" -ErrorAction SilentlyContinue
exit $p.ExitCode
