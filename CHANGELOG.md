# Changelog

Формат — [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/),
версии — [SemVer](https://semver.org/lang/ru/).

## [1.4.0] — 2026-12-06

### Добавлено

- Пересборка x64-драйвера (upstream `hangyu1987/hplj1000x64`) современным MSVC
  (VS 2022 Build Tools + Windows SDK 10.0.26100) — без WDK 7600 и `setenv.bat`.
- Патч совместимости `patches/0001-modern-msvc-includes.patch` (`WINDDIUI.H`, `COMPSTUI.H`,
  сборка с `/DKERNEL_MODE`).
- Переработанный `zjs.inf`: драйвер «HP LaserJet 1000», `DriverVer`, только x64.
- Форматы бумаги Letter, Legal, A5 в `zjs.gpd` (было только A4).
- `package.ps1`: сборка пакета, генерация каталога `New-FileCatalog`, подпись
  самоподписанным сертификатом, экспорт `.cer`.
- Установщик Inno Setup: сертификат в доверенные, `pnputil`, `Add-PrinterDriver`, очередь на
  USB-порту, тестовая страница, запись в «Установку и удаление программ», деинсталлятор.
- Диагностика установки: `%ProgramData%\HP_LJ1000_status.txt`, лог пост-шага.
- Документация: `docs/INSTALL.md`, `docs/TROUBLESHOOTING.md`, `ATTRIBUTION.md`.
- GitHub Actions: сборка на `windows-latest`, артефакт и релиз по тегу `v*`.

### Проверено

- Windows 11 25H2 x64: установка, удаление, повторная установка;
- тестовая страница формирует ZjStream (`JZJZ`);
- Defender не детектирует пересобранные DLL.
