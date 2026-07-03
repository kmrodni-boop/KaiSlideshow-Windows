"""Persisted user settings for KaiSlideshow (stored under %APPDATA%)."""

import json
import os

from .constants import DEFAULT_SETTINGS, MAX_RECENT_FOLDERS

CONFIG_DIR = os.path.join(
    os.environ.get("APPDATA", os.path.expanduser("~")),
    "kaislideshow",
)
SETTINGS_FILE = os.path.join(CONFIG_DIR, "settings.json")


class Settings:
    def __init__(self):
        self.data = dict(DEFAULT_SETTINGS)
        self._load()

    def _load(self):
        if os.path.exists(SETTINGS_FILE):
            try:
                with open(SETTINGS_FILE, "r", encoding="utf-8") as fh:
                    loaded = json.load(fh)
                self.data.update(loaded)
            except (OSError, json.JSONDecodeError):
                pass

    def save(self):
        os.makedirs(CONFIG_DIR, exist_ok=True)
        try:
            with open(SETTINGS_FILE, "w", encoding="utf-8") as fh:
                json.dump(self.data, fh, indent=2)
        except OSError:
            pass

    def get(self, key, default=None):
        return self.data.get(key, default)

    def set(self, key, value):
        self.data[key] = value
        self.save()

    def add_recent_folders(self, paths):
        recent = self.data.get("recent_folders", [])
        for path in paths:
            path = os.path.abspath(path)
            if path in recent:
                recent.remove(path)
            recent.insert(0, path)
        self.data["recent_folders"] = recent[:MAX_RECENT_FOLDERS]
        self.save()
