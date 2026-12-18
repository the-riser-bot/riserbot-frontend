# Build riserbot-frontend on Windows with MSVC (run from anywhere): build/windows. Needs CMake, Ninja and the Slint SDK (-Sdk).
param([string]$Sdk = "C:/Tools/slint-sdk")
$vc = 'C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat'
$env:PATH = "C:\Compiler\Qt\Tools\CMake_64\bin;C:\Compiler\Qt\Tools\Ninja;$env:PATH"
$here = Split-Path $PSScriptRoot -Parent
cmd /c "`"$vc`" >nul 2>&1 && cd /d `"$here`" && cmake -S . -B build/windows -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=$Sdk && cmake --build build/windows 2>&1"
