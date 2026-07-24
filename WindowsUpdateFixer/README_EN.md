# Windows Update Fixer

🇫🇷 [Lire en français](README.md)

A small tool that automates the standard repair procedure for **Windows Update** when it gets stuck, crashes, or refuses to download/install updates. This is one of the most commonly reported Windows issues.

## What it does

1. **Stops** the services involved in Windows Update (`wuauserv`, `cryptSvc`, `bits`, `msiserver`)
2. **Backs up and renames** the corrupted cache folders (`SoftwareDistribution`, `catroot2`) — Windows automatically recreates clean versions
3. **Resets** Winsock and the WinHTTP proxy
4. **Re-registers** the system DLLs used by Windows Update
5. **Restarts** the services
6. *(Optional full mode)* Runs `DISM /RestoreHealth` and `sfc /scannow` to repair the system image

A **Restore** mode lets you undo the folder renaming if needed.

All actions are logged to a `WindowsUpdateFixer_<date>.log` file created next to the script, so you keep a record of what was done.

## Requirements

- Windows 10 or Windows 11
- Administrator rights (the script automatically relaunches itself with elevation if needed)

## Usage

1. Download this repository (**Code > Download ZIP** button, or `git clone`)
2. Double-click **`Launch-FixWindowsUpdate.bat`**
3. Accept the Administrator (UAC) prompt if it appears
4. Choose an option from the menu:
   - `1` Quick repair (recommended as a first try)
   - `2` Full repair (longer, includes DISM/SFC)
   - `3` Restore backed-up folders if the repair didn't help
5. Restart the computer after a repair, then try Windows Update again

## Disclaimer

This script modifies system components (services, update cache, network registry). It follows the standard troubleshooting steps commonly recommended for Windows Update, but as with any tool that touches the system:

- Use it with awareness of what it does
- A backup of renamed folders is kept automatically (nothing is deleted), and can be restored via menu option 3
- No warranty is provided; use at your own risk

## Building a real `.exe`

The script is provided as PowerShell (`.ps1`) + a launcher (`.bat`), which works natively on Windows with nothing to install. If you'd like to package a single `.exe` for your GitHub release, you can use the **[ps2exe](https://github.com/MScholtes/PS2EXE)** module:

```powershell
Install-Module ps2exe -Scope CurrentUser
Invoke-ps2exe .\Fix-WindowsUpdate.ps1 .\WindowsUpdateFixer.exe -iconFile icon.ico -requireAdmin
```

This generates a standalone `.exe` you can attach to a GitHub **Release**.

## License

MIT — free to use, modify, and redistribute.
