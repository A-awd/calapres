#!/usr/bin/env python3
"""Gives the pictures exported from a test result their readable names.

usage: collect_screenshots.py <exported folder> <destination folder>
"""
import json
import pathlib
import re
import shutil
import sys


def main(exported, destination):
    source, target = pathlib.Path(exported), pathlib.Path(destination)
    target.mkdir(parents=True, exist_ok=True)
    manifest = source / "manifest.json"
    if not manifest.exists():
        print("No pictures were exported")
        return
    for test in json.loads(manifest.read_text(encoding="utf-8")):
        for attachment in test.get("attachments", []):
            picture = source / attachment["exportedFileName"]
            if picture.suffix.lower() not in {".png", ".jpg", ".jpeg", ".heic"} or not picture.exists():
                continue
            name = attachment.get("suggestedHumanReadableName") or picture.name
            # Xcode adds "_<index>_<identifier>" to the name the test chose.
            name = re.sub(r"_\d+_[0-9A-Fa-f-]{36}(?=\.\w+$)", "", name)
            shutil.copyfile(picture, target / name)
            print(name)


main(sys.argv[1], sys.argv[2])
