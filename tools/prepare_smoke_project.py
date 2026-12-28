#!/usr/bin/env python3
"""Copy only the active, original-asset project into a disposable test folder.

The legacy purchased-asset prototype, optional editor Git plugin, and nested
project are deliberately excluded. The active store uses none of them.
"""
from pathlib import Path
import argparse
import shutil
import re


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    destination = args.destination.resolve()
    if destination == root or root in destination.parents:
        raise SystemExit("Use a temporary destination outside the repository.")
    if destination.exists() and any(destination.iterdir()):
        raise SystemExit("Destination must be empty.")
    destination.mkdir(parents=True, exist_ok=True)
    required = ["project.godot", "icon.svg", "level.tscn", "player.gd",
                "carriage_body.gd", "textures/tiles.png"]
    optional = ["player.gd.uid", "carriage_body.gd.uid", "icon.svg.import",
                "textures/tiles.png.import"]
    for name in required + [p for p in optional if (root / p).is_file()]:
        output = destination / name
        output.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(root / name, output)
    for folder in ["store", "game", "ui", "assets/products", "tests", "network"]:
        shutil.copytree(root / folder, destination / folder, dirs_exist_ok=True,
                        ignore=shutil.ignore_patterns(".godot", "__pycache__"))
    proto = destination / "prototype"
    proto.mkdir(exist_ok=True)
    for source in (root / "prototype").glob("*.gd*"):
        if source.is_file():
            shutil.copy2(source, proto / source.name)
    config = destination / "project.godot"
    text = config.read_text(encoding="utf-8")
    text = re.sub(r"(?m)^version_control/autoload_on_startup=true$", "version_control/autoload_on_startup=false", text)
    config.write_text(text, encoding="utf-8")
    print("Prepared isolated Duckees test project:", destination)


if __name__ == "__main__":
    main()
