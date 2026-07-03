<#
Removes everything install.ps1 created for the current user:
  - the venv/app data folder under %LOCALAPPDATA%\KaiSlideshow
  - the Start Menu shortcut
  - the Explorer right-click entries and "Open with" registration
  - the PATH entry, if one was added

Settings in %APPDATA%\kaislideshow\settings.json are kept (delete manually if desired).
#>

$ErrorActionPreference = "Continue"

$AppDataDir = Join-Path $env:LOCALAPPDATA "KaiSlideshow"
$VenvDir    = Join-Path $AppDataDir "venv"

Write-Host "== Avinstallerer KaiSlideshow =="

# --------------------------------------------------------------- Explorer context menu
Remove-Item -Path "HKCU:\Software\Classes\Directory\shell\KaiSlideshow" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "HKCU:\Software\Classes\Directory\Background\shell\KaiSlideshow" -Recurse -Force -ErrorAction SilentlyContinue

$imageExtensions = @(".jpg", ".jpeg", ".png", ".webp", ".bmp", ".gif", ".tif", ".tiff")
foreach ($ext in $imageExtensions) {
    Remove-Item -Path "HKCU:\Software\Classes\SystemFileAssociations\$ext\shell\KaiSlideshow" -Recurse -Force -ErrorAction SilentlyContinue
}

Remove-Item -Path "HKCU:\Software\Classes\Applications\kaislideshow.exe" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Fjernet hoyreklikkmeny og 'Apne med'-registrering."

# --------------------------------------------------------------- Start Menu shortcut
$shortcutPath = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\KaiSlideshow.lnk"
Remove-Item -Path $shortcutPath -Force -ErrorAction SilentlyContinue
Write-Host "Fjernet snarvei i Start-menyen."

# --------------------------------------------------------------- PATH
$binDir = Join-Path $VenvDir "Scripts"
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -like "*$binDir*") {
    $newPath = ($userPath -split ';' | Where-Object { $_ -and $_ -ne $binDir }) -join ';'
    [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    Write-Host "Fjernet KaiSlideshow fra PATH."
}

# --------------------------------------------------------------- app data (venv, icon)
Remove-Item -Path $AppDataDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Fjernet $AppDataDir"

Write-Host ""
Write-Host "== KaiSlideshow er avinstallert =="
Write-Host "Innstillingsfilen i $env:APPDATA\kaislideshow er beholdt (slett manuelt om onskelig)."
