<#
.SYNOPSIS
    Собирает zjsdrv (OEM-плагин Unidrv) и zjsmon (language monitor) из upstream-проекта
    hangyu1987/hplj1000x64 современным MSVC (Visual Studio 2022 Build Tools + Windows SDK).

.DESCRIPTION
    Upstream-исходники не входят в этот репозиторий: скрипт клонирует их с GitHub,
    применяет минимальный патч совместимости (patches\0001-modern-msvc-includes.patch)
    и компилирует напрямую cl.exe / link.exe (старый проект был Makefile-ным, под WDK 7600).

    Результат: build\amd64\zjsdrv.dll и build\amd64\zjsmon.dll.
#>
[CmdletBinding()]
param(
    [string]$UpstreamUrl = 'https://github.com/hangyu1987/hplj1000x64.git',
    [string]$UpstreamDir = (Join-Path $PSScriptRoot 'upstream\hplj1000x64'),
    [string]$OutDir      = (Join-Path $PSScriptRoot 'build\amd64'),
    [switch]$Clean
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot

Write-Host "=== 1. Upstream ===" -ForegroundColor Cyan
if ($Clean -and (Test-Path $UpstreamDir)) {
    Remove-Item $UpstreamDir -Recurse -Force
}
if (-not (Test-Path $UpstreamDir)) {
    New-Item -ItemType Directory -Force -Path (Split-Path $UpstreamDir) | Out-Null
    git clone --depth 1 $UpstreamUrl $UpstreamDir
    if ($LASTEXITCODE -ne 0) { throw "Не удалось склонировать $UpstreamUrl" }
} else {
    Write-Host "Уже есть: $UpstreamDir"
}

Write-Host "=== 2. Патч совместимости ===" -ForegroundColor Cyan
$precomp = Join-Path $UpstreamDir 'zjsdrv\precomp.h'
$patch = Join-Path $root 'patches\0001-modern-msvc-includes.patch'
if (-not (Test-Path $precomp)) { throw "Не найден $precomp" }
if (-not (Select-String -Path $precomp -Pattern 'WINDDIUI.H' -SimpleMatch -Quiet)) {
    git -C $UpstreamDir apply $patch
    if ($LASTEXITCODE -ne 0) { throw "Не удалось применить патч" }
    Write-Host "Патч применён."
} else {
    Write-Host "Патч уже применён."
}

Write-Host "=== 3. Компилятор ===" -ForegroundColor Cyan
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) { throw "Не найден vswhere.exe — установите Visual Studio 2022 Build Tools с C++" }
$vsPath = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vsPath) { throw "Не найден MSVC (VC.Tools.x86.x64). Установите workload «C++ Build Tools»." }
$vcvars = Join-Path $vsPath 'VC\Auxiliary\Build\vcvars64.bat'
Write-Host "MSVC: $vsPath"

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$commonDefs = '/DWIN32 /D_WINDOWS /DUNICODE /D_UNICODE /DUSERMODE_DRIVER /D_CRT_SECURE_NO_WARNINGS /D_CRT_NONSTDC_NO_WARNINGS'
$drvDefs    = "$commonDefs /DKERNEL_MODE"

$bat  = Join-Path $root 'build_tmp.bat'
$lines = @(
    '@echo off',
    "call `"$vcvars`" >nul || exit /b 1",
    'rem ===== zjsdrv (OEM plugin) =====',
    "cd /d `"$UpstreamDir\zjsdrv`" || exit /b 1",
    "cl /nologo /c /EHsc /W3 /MD $drvDefs be.c jbig_ar.c jbig.c zjs.c zjs_private.c dllentry.cpp ddihook.cpp intrface.cpp devmode.cpp",
    'if errorlevel 1 exit /b 1',
    'rc /nologo /fo zjsdrv.res zjsdrv.rc',
    'if errorlevel 1 exit /b 1',
    "link /nologo /DLL /DEF:zjsdrv.def /OUT:`"$OutDir\zjsdrv.dll`" be.obj jbig_ar.obj jbig.obj zjs.obj zjs_private.obj dllentry.obj ddihook.obj intrface.obj devmode.obj zjsdrv.res umpdddi.lib gdi32.lib user32.lib winspool.lib ole32.lib gdiplus.lib uuid.lib kernel32.lib advapi32.lib",
    'if errorlevel 1 exit /b 1',
    'rem ===== zjsmon (language monitor) =====',
    "cd /d `"$UpstreamDir\zjsmon`" || exit /b 1",
    "cl /nologo /c /W3 /MD /DNO_STRICT $commonDefs util.c zjsmon.c parsepjl.c",
    'if errorlevel 1 exit /b 1',
    'rc /nologo /fo zjsmon.res zjsmon.rc',
    'if errorlevel 1 exit /b 1',
    "link /nologo /DLL /DEF:zjsmon.def /OUT:`"$OutDir\zjsmon.dll`" util.obj zjsmon.obj parsepjl.obj zjsmon.res spoolss.lib advapi32.lib user32.lib kernel32.lib",
    'if errorlevel 1 exit /b 1',
    'echo BUILD_OK'
)
Set-Content -Path $bat -Value $lines -Encoding OEM

Write-Host "=== 4. Сборка ===" -ForegroundColor Cyan
$output = & cmd.exe /c "`"$bat`"" 2>&1
$output | ForEach-Object { $_ }
if (-not ($output -match 'BUILD_OK')) { throw "Сборка не удалась" }

Write-Host ""
Write-Host "Готово:" -ForegroundColor Green
Get-ChildItem $OutDir -Filter '*.dll' | Select-Object Name, Length | Format-Table -AutoSize
