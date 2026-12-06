<#
.SYNOPSIS
    Собирает пакет драйвера из собранных DLL, генерирует и подписывает каталог.

.DESCRIPTION
    1. Копирует driver\zjs.inf, zjs.gpd, zjs.ini и собранные DLL в dist\driver
       (zjsdrv.dll переименовывается в zjsJBig.dll — так требует zjs.ini).
    2. Генерирует каталог New-FileCatalog.
    3. Подписывает каталог самоподписанным сертификатом (создаёт его при необходимости).
    4. Экспортирует .cer в dist\hp1000-rebuild.cer — его устанавливает установщик.

    Требует выполненного build.ps1.
#>
[CmdletBinding()]
param(
    [string]$BuildDir    = (Join-Path $PSScriptRoot 'build\amd64'),
    [string]$OutDir      = (Join-Path $PSScriptRoot 'dist\driver'),
    [string]$CertSubject = 'CN=HP LaserJet 1000 Rebuild'
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot

if (-not (Test-Path (Join-Path $BuildDir 'zjsdrv.dll'))) {
    throw "Не найдены собранные DLL. Сначала запустите .\build.ps1"
}

Write-Host "=== 1. Пакет ===" -ForegroundColor Cyan
if (Test-Path $OutDir) { Remove-Item $OutDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $OutDir 'zjs\amd64') | Out-Null

Copy-Item (Join-Path $root 'driver\zjs.inf') $OutDir -Force
Copy-Item (Join-Path $root 'driver\zjs.gpd') $OutDir -Force
Copy-Item (Join-Path $root 'driver\zjs.ini') $OutDir -Force
Copy-Item (Join-Path $BuildDir 'zjsdrv.dll') (Join-Path $OutDir 'zjs\amd64\zjsJBig.dll') -Force
Copy-Item (Join-Path $BuildDir 'zjsmon.dll') (Join-Path $OutDir 'zjs\amd64\zjsmon.dll') -Force

Write-Host "=== 2. Сертификат ===" -ForegroundColor Cyan
$cert = Get-ChildItem Cert:\CurrentUser\My -ErrorAction SilentlyContinue |
        Where-Object { $_.Subject -eq $CertSubject } |
        Select-Object -First 1
if (-not $cert) {
    $cert = New-SelfSignedCertificate -Type CodeSigningCert -Subject $CertSubject `
        -KeyUsage DigitalSignature -KeyExportPolicy Exportable -NotAfter (Get-Date).AddYears(5) `
        -CertStoreLocation Cert:\CurrentUser\My `
        -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
    Write-Host "Создан сертификат: $($cert.Thumbprint)"
} else {
    Write-Host "Используется сертификат: $($cert.Thumbprint)"
}

Write-Host "=== 3. Каталог и подпись ===" -ForegroundColor Cyan
$cat = Join-Path $OutDir 'zjsprinter_amd64.cat'
New-FileCatalog -Path $OutDir -CatalogFilePath $cat -CatalogVersion 2
Set-AuthenticodeSignature -FilePath $cat -Certificate $cert -HashAlgorithm SHA256 | Out-Null

$sig = Get-AuthenticodeSignature $cat
if ($sig.Status -ne 'Valid') {
    Write-Warning "Статус подписи: $($sig.Status). Это нормально, пока сертификат не добавлен в доверенные (это делает установщик)."
} else {
    Write-Host "Подпись каталога: Valid"
}

Write-Host "=== 4. Экспорт сертификата ===" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path (Join-Path $root 'dist') | Out-Null
$cerOut = Join-Path $root 'dist\hp1000-rebuild.cer'
Export-Certificate -Cert $cert -FilePath $cerOut -Type CERT | Out-Null

Write-Host ""
Write-Host "Готово:" -ForegroundColor Green
Get-ChildItem $OutDir -Recurse -File | Select-Object @{n='Файл';e={$_.FullName.Substring($OutDir.Length + 1)}}, Length | Format-Table -AutoSize
Write-Host "Сертификат: $cerOut"
