# HP LaserJet 1000 на Windows 11 x64

![build](https://github.com/Wiksent/hp-lj1000-win11/actions/workflows/build.yml/badge.svg)

Скрипты сборки, подписи и упаковки 64-битного драйвера для старого лазерного принтера
**HP LaserJet 1000** (2001 г., host-based, язык ZjStream).

Официального 64-битного драйвера не существует: HP выпускала только 32-битный драйвер для
Windows 2000/XP, а на x64 он не работает. Этот проект пересобирает открытый x64-драйвер
современным компилятором, подписывает пакет локальным сертификатом и собирает обычный
`.exe`-установщик.

> **Важно:** репозиторий содержит только скрипты и файлы конфигурации. Исходники драйвера
> здесь не публикуются — `build.ps1` клонирует их из upstream-проекта. Подробности и
> атрибуция — в [ATTRIBUTION.md](ATTRIBUTION.md).

## Что делает

- `build.ps1` — клонирует upstream, применяет крошечный патч совместимости и собирает
  `zjsdrv.dll` (OEM-плагин Unidrv, в пакете называется `zjsJBig.dll`) и `zjsmon.dll`
  (language monitor) компилятором MSVC из Visual Studio 2022 Build Tools.
- `package.ps1` — собирает пакет драйвера (`zjs.inf`, `zjs.gpd`, `zjs.ini`, DLL), генерирует
  каталог `New-FileCatalog`, подписывает его самоподписанным сертификатом и экспортирует
  сертификат для установки.
- `installer/build-installer.ps1` — упаковывает всё в один `.exe` через Inno Setup 6.

Готовый установщик ставит сертификат в доверенные, пакет в DriverStore, регистрирует драйвер,
создаёт очередь на USB-порту и печатает тестовую страницу.

## Проверено

На Windows 11 25H2 x64:

- драйвер собирается и устанавливается (`pnputil` + `Add-PrinterDriver`);
- Defender на пересобранные DLL не реагирует;
- тестовая страница формирует корректный ZjStream-поток (начинается с `JZJZ`);
- установщик проходит цикл «установка → удаление → установка».

Печать на бумаге проверяется на реальном принтере — в тестах участвовал только формируемый
поток данных.

## Сборка

Нужно:

- Windows 10/11 x64;
- [Visual Studio 2022 Build Tools](https://visualstudio.microsoft.com/downloads/) с workload
  «C++ Build Tools» и Windows SDK 10.0.26100 (WDK не требуется);
- PowerShell 5.1 или 7;
- для `.exe` — [Inno Setup 6](https://jrsoftware.org/isinfo.php).

```powershell
git clone https://github.com/Wiksent/hp-lj1000-win11.git
cd hp-lj1000-win11

.\build.ps1                 # клонирует upstream и собирает DLL в build\amd64
.\package.ps1               # собирает и подписывает пакет в dist\driver
.\installer\build-installer.ps1   # собирает dist\HP-LaserJet-1000-Setup.exe
```

Скрипты можно запускать без прав администратора. Права нужны только при установке драйвера.

## Установка

1. Подключить принтер по USB и включить.
2. Запустить `HP-LaserJet-1000-Setup.exe`, подтвердить UAC.
3. Дождаться тестовой страницы.

Если принтер подключён позже — запустить установщик ещё раз.

Подробности и типичные проблемы — в [docs/INSTALL.md](docs/INSTALL.md) и
[docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Совместимость

- Windows 10/11 x64 (драйвер — Windows x64, Unidrv);
- форматы: A4 (по умолчанию), Letter, Legal, A5;
- разрешение: 600×600 и 300×300 dpi;
- принтер: HP LaserJet 1000 (USB, Hardware ID `USBPRINT\Hewlett-Packardhp_La85C5`).

## Атрибуция

Проект основан на работе [hangyu1987/hplj1000x64](https://github.com/hangyu1987/hplj1000x64)
(исходники x64-драйвера) и на примере `Bitmap Driver` из Microsoft WDK (Unidrv OEM-плагин).
Полный список — в [ATTRIBUTION.md](ATTRIBUTION.md).

Скрипты и файлы этого репозитория распространяются по лицензии MIT (см. [LICENSE](LICENSE)),
кроме файлов, перечисленных в ATTRIBUTION.md.

## Дисклеймер

Проект не связан с HP и Microsoft. Драйвер не поддерживается производителем, поставляется
«как есть», без гарантий. Сертификат самоподписанный — устанавливайте его в доверенные
только если понимаете, что делаете. Используйте на свой риск.
