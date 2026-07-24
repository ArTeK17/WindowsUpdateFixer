<#
.SYNOPSIS
    Fix-WindowsUpdate.ps1 - Repare les blocages/plantages de Windows Update

.DESCRIPTION
    Automatise la procedure standard de reparation de Windows Update :
      - Arret des services concernes
      - Sauvegarde puis renommage des dossiers de cache (SoftwareDistribution, Catroot2)
      - Reinitialisation de Winsock et du proxy WinHTTP
      - Re-enregistrement des DLL systeme utilisees par Windows Update
      - Redemarrage des services
      - (Optionnel) DISM /RestoreHealth + SFC /scannow

    Un mode "Restore" permet d'annuler le renommage des dossiers de cache
    si la reparation ne resout pas le probleme.

.NOTES
    Doit etre execute avec des droits Administrateur.
    Auteur : Outil communautaire, libre de droits (MIT).
#>

# ============================================================
#  0. Verification des droits administrateur
# ============================================================
function Test-Admin {
    $currentUser = New-Object Security.Principal.WindowsPrincipal(
        [Security.Principal.WindowsIdentity]::GetCurrent()
    )
    return $currentUser.IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)
}

if (-not (Test-Admin)) {
    Write-Host "Ce script necessite les droits Administrateur. Relance en cours..." -ForegroundColor Yellow
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "powershell.exe"
    $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $psi.Verb = "runas"
    try {
        [System.Diagnostics.Process]::Start($psi) | Out-Null
    } catch {
        Write-Host "Elevation refusee. Le script va se fermer." -ForegroundColor Red
    }
    exit
}

# ============================================================
#  1. Configuration & logging
# ============================================================
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$LogFile   = Join-Path $ScriptDir "WindowsUpdateFixer_$Timestamp.log"

$SoftwareDistPath = "$env:WINDIR\SoftwareDistribution"
$Catroot2Path     = "$env:WINDIR\System32\catroot2"
$SoftwareDistBak  = "$SoftwareDistPath.bak_$Timestamp"
$Catroot2Bak      = "$Catroot2Path.bak_$Timestamp"

$Services = @("wuauserv", "cryptSvc", "bits", "msiserver")

$DllsToRegister = @(
    "atl.dll","urlmon.dll","mshtml.dll","shdocvw.dll","browseui.dll",
    "jscript.dll","vbscript.dll","scrrun.dll","msxml.dll","msxml3.dll",
    "msxml6.dll","actxprxy.dll","softpub.dll","wintrust.dll","dssenh.dll",
    "rsaenh.dll","gpkcsp.dll","sccbase.dll","slbcsp.dll","cryptdlg.dll",
    "oleaut32.dll","ole32.dll","shell32.dll","initpki.dll","wuapi.dll",
    "wuaueng.dll","wucltui.dll","wups.dll","wups2.dll","wuwebv.dll",
    "qmgr.dll","qmgrprxy.dll"
)

function Write-Log {
    param([string]$Message, [string]$Color = "White")
    $line = "[{0}] {1}" -f (Get-Date -Format "HH:mm:ss"), $Message
    Write-Host $line -ForegroundColor $Color
    Add-Content -Path $LogFile -Value $line
}

# ============================================================
#  2. Fonctions de reparation
# ============================================================
function Stop-WUServices {
    Write-Log "Arret des services Windows Update..." "Cyan"
    foreach ($svc in $Services) {
        try {
            Stop-Service -Name $svc -Force -ErrorAction Stop
            Write-Log "  - $svc arrete." "Green"
        } catch {
            Write-Log "  - Impossible d'arreter $svc (peut-etre deja arrete) : $($_.Exception.Message)" "Yellow"
        }
    }
}

function Start-WUServices {
    Write-Log "Redemarrage des services Windows Update..." "Cyan"
    foreach ($svc in $Services) {
        try {
            Start-Service -Name $svc -ErrorAction Stop
            Write-Log "  - $svc demarre." "Green"
        } catch {
            Write-Log "  - Impossible de demarrer $svc : $($_.Exception.Message)" "Red"
        }
    }
}

function Backup-AndRename-Folder {
    param([string]$Source, [string]$Backup)
    if (Test-Path $Source) {
        try {
            Rename-Item -Path $Source -NewName (Split-Path $Backup -Leaf) -ErrorAction Stop
            Write-Log "  - $Source renomme en $(Split-Path $Backup -Leaf)" "Green"
        } catch {
            Write-Log "  - Echec du renommage de $Source : $($_.Exception.Message)" "Red"
        }
    } else {
        Write-Log "  - $Source introuvable, etape ignoree." "Yellow"
    }
}

function Reset-Cache {
    Write-Log "Sauvegarde et reinitialisation du cache Windows Update..." "Cyan"
    Backup-AndRename-Folder -Source $SoftwareDistPath -Backup $SoftwareDistBak
    Backup-AndRename-Folder -Source $Catroot2Path -Backup $Catroot2Bak
}

