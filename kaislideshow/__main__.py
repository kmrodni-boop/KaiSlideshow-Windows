"""Entry point: `kaislideshow [image_or_folder ...]`.

Invoked with no arguments it asks the user to pick images/folders.
Invoked with paths (e.g. from Windows Explorer's right-click "KaiSlideshow"
action) it starts the slideshow directly with those files and/or folders.
"""

import sys

from PySide6.QtGui import QIcon
from PySide6.QtWidgets import QApplication

from .constants import APP_NAME, ORG_NAME
from .window import Slideshow

try:
    from importlib.resources import as_file, files
except ImportError:  # pragma: no cover - Python < 3.9 fallback
    from importlib_resources import as_file, files


def _set_windows_app_id():
    """Give the app its own taskbar/AppUserModelID so it doesn't get grouped
    under the generic Python icon and so its own icon shows in the taskbar."""
    if sys.platform != "win32":
        return
    try:
        import ctypes

        ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID(
            f"{ORG_NAME}.{APP_NAME}"
        )
    except (AttributeError, OSError):
        pass


def _load_app_icon():
    try:
        with as_file(files("kaislideshow.resources") / "kaislideshow.ico") as icon_path:
            if icon_path.exists():
                return QIcon(str(icon_path))
    except (ModuleNotFoundError, FileNotFoundError):
        pass
    return QIcon()


def main():
    _set_windows_app_id()

    app = QApplication(sys.argv)
    app.setApplicationName(APP_NAME)
    app.setOrganizationName(ORG_NAME)
    app.setWindowIcon(_load_app_icon())

    # Strip surrounding quotes some file managers/Explorer add when passing paths.
    args = [p.strip('"') for p in sys.argv[1:]] if len(sys.argv) > 1 else None

    try:
        window = Slideshow(args)
    except SystemExit:
        return 0

    return app.exec()


if __name__ == "__main__":
    sys.exit(main())
