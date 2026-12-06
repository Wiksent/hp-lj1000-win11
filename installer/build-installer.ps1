<#
.SYNOPSIS
    Собирает .exe-установщик через Inno Setup 6.

.DESCRIPTION
    Копирует готовый пакет (dist\driver) и сертификат (dist\hp1000-rebuild.cer)
    в installer\payload, затем вызывает ISCC.exe.

    Требует: package.ps1 (dist\driver и .cer) и установленный Inno Setup 6.
#>
[CmdletBinding()]
param(
    [string]$DistDir   = (Join-Path $PSScriptRoot '..\dist'),
    [string]$DriverDir = (Join-Path $PSScriptRoot '..\dist\driver'),
    [string]$CerPath   = (Join-Path $PSScriptRoot '..\dist\hp1000-rebuild.cer')
)

$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$payload = Join-Path $here 'payload'

if (-not (Test-Path $DriverDir)) { throw "Не найден $DriverDir — сначала запустите .\package.ps1" }
if (-not (Test-Path $CerPath))   { throw "Не найден $CerPath — сначала запустите .\package.ps1" }

Write-Host "=== 1. Payload ===" -ForegroundColor Cyan
if (Test-Path (Join-Path $payload 'driver')) { Remove-Item (Join-Path $payload 'driver') -Recurse -Force }
Copy-Item $DriverDir (Join-Path $payload 'driver') -Recurse
Copy-Item $CerPath (Join-Path $payload 'hp1000-rebuild.cer') -Force

Write-Host "=== 2. Inno Setup ===" -ForegroundColor Cyan
$candidates = @(
    (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
)
$iscc = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw "Не найден ISCC.exe. Установите Inno Setup 6: https://jrsoftware.org/isinfo.php" }
Write-Host "ISCC: $iscc"

& $iscc (Join-Path $here 'hp1000.iss')
if ($LASTEXITCODE -ne 0) { throw "Сборка установщика не удалась" }

Write-Host ""
Write-Host "Готово:" -ForegroundColor Green
Get-ChildItem $DistDir -Filter '*.exe' | Select-Object Name, Length, LastWriteTime | Format-Table -AutoSize
