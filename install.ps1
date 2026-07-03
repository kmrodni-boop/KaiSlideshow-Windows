<#
Installs KaiSlideshow for the current Windows user:
  - installs Python (via winget) if it isn't found
  - creates an isolated virtual environment and installs PySide6 + the app into it
  - installs a Start Menu shortcut
  - adds a dedicated "KaiSlideshow" entry to the right-click menu in Explorer for
    one or more selected image files, and for one or more selected folders
    (including right-clicking empty space inside a folder to use that folder)
  - registers the app in the "Open with" list for image files

Nothing is installed system-wide, no admin rights are required: everything
goes under the current user's profile (HKCU + %LOCALAPPDATA%/%APPDATA%).
#>

param(
    [switch]$Yes
)

$ErrorActionPreference = "Stop"

$RepoDir    = Split-Path -Parent $MyInvocation.MyCommand.Path
$AppDataDir = Join-Path $env:LOCALAPPDATA "KaiSlideshow"
$VenvDir    = Join-Path $AppDataDir "venv"
$IconSrc    = Join-Path $RepoDir "packaging\icons\kaislideshow.ico"
$IconDst    = Join-Path $AppDataDir "kaislideshow.ico"
$ExePath    = Join-Path $VenvDir "Scripts\kaislideshow.exe"

$ImageExtensions = @(".jpg", ".jpeg", ".png", ".webp", ".bmp", ".gif", ".tif", ".tiff")

function Confirm-Action {
    param([string]$Message)
    if ($Yes) { return $true }
    $reply = Read-Host "$Message [y/N]"
    return $reply -match '^[Yy]'
}

function Update-SessionPath {
    # Pull the freshest Machine + User PATH into this process, so a Python
    # install done moments ago by winget is picked up without reopening the shell.
    $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $user    = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machine;$user"
}

Write-Host "== KaiSlideshow installer =="

# ------------------------------------------------------------------ python
$pythonLauncher = $null
$pythonArgs = @()

$py3 = Get-Command py -ErrorAction SilentlyContinue
if ($py3) {
    & py -3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)" 2>$null
    if ($LASTEXITCODE -eq 0) { $pythonLauncher = "py"; $pythonArgs = @("-3") }
}
if (-not $pythonLauncher) {
    $pyCmd = Get-Command python -ErrorAction SilentlyContinue
    if ($pyCmd) {
        & python -c "import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)" 2>$null
        if ($LASTEXITCODE -eq 0) { $pythonLauncher = "python"; $pythonArgs = @() }
    }
}

if (-not $pythonLauncher) {
    Write-Host "Fant ikke Python 3.9+ i PATH."
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget -and (Confirm-Action "Installere Python via winget na?")) {
        winget install -e --id Python.Python.3.12 --scope user --accept-package-agreements --accept-source-agreements
        Update-SessionPath
        $pyCmd = Get-Command python -ErrorAction SilentlyContinue
        if ($pyCmd) {
            & python -c "import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)" 2>$null
            if ($LASTEXITCODE -eq 0) { $pythonLauncher = "python"; $pythonArgs = @() }
        }
    }
    if (-not $pythonLauncher) {
        Write-Host "Kunne ikke finne/installere Python automatisk." -ForegroundColor Yellow
        Write-Host "Last ned og installer Python 3.9 eller nyere fra https://www.python.org/downloads/"
        Write-Host "(huk av 'Add python.exe to PATH' i installasjonsveiviseren), lukk denne terminalen,"
        Write-Host "apne en ny, og kjor install.ps1 pa nytt."
        exit 1
    }
}

Write-Host "Bruker Python: $(& $pythonLauncher @pythonArgs --version)"

# --------------------------------------------------------------- venv + deps
Write-Host "Oppretter/oppdaterer virtuelt miljo i $VenvDir ..."
New-Item -ItemType Directory -Force -Path $AppDataDir | Out-Null
& $pythonLauncher @pythonArgs -m venv $VenvDir

$venvPython = Join-Path $VenvDir "Scripts\python.exe"
& $venvPython -m pip install --upgrade pip wheel | Out-Null
Write-Host "Installerer KaiSlideshow og avhengigheter (PySide6) ..."
& $venvPython -m pip install --upgrade $RepoDir

if (-not (Test-Path $ExePath)) {
    Write-Host "Installasjonen feilet: fant ikke $ExePath" -ForegroundColor Red
    exit 1
}
Write-Host "Installerte $ExePath"

# --------------------------------------------------------------- icon
Copy-Item -Path $IconSrc -Destination $IconDst -Force
Write-Host "Installerte ikon: $IconDst"

