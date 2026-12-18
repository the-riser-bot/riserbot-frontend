# Screenshot of one screen: shot.ps1 [-Screen home|weather|calendar|apps] [-Out file.png]
param([string]$Screen = "home", [string]$Out = "$PSScriptRoot\build\shot_$Screen.png")
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;using System.Runtime.InteropServices;
public class ShotW{[DllImport("user32.dll")]public static extern bool PrintWindow(IntPtr h,IntPtr dc,uint f);[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);public struct R{public int L,T,Rr,B;}}
'@
$p = Start-Process "$PSScriptRoot\build\riserbot-slint.exe" -ArgumentList '--screen', $Screen, '--exit-after', '15000' -PassThru
for ($i = 0; $i -lt 40 -and $p.MainWindowTitle -eq ""; $i++) { Start-Sleep -Milliseconds 250; $p.Refresh() }
Start-Sleep 1
$r = New-Object ShotW+R; [ShotW]::GetWindowRect($p.MainWindowHandle, [ref]$r) | Out-Null
$b = New-Object Drawing.Bitmap ($r.Rr-$r.L), ($r.B-$r.T); $g = [Drawing.Graphics]::FromImage($b)
$dc = $g.GetHdc(); [ShotW]::PrintWindow($p.MainWindowHandle, $dc, 2) | Out-Null; $g.ReleaseHdc($dc)
$b.Save($Out); Stop-Process $p