function Reset-NetworkStack {
    Write-Log "Reinitialisation de Winsock et du proxy WinHTTP..." "Cyan"
    try {
        netsh winsock reset | Out-Null
        netsh winhttp reset proxy | Out-Null
        Write-Log "  - Winsock et proxy WinHTTP reinitialises." "Green"
    } catch {
        Write-Log "  - Erreur reseau : $($_.Exception.Message)" "Red"
    }
}

function Register-WUDlls {
    Write-Log "Re-enregistrement des DLL systeme (cela peut prendre une minute)..." "Cyan"
    $system32 = "$env:WINDIR\System32"
    foreach ($dll in $DllsToRegister) {
        $path = Join-Path $system32 $dll
        if (Test-Path $path) {
            try {
                Start-Process -FilePath "regsvr32.exe" -ArgumentList "/s `"$path`"" -Wait -WindowStyle Hidden
            } catch {
                Write-Log "  - Echec pour $dll : $($_.Exception.Message)" "Yellow"
            }
        }
    }
    Write-Log "  - Re-enregistrement termine." "Green"
}

function Invoke-SystemRepair {
    Write-Log "Lancement de DISM /RestoreHealth (peut prendre plusieurs minutes)..." "Cyan"
    try {
        Start-Process -FilePath "DISM.exe" -ArgumentList "/Online /Cleanup-Image /RestoreHealth" -Wait -NoNewWindow
        Write-Log "  - DISM termine." "Green"
    } catch {
        Write-Log "  - Erreur DISM : $($_.Exception.Message)" "Red"
    }

    Write-Log "Lancement de SFC /scannow (peut prendre plusieurs minutes)..." "Cyan"
    try {
        Start-Process -FilePath "sfc.exe" -ArgumentList "/scannow" -Wait -NoNewWindow
        Write-Log "  - SFC termine." "Green"
    } catch {
        Write-Log "  - Erreur SFC : $($_.Exception.Message)" "Red"
    }
}

function Restore-BackedUpFolders {
    Write-Log "Recherche de sauvegardes a restaurer..." "Cyan"
    $backups = Get-ChildItem -Path $env:WINDIR -Directory -Filter "SoftwareDistribution.bak_*" -ErrorAction SilentlyContinue
    $backups += Get-ChildItem -Path "$env:WINDIR\System32" -Directory -Filter "catroot2.bak_*" -ErrorAction SilentlyContinue

    if ($backups.Count -eq 0) {
        Write-Log "Aucune sauvegarde trouvee." "Yellow"
        return
    }

    Stop-WUServices
    foreach ($b in $backups) {
        $target = $b.FullName -replace '\.bak_.*$', ''
        if (Test-Path $target) {
            Write-Log "  - $target existe deja, restauration ignoree pour cet element." "Yellow"
            continue
        }
        try {
            Rename-Item -Path $b.FullName -NewName (Split-Path $target -Leaf) -ErrorAction Stop
            Write-Log "  - $($b.FullName) restaure vers $target" "Green"
        } catch {
            Write-Log "  - Echec de restauration pour $($b.FullName) : $($_.Exception.Message)" "Red"
        }
    }
    Start-WUServices
}

# ============================================================
#  3. Menu principal
# ============================================================
function Show-Menu {
    Clear-Host
    Write-Host "==============================================="
    Write-Host "   Windows Update Fixer"
    Write-Host "==============================================="
    Write-Host " 1. Reparation rapide (services + cache + reseau)"
    Write-Host " 2. Reparation complete (+ DISM et SFC, plus long)"
    Write-Host " 3. Restaurer les dossiers de cache sauvegardes"
    Write-Host " 4. Quitter"
    Write-Host "==============================================="
}

do {
    Show-Menu
    $choice = Read-Host "Choix"
    switch ($choice) {
        "1" {
            Write-Log "=== Debut : Reparation rapide ===" "Magenta"
            Stop-WUServices
            Reset-Cache
            Reset-NetworkStack
            Register-WUDlls
            Start-WUServices
            Write-Log "=== Reparation rapide terminee. Redemarre l'ordinateur puis reessaie Windows Update. ===" "Magenta"
            Read-Host "Appuie sur Entree pour revenir au menu"
        }
        "2" {
            Write-Log "=== Debut : Reparation complete ===" "Magenta"
            Stop-WUServices
            Reset-Cache
            Reset-NetworkStack
            Register-WUDlls
            Start-WUServices
            Invoke-SystemRepair
            Write-Log "=== Reparation complete terminee. Redemarre l'ordinateur puis reessaie Windows Update. ===" "Magenta"
            Read-Host "Appuie sur Entree pour revenir au menu"
        }
        "3" {
            Write-Log "=== Debut : Restauration ===" "Magenta"
            Restore-BackedUpFolders
            Write-Log "=== Restauration terminee. ===" "Magenta"
            Read-Host "Appuie sur Entree pour revenir au menu"
        }
        "4" {
            Write-Log "Fermeture du programme." "Cyan"
        }
        default {
            Write-Host "Choix invalide." -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
    }
} while ($choice -ne "4")
