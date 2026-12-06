<#
.SYNOPSIS
    Деинсталляция драйвера HP LaserJet 1000 x64: очереди, драйвер, пакет, сертификат.
    Запускается деинсталлятором от администратора. Код возврата: 0.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$name = 'HP LaserJet 1000'
$log  = Join-Path $env:ProgramData 'HP_LJ1000_uninstall.log'

Start-Transcript -Path $log -Force | Out-Null
try {
    Write-Host "=== Удаление HP LaserJet 1000 x64 ==="

    Get-Printer -ErrorAction SilentlyContinue | Where-Object { $_.DriverName -eq $name } | ForEach-Object {
        Write-Host "Удаляю очередь: $($_.Name)"
        Remove-Printer -Name $_.Name -ErrorAction SilentlyContinue
    }

    if (Get-PrinterDriver -Name $name -ErrorAction SilentlyContinue) {
        Remove-PrinterDriver -Name $name -ErrorAction SilentlyContinue
        Write-Host "Драйвер удалён."
    }

    Stop-Service Spooler -Force -ErrorAction SilentlyContinue
    Get-ChildItem "$env:SystemRoot\INF\oem*.inf" -ErrorAction SilentlyContinue |
        Where-Object { (Get-Content $_.FullName -Raw -ErrorAction SilentlyContinue) -match 'HP LaserJet 1000' } |
        ForEach-Object {
            Write-Host "Удаляю пакет: $($_.Name)"
            & pnputil /delete-driver $_.Name /uninstall /force 2>&1 | Out-Null
        }
    Start-Service Spooler -ErrorAction SilentlyContinue

    & certutil -delstore Root "HP LaserJet 1000 Rebuild" 2>&1 | Out-Null
    & certutil -delstore TrustedPublisher "HP LaserJet 1000 Rebuild" 2>&1 | Out-Null
    Write-Host "Сертификат удалён из доверенных."
    Write-Host "Готово."
} catch {
    Write-Host "ОШИБКА: $($_.Exception.Message)"
} finally {
    Stop-Transcript | Out-Null
}

exit 0
