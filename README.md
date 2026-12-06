<p align="center">
  <img src="docs/banner.svg" alt="HP LaserJet 1000 — 64-bit driver for Windows 10/11" width="100%">
</p>

<p align="center">
  <a href="https://github.com/Wiksent/hp-lj1000-win11/releases/latest"><img src="https://img.shields.io/github/v/release/Wiksent/hp-lj1000-win11?label=release&color=2ea043" alt="release"></a>
  <a href="https://github.com/Wiksent/hp-lj1000-win11/actions/workflows/build.yml"><img src="https://github.com/Wiksent/hp-lj1000-win11/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/platform-Windows%2010%2F11%20x64-0078D6" alt="platform">
  <img src="https://img.shields.io/github/license/Wiksent/hp-lj1000-win11" alt="license">
  <img src="https://img.shields.io/badge/tested-Windows%2011%2025H2-2ea043" alt="tested">
</p>

<p align="center">
  <b>Русский</b> · <a href="README.en.md">English</a> · <a href="docs/INSTALL.md">Установка</a> · <a href="docs/TROUBLESHOOTING.md">Проблемы</a> · <a href="ATTRIBUTION.md">Атрибуция</a>
</p>

---

HP LaserJet 1000 — лазерный принтер 2001 года, который понимает только **ZjStream** и не имеет
64-битного драйвера: HP выпускала драйвер лишь для Windows 2000/XP (32-бит). Этот проект
пересобирает открытый x64-драйвер современным компилятором, подписывает пакет локальным
сертификатом и собирает обычный `.exe`-установщик — **без перевода часов и без отключения
Defender**.

> Репозиторий содержит только скрипты и файлы конфигурации. Исходники драйвера не
> публикуются: `build.ps1` клонирует их из upstream-проекта. Подробности — в
> [ATTRIBUTION.md](ATTRIBUTION.md).

## Скачать

| | |
|---|---|
| **Установщик** | [HP-LaserJet-1000-Setup.exe](https://github.com/Wiksent/hp-lj1000-win11/releases/latest) (≈2,1 МБ, Windows 10/11 x64) |
| **Что делает** | сертификат → DriverStore → драйвер → очередь на USB → тестовая страница |
| **Удаление** | «Установка и удаление программ» → HP LaserJet 1000 (x64) |

Установщик собирается в GitHub Actions из тега (`v*`) — хеш SHA256 публикуется в описании
релиза.

## Возможности

| | |
|---|---|
| **Форматы** | A4 (по умолчанию), Letter, Legal, A5 |
| **Разрешение** | 600×600 и 300×300 dpi |
| **Печать** | ч/б лазерная, ZjStream |
| **Драйвер** | Unidrv OEM-плагин + language monitor (PJL/статус) |
| **Подпись** | самоподписанный сертификат, установщик добавляет его в доверенные |
| **Совместимость** | Windows 10/11 x64, Hardware ID `USBPRINT\Hewlett-Packardhp_La85C5` |

## Как это работает

```mermaid
flowchart LR
    A[Приложение] --> B[GDI]
    B --> C[Unidrv + GPD]
    C --> D["zjsdrv.dll<br/>OEM-плагин"]
    D --> E["ZjStream<br/>(JBIG)"]
    E --> F["zjsmon.dll<br/>language monitor"]
    F --> G[USB]
    G --> H[HP LaserJet 1000]
```

- `build.ps1` — клонирует upstream, применяет 2-строчный патч совместимости и собирает
  `zjsdrv.dll` (в пакете — `zjsJBig.dll`) и `zjsmon.dll` компилятором MSVC.
- `package.ps1` — собирает пакет, генерирует каталог `New-FileCatalog` и подписывает его.
- `installer/build-installer.ps1` — упаковывает всё в один `.exe` (Inno Setup 6).

## Установка

1. Подключить принтер по USB и включить.
2. Запустить `HP-LaserJet-1000-Setup.exe`, подтвердить UAC.
3. Дождаться тестовой страницы.

Если принтер подключён позже — запустить установщик ещё раз: он найдёт принтер и создаст
очередь. Тихая установка:

```powershell
HP-LaserJet-1000-Setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
```

## Сборка из исходников

Нужно: Windows 10/11 x64, [Visual Studio 2022 Build Tools](https://visualstudio.microsoft.com/downloads/)
(C++ Build Tools + Windows SDK 10.0.26100), PowerShell 5.1/7, [Inno Setup 6](https://jrsoftware.org/isinfo.php)
для `.exe`.

```powershell
git clone https://github.com/Wiksent/hp-lj1000-win11.git
cd hp-lj1000-win11

.\build.ps1                        # upstream + патч + компиляция → build\amd64
.\package.ps1                      # пакет + каталог + подпись → dist\driver
.\installer\build-installer.ps1    # установщик → dist\HP-LaserJet-1000-Setup.exe
```

Права администратора для сборки не нужны.

## Проверено

- Windows 11 25H2 x64: установка, удаление, повторная установка — успешно;
- тестовая страница формирует ZjStream-поток (начинается с `JZJZ`);
- Defender на пересобранные DLL не реагирует (в отличие от старых бинарников 2011 г.).

## Частые проблемы

- `Ошибка 5: Отказано в доступе` при создании `is-*.tmp` → файл запущен из папки с Low-меткой;
  скопируйте `.exe` в «Загрузки» или выполните `icacls <файл> /setintegritylevel Medium`.
- Включён «Windows protected print mode» → выключите, иначе V3-драйвер не установится.
- SmartScreen «Неизвестный издатель» → «Подробнее» → «Выполнить всё равно».

Полный список — в [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Атрибуция

Основа — [hangyu1987/hplj1000x64](https://github.com/hangyu1987/hplj1000x64) (исходники
x64-драйвера) и пример `Bitmap Driver` из Microsoft WDK. Полный список, лицензии и границы
использования — в [ATTRIBUTION.md](ATTRIBUTION.md).

## Дисклеймер

Проект не связан с HP и Microsoft. Драйвер не поддерживается производителем, поставляется
«как есть», без гарантий. Сертификат самоподписанный — устанавливайте его в доверенные только
если понимаете, что делаете. Используйте на свой риск.
