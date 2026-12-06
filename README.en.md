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
  <a href="README.md">Русский</a> · <b>English</b> · <a href="docs/INSTALL.md">Install</a> · <a href="docs/TROUBLESHOOTING.md">Troubleshooting</a> · <a href="ATTRIBUTION.md">Attribution</a>
</p>

---

The HP LaserJet 1000 is a 2001 laser printer that only speaks **ZjStream** and never got a
64-bit driver — HP shipped a 32-bit Windows 2000/XP driver only. This project rebuilds the
open x64 driver with a modern toolchain, signs the driver package with a local certificate and
packages it into a regular `.exe` installer — **no clock tricks, no disabling Defender**.

> This repository contains build/packaging scripts only. The driver sources are not
> redistributed: `build.ps1` clones them from the upstream project. See
> [ATTRIBUTION.md](ATTRIBUTION.md).

## Download

| | |
|---|---|
| **Installer** | [HP-LaserJet-1000-Setup.exe](https://github.com/Wiksent/hp-lj1000-win11/releases/latest) (≈2.1 MB, Windows 10/11 x64) |
| **What it does** | certificate → DriverStore → driver → USB queue → test page |
| **Uninstall** | Apps & features → HP LaserJet 1000 (x64) |

The installer is built in GitHub Actions from a tag (`v*`); the SHA256 is published in the
release notes.

## Features

| | |
|---|---|
| **Paper sizes** | A4 (default), Letter, Legal, A5 |
| **Resolution** | 600×600 and 300×300 dpi |
| **Printing** | monochrome laser, ZjStream |
| **Driver** | Unidrv OEM plug-in + language monitor (PJL/status) |
| **Signing** | self-signed certificate, installed into trusted stores by the installer |
| **Compatibility** | Windows 10/11 x64, Hardware ID `USBPRINT\Hewlett-Packardhp_La85C5` |

## How it works

```mermaid
flowchart LR
    A[Application] --> B[GDI]
    B --> C[Unidrv + GPD]
    C --> D["zjsdrv.dll<br/>OEM plugin"]
    D --> E["ZjStream<br/>(JBIG)"]
    E --> F["zjsmon.dll<br/>language monitor"]
    F --> G[USB]
    G --> H[HP LaserJet 1000]
```

- `build.ps1` — clones upstream, applies a 2-line compatibility patch, builds `zjsdrv.dll`
  (shipped as `zjsJBig.dll`) and `zjsmon.dll` with MSVC.
- `package.ps1` — assembles the driver package, generates the catalog with `New-FileCatalog`
  and signs it.
- `installer/build-installer.ps1` — packs everything into a single `.exe` (Inno Setup 6).

## Install

1. Connect the printer over USB and power it on.
2. Run `HP-LaserJet-1000-Setup.exe`, confirm UAC.
3. Wait for the test page.

If the printer is connected later, run the installer again — it will detect it and create the
queue. Silent mode:

```powershell
HP-LaserJet-1000-Setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
```

## Build from source

Requirements: Windows 10/11 x64, [Visual Studio 2022 Build Tools](https://visualstudio.microsoft.com/downloads/)
(C++ Build Tools + Windows SDK 10.0.26100), PowerShell 5.1/7, [Inno Setup 6](https://jrsoftware.org/isinfo.php)
for the `.exe`.

```powershell
git clone https://github.com/Wiksent/hp-lj1000-win11.git
cd hp-lj1000-win11

.\build.ps1                        # upstream + patch + compile → build\amd64
.\package.ps1                      # package + catalog + signature → dist\driver
.\installer\build-installer.ps1    # installer → dist\HP-LaserJet-1000-Setup.exe
```

No administrator rights are needed for building.

## Verified

- Windows 11 25H2 x64: install, uninstall and reinstall succeed;
- the test page produces a valid ZjStream stream (starts with `JZJZ`);
- Defender does not flag the rebuilt DLLs (unlike the old 2011 binaries).

## Troubleshooting

- `Error 5: Access denied` while creating `is-*.tmp` → the file has a Low integrity label;
  copy the `.exe` to Downloads or run `icacls <file> /setintegritylevel Medium`.
- "Windows protected print mode" enabled → disable it, V3 drivers cannot install otherwise.
- SmartScreen "Unknown publisher" → More info → Run anyway.

Full list: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Attribution

Based on [hangyu1987/hplj1000x64](https://github.com/hangyu1987/hplj1000x64) (x64 driver
sources) and the Microsoft WDK `Bitmap Driver` sample. See [ATTRIBUTION.md](ATTRIBUTION.md)
for details and license scope.

## Disclaimer

Not affiliated with HP or Microsoft. The driver is unsupported by the vendor and provided
"as is", without warranty. The certificate is self-signed — only trust it if you understand
what you are doing. Use at your own risk.
