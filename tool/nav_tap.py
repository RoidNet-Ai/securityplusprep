#!/usr/bin/env python3
"""Print the centre of a bottom-navigation tab, found by its label.

The tab bar is full width on a phone and centred on a tablet, so a fixed x
coordinate hits the right tab on one and the wrong one on the other: the first
tablet run tapped home five times and every frame was the home screen. This
looks the tab up by its label inside the bottom band of whatever device is
booted.

    python3 tool/nav_tap.py <ui.xml> <height> <label>...
"""
import re
import sys


def main():
    path, height = sys.argv[1], int(sys.argv[2])
    labels = [l for l in sys.argv[3:] if l]
    try:
        xml = open(path, encoding="utf-8", errors="ignore").read()
    except OSError:
        return
    found = {}
    for m in re.finditer(r"<node[^>]*>", xml):
        tag = m.group(0)
        texts = re.findall(r'(?:text|content-desc)="([^"]*)"', tag)
        b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
        if not b:
            continue
        x0, y0, x1, y1 = map(int, b.groups())
        if y0 < height * 0.85:
            continue
        for label in labels:
            if any(t.strip() == label for t in texts if t) and label not in found:
                found[label] = ((x0 + x1) // 2, (y0 + y1) // 2)
    for label in labels:
        if label in found:
            print(found[label][0], found[label][1])
            return
    sys.exit(1)


if __name__ == "__main__":
    main()
