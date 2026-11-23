# Save a screenshot of one page: .\scripts\shot.ps1 -Page 1 -Lang en -Out build\pc_en.png
param(
    [int]$Page = 0,
    [string]$Lang = 'zh_TW',
    [string]$Out = 'build\shot.png',
    [string[]]$Extra = @()   # e.g. --offline  --focus
)

. "$PSScriptRoot\_qt.ps1"

$OutFull = if ([IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path $Src $Out }

$Extra = @($Extra | ForEach-Object { $_ -split ',' } | Where-Object { $_ })   # allow "--section,2" under -File
$argList = @('--lang', $Lang, '--page', "$Page", '--screenshot', $OutFull) + $Extra
$p = Start-Process $Exe -ArgumentList $argList `
        -Wait -PassThru -RedirectStandardOutput "$OutFull.log" -RedirectStandardError "$OutFull.err"
Get-Content "$OutFull.log", "$OutFull.err" -ErrorAction SilentlyContinue
exit $p.ExitCode
