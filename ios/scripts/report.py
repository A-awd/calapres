#!/usr/bin/env python3
"""Turns an Xcode log into GitHub annotations, so a failed run explains itself on its summary page."""
import re
import sys

LEVEL = {"error": "error", "warning": "warning"}


def main(title, path):
    text = open(path, encoding="utf-8", errors="replace").read()
    found = []
    for line in text.splitlines():
        line = re.sub(r"^.*?/ios/", "ios/", line.strip())
        interesting = re.search(r"\berror: |: warning: .*(Swift 6|deprecated|never)|✘ Test|Testing failed|\*\* .* \*\*|Executed \d+ tests|Test run with|✔ Test run", line)
        if interesting and line not in found:
            found.append(line)
    failed = any("error: " in line or "FAILED" in line or "✘" in line for line in found)
    body = "%0A".join(line[:400].replace("%", "%25") for line in found[:60]) or "No errors reported"
    print(f"::{'error' if failed else 'notice'} title={title}::{body}")


main(sys.argv[1], sys.argv[2])
