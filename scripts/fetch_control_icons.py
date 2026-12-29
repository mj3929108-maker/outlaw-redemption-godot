#!/usr/bin/env python3
"""Downloads authentic open-source mobile game control icons from KenneyNL & game-icons."""
import urllib.request
from pathlib import Path

OUT_DIR = Path("assets/ui/icons")
OUT_DIR.mkdir(parents=True, exist_ok=True)

ICONS = {
    "throttle.svg": "https://raw.githubusercontent.com/game-icons/icons/master/lorc/foot-pedal.svg",
    "brake.svg": "https://raw.githubusercontent.com/game-icons/icons/master/lorc/stop-sign.svg",
    "steer.svg": "https://raw.githubusercontent.com/game-icons/icons/master/delapouite/steering-wheel.svg",
    "door.svg": "https://raw.githubusercontent.com/game-icons/icons/master/delapouite/car-door.svg",
    "camera.svg": "https://raw.githubusercontent.com/game-icons/icons/master/lorc/video-camera.svg",
    "jump.svg": "https://raw.githubusercontent.com/game-icons/icons/master/delapouite/jump-across.svg",
    "wing.svg": "https://raw.githubusercontent.com/game-icons/icons/master/lorc/jet-fighter.svg",
    "anchor.svg": "https://raw.githubusercontent.com/game-icons/icons/master/lorc/anchor.svg",
    "horse.svg": "https://raw.githubusercontent.com/game-icons/icons/master/delapouite/horse-head.svg",
    "dpad.png": "https://raw.githubusercontent.com/KenneyNL/Onscreen-Controls/master/Sprites/transparent-light/transparentLight09.png",
}

for name, url in ICONS.items():
    dest = OUT_DIR / name
    if dest.exists() and dest.stat().st_size > 128:
        continue
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "OmniGame-CI/1.0"})
        with urllib.request.urlopen(req, timeout=20) as resp:
            dest.write_bytes(resp.read())
        print(f"Downloaded control icon: {dest}")
    except Exception as exc:
        print(f"Skip icon {name}: {exc}")
