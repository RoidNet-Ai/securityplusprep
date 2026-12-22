#!/usr/bin/env python3
"""Print the centre of the first answer tile in a uiautomator dump.

The answer tiles are the long, clickable text nodes under the question. A fixed
tap coordinate works on the English layout and misses on the Arabic one, where
the question wraps to more lines and the tiles sit lower, so the walk asks the
dump where the first tile actually is.

    adb shell uiautomator dump /sdcard/ui.xml && adb pull /sdcard/ui.xml /tmp/ui.xml
    python3 tool/tap_first_option.py /tmp/ui.xml      # -> "x y"
"""
import re
import sys

MIN_CHARS = 40
MIN_HEIGHT = 80
MIN_TOP = 400


def main(path):
    try:
        xml = open(path, encoding="utf-8", errors="ignore").read()
    except OSError:
        return 1
    best = None
    for m in re.finditer(r"<node[^>]*>", xml):
        tag = m.group(0)
        if 'clickable="true"' not in tag:
            continue
        t = re.search(r'text="([^"]*)"', tag)
        b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
        if not (t and b):
            continue
        text = t.group(1)
        if len(text) < MIN_CHARS:
            continue
        left, top, right, bottom = (int(b.group(i)) for i in (1, 2, 3, 4))
        if bottom - top < MIN_HEIGHT or top < MIN_TOP:
            continue
        if right - left < 700:
            continue
        if best is None or top < best[0]:
            best = (top, (left + right) // 2, top, bottom)
    if best is None:
        return 1
    print(best[1], (best[2] + best[3]) // 2)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
