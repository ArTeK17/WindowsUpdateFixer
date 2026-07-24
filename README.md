# 🛠️ Windows Update Fixer


> A one-click PowerShell tool that automates the standard repair procedure for a broken, frozen, or crashing Windows Update — one of the most common complaints reported by Windows users.

![Platform](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0078D6?logo=windows&logoColor=white)
![Language](https://img.shields.io/badge/language-PowerShell-5391FE?logo=powershell&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)

---

## 📖 About The Project

Windows Update breaking itself is one of the most common — and most annoying — problems on Windows. Stuck downloads, endless "Checking for updates...", cryptic error codes, updates that fail over and over: the fix is almost always the same handful of steps (reset the update cache, restart the right services, re-register some DLLs, flush the network stack).

Instead of hunting down and manually running that checklist every time, **Windows Update Fixer** wraps the entire procedure into a single script with a simple menu, safe backups, and a full log of everything it did.

---

## ✨ Features

- 🩹 **Quick Repair** — stops the update services, backs up and resets the update cache, flushes Winsock/proxy, re-registers the required DLLs, restarts everything
- 🧰 **Full Repair** — everything above, plus `DISM /RestoreHealth` and `sfc /scannow` for deeper system image repair
- ⏪ **Restore mode** — undo the cache reset by restoring the automatic backup, in case the repair didn't fix things
- 🔐 **Self-elevating** — automatically relaunches itself with Administrator rights, no manual right-click needed
- 📝 **Full logging** — every action is timestamped and written to a `.log` file, so nothing happens silently
- 🖱️ **One-click launch** — a `.bat` launcher means no need to fight PowerShell's execution policy manually
- 🛡️ **Non-destructive** — nothing is ever deleted; old folders are renamed and kept until you choose to remove them

---

## 🧰 Technologies Used

| Tool | Purpose |
|---|---|
| **PowerShell** | Core logic: service management, file operations, system repair commands |
| **Batch (.bat)** | Lightweight double-click launcher that calls PowerShell with the right flags |
| **Windows Management APIs** (via `Stop-Service` / `Start-Service`) | Controlling the Windows Update, BITS, Cryptographic, and MSI Installer services |
| **DISM & SFC** | Built-in Windows tools for deeper system image and file integrity repair |
| **regsvr32** | Re-registering the DLLs Windows Update depends on |
| **netsh** | Resetting Winsock and the WinHTTP proxy configuration |
| **ps2exe** *(optional)* | Community PowerShell module to compile the script into a standalone `.exe` |

---

## 🧠 How It Was Built

The tool follows the well-known, commonly recommended troubleshooting sequence for Windows Update issues, packaged into a structured script instead of a manual checklist:

1. **Admin check** — the script checks if it's running elevated, and if not, relaunches itself with a UAC prompt using `Start-Process -Verb runas`
2. **Service control** — `wuauserv`, `cryptSvc`, `bits`, and `msiserver` are stopped so their files/folders can be safely touched
3. **Cache reset** — `SoftwareDistribution` and `catroot2` are renamed (not deleted) with a timestamp, so Windows regenerates clean versions on next start
4. **Network reset** — `netsh winsock reset` and `netsh winhttp reset proxy` clear out corrupted network configuration that can block update downloads
5. **DLL re-registration** — a loop runs `regsvr32 /s` over the ~30 DLLs Windows Update relies on
6. **Services restart** — everything is brought back online
7. **Optional deep repair** — `DISM /Online /Cleanup-Image /RestoreHealth` and `sfc /scannow` catch deeper system image corruption
8. **Logging layer** — every function writes color-coded console output *and* appends to a log file, so the whole run is auditable afterward
9. **Restore path** — a dedicated function scans for `.bak_*` folders and reverses the renaming if the fix didn't help

The whole thing is wrapped in a simple console menu (`Show-Menu`) so there's no need to remember command-line flags.

---

## 📚 What I Learned

- 🔍 How Windows Update actually breaks under the hood — it's rarely one single cause, it's usually a **combination** of a stale cache, a broken DLL registration, and a corrupted network stack
- ⚙️ How to control Windows services programmatically with `Stop-Service` / `Start-Service`, and how to handle the errors that come up when a service is already stopped or locked
- 🔐 How **self-elevation** works in PowerShell (`Start-Process -Verb runas`) — letting a script request Administrator rights on its own instead of asking the user to right-click
- 💾 The value of **non-destructive design**: renaming instead of deleting means a "repair" can always be undone, which matters a lot when the tool touches system folders
- 🗂️ How to structure a small project for GitHub properly — `README`, `LICENSE`, `.gitignore`, and a launcher so non-technical users aren't scared off by execution-policy errors
- 📦 That a `.ps1` isn't "double-click friendly" by default (Windows opens it in Notepad!) — which is why the `.bat` launcher exists, and why tools like `ps2exe` exist for turning scripts into real `.exe` files

---

## 🚀 Getting Started

### Requirements
- Windows 10 or Windows 11
- Administrator rights (the script handles the elevation prompt itself)

### Installation

```bash
git clone https://github.com/<your-username>/windows-update-fixer.git
```

Or just click **Code → Download ZIP** on GitHub.

### Usage

1. Double-click **`Launch-FixWindowsUpdate.bat`**
2. Accept the Administrator (UAC) prompt
3. Pick an option from the menu:

```
===============================================
   Windows Update Fixer
===============================================
 1. Quick repair (services + cache + network)
 2. Full repair (+ DISM and SFC, slower)
 3. Restore backed-up cache folders
 4. Quit
===============================================
```

4. Restart your computer once the repair finishes
5. Try Windows Update again

### Building a standalone `.exe` (optional)

```powershell
Install-Module ps2exe -Scope CurrentUser
Invoke-ps2exe .\Fix-WindowsUpdate.ps1 .\WindowsUpdateFixer.exe -iconFile icon.ico -requireAdmin
```

---

## ⚠️ Disclaimer

This tool modifies system-level components: Windows services, the update cache, DLL registrations, and network settings. It follows standard, widely-documented Windows Update troubleshooting steps, but as with anything that touches the system:

- Use it with an understanding of what it changes
- Nothing is deleted — renamed folders are kept as backups and can be restored via menu option `3`
- Provided **as-is**, with no warranty. Use at your own risk

---

## 🗺️ Possible Future Improvements

- [ ] GUI version (WPF or WinForms) instead of console menu
- [ ] Scheduled/automatic health checks
- [ ] GitHub Actions workflow to auto-build the `.exe` on every release
- [ ] Support for Windows Server editions

---

## 📄 License

Distributed under the **MIT License**. See [`LICENSE`](LICENSE) for details.

---

## 🙌 Contributing

Issues and pull requests are welcome — if you hit a Windows Update scenario this doesn't cover, feel free to open an issue.
