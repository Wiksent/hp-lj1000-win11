# Установка

## Требования

- Windows 10 или Windows 11, **64-бит**;
- принтер HP LaserJet 1000, подключённый по USB;
- права администратора;
- выключенный режим «Защищённая печать Windows» (см. TROUBLESHOOTING.md).

## Вариант 1: готовый .exe (рекомендуется)

1. Подключить принтер к USB и включить его.
2. Запустить `HP-LaserJet-1000-Setup.exe`, подтвердить UAC.
3. Дождаться тестовой страницы.

Если принтер подключён позже — запустить установщик ещё раз: он найдёт принтер и создаст
очередь.

Тихая установка (для проверки):

```
HP-LaserJet-1000-Setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
```

## Вариант 2: вручную из собранного пакета

```powershell
# 1. сертификат в доверенные
certutil -addstore -f Root dist\hp1000-rebuild.cer
certutil -addstore -f TrustedPublisher dist\hp1000-rebuild.cer

# 2. пакет в DriverStore
pnputil /add-driver dist\driver\zjs.inf /install

# 3. драйвер (путь oemNN.inf взять из вывода pnputil)
Add-PrinterDriver -Name "HP LaserJet 1000" -InfPath C:\Windows\INF\oemNN.inf

# 4. очередь на USB-порту (номер порта посмотреть в Get-PrinterPort)
Add-Printer -Name "HP LaserJet 1000" -DriverName "HP LaserJet 1000" -PortName USB001
```

## Удаление

`Uninstall.cmd` рядом с установщиком — или «Установка и удаление программ» →
«HP LaserJet 1000 (x64)».

Деинсталлятор удаляет очереди, драйвер, пакет из хранилища и сертификат из доверенных.

## Логи

- `%ProgramData%\HP_LJ1000_install.log` — установка драйвера;
- `%ProgramData%\HP_LJ1000_uninstall.log` — удаление;
- `%ProgramData%\HP_LJ1000_status.txt` — код завершения пост-шага установки;
- журнал установщика: `%ProgramData%\hp-setup*.log` (если запускали с `/LOG=`).
