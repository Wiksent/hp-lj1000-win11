<#
.SYNOPSIS
    Пост-установочный шаг .exe-установщика: сертификат, драйвер, очередь, тестовая страница.
    Запускается установщиком от администратора. Код возврата: 0 — успех, 1 — ошибка.
#>
[CmdletBinding()]
param(
    [switch]$NoTest
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$drv  = Join-Path $root 'driver'
$inf  = Join-Path $drv 'zjs.inf'
$cat  = Join-Path $drv 'zjsprinter_amd64.cat'
$cer  = Join-Path $root 'hp1000-rebuild.cer'
$name = 'HP LaserJet 1000'
$log  = Join-Path $env:ProgramData 'HP_LJ1000_install.log'
$status = Join-Path $env:ProgramData 'HP_LJ1000_status.txt'
$ok   = $false

try { Start-Transcript -Path $log -Force | Out-Null } catch { }
try {
    Write-Host "=== HP LaserJet 1000 x64: установка драйвера ==="
    foreach ($f in @($inf, $cat, $cer,
                     (Join-Path $drv 'zjs.gpd'),
                     (Join-Path $drv 'zjs.ini'),
                     (Join-Path $drv 'zjs\amd64\zjsJBig.dll'),
                     (Join-Path $drv 'zjs\amd64\zjsmon.dll'))) {
        if (-not (Test-Path $f)) { throw "Не найден файл пакета: $f" }
    }

    & certutil -addstore -f Root $cer 2>&1 | Out-Null
    & certutil -addstore -f TrustedPublisher $cer 2>&1 | Out-Null
    Write-Host "Сертификат добавлен в доверенные."

    $existing = Get-PrinterDriver -Name $name -ErrorAction SilentlyContinue
    if ($existing) {
        Write-Host "Драйвер уже зарегистрирован."
    } else {
        $out = & pnputil /add-driver $inf /install 2>&1 | Out-String
        Write-Host $out.Trim()
        $oem = Get-ChildItem "$env:SystemRoot\INF\oem*.inf" -ErrorAction SilentlyContinue |
               Where-Object { (Get-Content $_.FullName -Raw -ErrorAction SilentlyContinue) -match 'HP LaserJet 1000' } |
               Select-Object -First 1
        if (-not $oem) { throw "Пакет не появился в хранилище драйверов." }
        Add-PrinterDriver -Name $name -InfPath $oem.FullName
        Write-Host "Драйвер зарегистрирован."
    }

    & pnputil /scan-devices 2>&1 | Out-Null

    $queue = $null
    $port = $null
    for ($i = 0; $i -lt 6; $i++) {
        Start-Sleep -Seconds 5
        $queue = Get-Printer -ErrorAction SilentlyContinue |
                 Where-Object { $_.DriverName -eq $name } |
                 Select-Object -First 1
        if ($queue) { break }
        $port = Get-PrinterPort -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match '^USB\d{3}$' } |
                Select-Object -First 1 -ExpandProperty Name
        if ($port) { break }
    }

    if (-not $queue -and $port) {
        Add-Printer -Name $name -DriverName $name -PortName $port
        $queue = Get-Printer -Name $name -ErrorAction SilentlyContinue
        Write-Host "Создана очередь на порту $port."
    } elseif ($queue) {
        Write-Host "Очередь уже есть: $($queue.Name)."
    } else {
        Write-Host "USB-принтер не найден — очередь не создана."
    }

    if ($queue -and -not $NoTest) {
        $wmi = Get-CimInstance Win32_Printer -Filter "Name='$($queue.Name)'" -ErrorAction SilentlyContinue
        if ($wmi) {
            $r = Invoke-CimMethod -InputObject $wmi -MethodName PrintTestPage
            Write-Host "Тестовая страница отправлена (ReturnValue=$($r.ReturnValue))."
        }
    }

    $ok = $true
    Write-Host "Готово."
} catch {
    Write-Host "ОШИБКА: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Лог: $log" -ForegroundColor Red
    try { Add-Content -Path $status -Value ("{0} ERROR: {1}" -f (Get-Date -Format 's'), $_.Exception.Message) } catch { }
} finally {
    try { Stop-Transcript | Out-Null } catch { }
}

$code = 1
if ($ok) { $code = 0 }
try { Add-Content -Path $status -Value ("{0} exit={1}" -f (Get-Date -Format 's'), $code) } catch { }
exit $code
