# KaiSlideshow-Windows

A lightweight fullscreen image slideshow viewer for Windows, written in Python with PySide6 (Qt6).
Sister app to [KaiSlideshow-Linux](https://github.com/kmrodni-boop/KaiSlideshow-Linux) and
[KaiSlideshow-Android](https://github.com/kmrodni-boop/KaiSlideshow-Android), built with the
same philosophy: do one thing well — show your photos as a slideshow, without unnecessary complexity.

## Features

- **Fullscreen slideshow** with configurable interval (2–120 sec)
- **Shuffle or alphabetical** order
- **Fade transitions** between images, can be toggled on/off
- **Sleep timer** that ends the slideshow after a chosen time
- **Zoom and pan** with the mouse wheel/click-and-drag while paused
- **EXIF-aware rotation** — photos from phones/cameras display the right way up
- **Background scanning** — large folders load without freezing the UI
- **Add more images/folders** on the fly, without restarting
- **Recent folders** remembered between sessions
- **Info bar** showing image number and filename
- Resilient to unreadable/corrupt files — they're skipped automatically

### Keyboard and mouse

| Action | Effect |
|---|---|
| `Space` | Pause / resume |
| `→` / `Enter` | Next image |
| `←` | Previous image |
| `Esc` | Quit |
| `F` / `F11` | Toggle fullscreen |
| Mouse wheel (paused) | Zoom in/out |
| Click + drag (paused, zoomed) | Pan |
| `+` / `-` / `0` (paused) | Zoom in / out / reset |
| Move mouse | Show control bar and cursor |

The control bar at the top (shown when you move the mouse) has the interval,
shuffle, fade, sleep timer, previous/next, "Legg til bilder" (add images),
"Legg til mapper" (add folders) and "Avslutt" (quit).

## Installation

```powershell
git clone https://github.com/kmrodni-boop/KaiSlideshow-Windows.git
cd KaiSlideshow-Windows
.\install.ps1
```

Or just double-click **`install.bat`** in File Explorer — it runs the
PowerShell script for you without you having to change any execution policy
settings yourself.

`install.ps1` does the following, for your user account only (nothing is
installed system-wide, no admin rights required, nothing outside your user
profile is touched):

1. Looks for Python 3.9+ (`py -3` or `python`). If it isn't found, it uses
   **winget** (built into Windows 10 2004+/Windows 11) to install Python for
   your user account, asking for confirmation first.
2. Creates an isolated virtual environment in
   `%LOCALAPPDATA%\KaiSlideshow\venv` and installs `PySide6` and the app
   there — your system/other Python installs are untouched.
3. Installs a **Start Menu shortcut**.
4. Adds a dedicated **"KaiSlideshow" entry to the right-click menu in
   Explorer** for one or more selected images, and for one or more selected
   folders (you can also right-click empty space *inside* a folder to start
   the slideshow with that folder directly).
5. Registers KaiSlideshow in the **"Open with"** list for image files.
6. Optionally adds the app to your user `PATH`, so you can also just type
   `kaislideshow` in a terminal.

Run `.\install.ps1 -Yes` to answer yes to all prompts automatically (useful
for scripts/unattended setups).

Remove everything again with `.\uninstall.ps1` (or double-click `uninstall.bat`).

## Right-click integration in Explorer

Select **one or more images and/or one or more folders** (as two separate
selections — see note below), right-click, and choose **KaiSlideshow**.

- Multiple selected images are merged into a single slideshow.
- Multiple selected folders are merged into a single slideshow (including
  their subfolders).
- Right-clicking empty space inside a folder gives you **"Start KaiSlideshow
  her"**, which starts the slideshow with that folder without having to
  select anything first.

> **Note on mixed selections:** Explorer's right-click menu is built from
> plain registry entries here (no admin rights, no compiled driver needed),
> which means a selection of *only* images or *only* folders shows the
> KaiSlideshow entry with full multi-select support. A single selection that
> mixes files and folders together won't show the entry — pick either your
> images or your folders and add the rest afterwards with "Legg til bilder" /
> "Legg til mapper" inside the app. Supporting true mixed-selection
> right-click would require a compiled Windows shell extension (COM
> `IExplorerCommand` handler) rather than a script-installed one.

## Manual usage

```powershell
kaislideshow                                    # prompts you to pick folders
kaislideshow C:\Users\you\Pictures\Summer2025   # start directly with a folder
kaislideshow photo1.jpg photo2.png C:\Pictures\Trip   # mix of files and folders
```

(Requires the venv's `Scripts` folder in `PATH`, which `install.ps1` offers
to set up — or use the Start Menu shortcut / Explorer right-click instead.)

## Settings

Stored in `%APPDATA%\kaislideshow\settings.json` (interval, shuffle, fade,
sleep timer, recent folders).

## Project structure

```
KaiSlideshow-Windows/
├── kaislideshow/
│   ├── __main__.py         # Entry point / argument handling
│   ├── window.py            # Main window: slideshow, UI, zoom/pan, fade
│   ├── loader.py             # Background thread that scans folders/files
│   ├── settings.py           # Settings (%APPDATA%, recent folders)
│   ├── constants.py          # Shared constants
│   └── resources/kaislideshow.ico  # Bundled app/window icon
├── packaging/
│   └── icons/kaislideshow.svg / kaislideshow.ico
├── install.ps1 / install.bat
├── uninstall.ps1 / uninstall.bat
├── pyproject.toml
└── requirements.txt
```

## Development

```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -e .
python -m kaislideshow
```

## Dependencies

- Python 3.9+
- [PySide6](https://pypi.org/project/PySide6/) (Qt6 bindings)

Both are installed automatically by `install.ps1`.

## License

GNU General Public License v3.0 (GPLv3) — see [LICENSE](LICENSE). Anyone who
redistributes this app or a modified version of it must also make that
version's source available under GPLv3.
