# HolaDock

**HolaDock** is a proprietary, ultra-low-resource native Windows workspace dock and Floating-First GlazeWM suite built with Rust and Win32 Direct2D for Windows 10/11 users to replace heavy WebView2 status bars like Zebar and GlazeBar (`2.36 MB` private RAM, `0.0%` idle CPU).

**Website & Interactive Simulator:** https://holadock.vercel.app  
**Comparison & Migration Guide:** https://holadock.vercel.app/vs-zebar  
**Documentation:** https://holadock.vercel.app/docs  
**Changelog:** https://holadock.vercel.app/changelog  
**Author:** Belal Waheed (Hola Systems)

> **Proprietary Software — Personal Non-Commercial Use Only**  
> This repository distributes compiled Windows binaries and portable configuration templates only. Source code is private. Use is strictly governed by [LICENSE-EULA.txt](LICENSE-EULA.txt): you may download and run unmodified binaries on your personal non-commercial Windows computers, and you may **not** modify, redistribute, mirror, rebrand, or resell them.

---

## Measured Benchmark Comparison (Windows 11, 1920x1080 @ 125% DPI, GlazeWM 3.10.1)

| Dock / Status Bar | Private RAM | Idle CPU | Binary / Runtime | Processes |
| :--- | :--- | :--- | :--- | :--- |
| **HolaDock (Rust + Direct2D WIC)** | **2.36 MB** | **0.0%** | **~689 KB native** | **1 process** |
| AutoHotkey v2 GDI+ Overlay | 5 - 10 MB | 0.0 - 0.2% | 1.65 MB + runtime | 1 script process |
| Zebar / GlazeBar (WebView2) | 80 - 160 MB | 0.2 - 1.5% | WebView2 + widget pack | 5+ Edge processes |

---

## Quick Install (Fresh Windows 11 PC with GlazeWM 3.10+)

Install the full Portable Suite (`HolaDock.exe`, `hola-dev.exe`, and Floating-First `config.yaml`) with automatic SHA-256 checksum verification and timestamped GlazeWM config backup:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/belal-waheed/holadock-releases/main/Install.ps1))) -WithAutoHotkey
```

Or install **HolaDock.exe** only without modifying your existing `~/.glzr/glazewm/config.yaml`:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/belal-waheed/holadock-releases/main/Install.ps1))) -DockOnly
```

---

## Core Capabilities

- **3px Edge HotStrip Auto-Hide:** Drag the grip dots within `24px` of any monitor or taskbar `rcWork` boundary (including vertical taskbars) to collapse into an `alpha = 1/255` trigger strip that reveals smoothly in `150ms`.
- **Non-Stealing Focus (`WS_EX_NOACTIVATE`):** Switch, send silently (`Middle-Click`), or move+follow (`Right-Click` / `Shift+Click`) workspaces without stealing focus from elevated windows.
- **FullscreenGuard:** Blocks accidental edge reveals during native `F11` games or full-screen video while keeping `Alt+F` taskbar-safe zoom responsive.
- **Floating-First GlazeWM + `hola-dev.exe`:** Ships portable defaults under [`configs/portable/`](configs/portable/) with `Alt+T` opt-in tiling, dynamic `Alt+F` zoom, Volume/Brightness OSD, and a `Win + `` Shortcut HUD.

---

## Frequently Asked Questions

- **Why does HolaDock use 2.36 MB RAM instead of 80-160 MB?** It renders directly to a 32-bit premultiplied DIBSection via Direct2D software WIC bitmaps with zero Chromium or Electron processes.
- **Does it respect vertical Windows taskbars?** Yes, snapping reads per-monitor `GetMonitorInfoW` `rcWork` bounds so it hugs docked taskbars cleanly.
- **Can I uninstall cleanly?** Yes — run [`Uninstall.ps1`](Uninstall.ps1) to remove installed binaries and restore backed-up GlazeWM configuration files.