# --------------------------------------------------------------- Start Menu shortcut
$startMenuDir = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"
$shortcutPath = Join-Path $startMenuDir "KaiSlideshow.lnk"
$wshShell = New-Object -ComObject WScript.Shell
$shortcut = $wshShell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = $ExePath
$shortcut.IconLocation = $IconDst
$shortcut.Description = "Fullskjerm lysbildeviser for bilder"
$shortcut.Save()
Write-Host "Installerte snarvei i Start-menyen."

# --------------------------------------------------------------- Explorer context menu
function Set-ContextMenuVerb {
    param(
        [string]$KeyPath,
        [string]$Label,
        [string]$CommandLine,
        [bool]$MultiSelect
    )
    New-Item -Path $KeyPath -Force | Out-Null
    Set-ItemProperty -Path $KeyPath -Name "(default)" -Value $Label
    Set-ItemProperty -Path $KeyPath -Name "Icon" -Value "$IconDst,0"
    if ($MultiSelect) {
        # "Player" tells Explorer to invoke the command once for the whole
        # selection (repeating %1 for each item) instead of once per file.
        Set-ItemProperty -Path $KeyPath -Name "MultiSelectModel" -Value "Player"
    }
    $cmdKey = Join-Path $KeyPath "command"
    New-Item -Path $cmdKey -Force | Out-Null
    Set-ItemProperty -Path $cmdKey -Name "(default)" -Value $CommandLine
}

# Right-click on one or more selected folders.
Set-ContextMenuVerb `
    -KeyPath "HKCU:\Software\Classes\Directory\shell\KaiSlideshow" `
    -Label "KaiSlideshow" `
    -CommandLine "`"$ExePath`" `"%1`"" `
    -MultiSelect $true

# Right-click on empty space inside a folder -> start slideshow with that folder.
Set-ContextMenuVerb `
    -KeyPath "HKCU:\Software\Classes\Directory\Background\shell\KaiSlideshow" `
    -Label "Start KaiSlideshow her" `
    -CommandLine "`"$ExePath`" `"%V`"" `
    -MultiSelect $false

# Right-click on one or more selected image files (one verb per extension,
# since Explorer's registry-based context menus don't support wildcard
# filtering across arbitrary file types without a compiled shell extension).
foreach ($ext in $ImageExtensions) {
    Set-ContextMenuVerb `
        -KeyPath "HKCU:\Software\Classes\SystemFileAssociations\$ext\shell\KaiSlideshow" `
        -Label "KaiSlideshow" `
        -CommandLine "`"$ExePath`" `"%1`"" `
        -MultiSelect $true
}
Write-Host "La til 'KaiSlideshow' i hoyreklikkmenyen for bilder og mapper."

# --------------------------------------------------------------- "Open with" registration
$appKey = "HKCU:\Software\Classes\Applications\kaislideshow.exe"
New-Item -Path $appKey -Force | Out-Null
Set-ItemProperty -Path $appKey -Name "FriendlyAppName" -Value "KaiSlideshow"
$appCmdKey = Join-Path $appKey "shell\open\command"
New-Item -Path $appCmdKey -Force | Out-Null
Set-ItemProperty -Path $appCmdKey -Name "(default)" -Value "`"$ExePath`" `"%1`""
$supportedTypesKey = Join-Path $appKey "SupportedTypes"
New-Item -Path $supportedTypesKey -Force | Out-Null
foreach ($ext in $ImageExtensions) {
    # Under SupportedTypes, the extension itself is the value *name*; the data is unused.
    Set-ItemProperty -Path $supportedTypesKey -Name $ext -Value ""
}
Write-Host "Registrerte KaiSlideshow i 'Apne med'-listen for bilder."

# --------------------------------------------------------------- PATH
$binDir = Join-Path $VenvDir "Scripts"
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -notlike "*$binDir*") {
    if (Confirm-Action "Legge til KaiSlideshow i PATH, sa 'kaislideshow' kan kjores fra terminalen?") {
        $newPath = if ($userPath) { "$userPath;$binDir" } else { $binDir }
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
        Write-Host "Lagt til $binDir i PATH. Apne en ny terminal for at det skal tre i kraft."
    }
}

Write-Host ""
Write-Host "== Ferdig! =="
Write-Host "Start via Start-menyen (KaiSlideshow), eller hoyreklikk pa bilder/mapper i"
Write-Host "Utforsker og velg KaiSlideshow. Hvis menyvalget ikke dukker opp med en gang,"
Write-Host "apne en ny Utforsker-fane."
