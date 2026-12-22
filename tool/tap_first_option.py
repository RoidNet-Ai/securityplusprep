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


def label(tag):
    """The words on a node: its text, or its content-desc when it has none.

    The tablet's answer tiles carry no text attribute at all: the answer is the
    tile's content-desc. A pass that reads text only finds no tile on that
    layout, which is how the wide walk kept reporting "no option found" on a
    screen showing four of them.
    """
    t = re.search(r'text="([^"]*)"', tag)
    if t and t.group(1).strip():
        return t.group(1)
    d = re.search(r'content-desc="([^"]*)"', tag)
    return d.group(1) if d else ""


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
        # A wide screen lays the list out as full-width rows: the question text
        # sits inside a clickable row that carries no text of its own, so the
        # strict pass finds nothing and the tablet answered-question frame was
        # never reached. Take the topmost clickable row that contains a long
        # text node - the row, never the short "start practice" button above
        # it, which would open a session instead of a question.
        texts = []
        for m in re.finditer(r"<node[^>]*>", xml):
            tag = m.group(0)
            t = re.search(r'text="([^"]*)"', tag)
            b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
            if not (t and b):
                continue
            if len(t.group(1)) < 25:
                continue
            texts.append(tuple(int(b.group(i)) for i in (1, 2, 3, 4)))
        for m in re.finditer(r"<node[^>]*>", xml):
            tag = m.group(0)
            if 'clickable="true"' not in tag:
                continue
            b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
            if not b:
                continue
            left, top, right, bottom = (int(b.group(i)) for i in (1, 2, 3, 4))
            if bottom - top < 60 or right - left < 500:
                continue
            inside = any(
                tl >= left and tr <= right and tt >= top and tb <= bottom
                for tl, tt, tr, tb in texts)
            if not inside:
                continue
            if best is None or top < best[0]:
                best = (top, (left + right) // 2, top, bottom)
    if best is None:
        # A wide question screen puts each answer in a full-width tile that has
        # no text attribute: the answer is the tile's content-desc. Every pass
        # above reads text only, so the tablet answered-question step found no
        # option on a screen showing four of them. The tiles are wide and sit
        # under the question; the chrome above them (back, glossary, save, read
        # aloud) is narrower and higher up, and the topmost one is the answer.
        for m in re.finditer(r"<node[^>]*>", xml):
            tag = m.group(0)
            if 'clickable="true"' not in tag:
                continue
            words = label(tag)
            b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
            if not (words and b):
                continue
            left, top, right, bottom = (int(b.group(i)) for i in (1, 2, 3, 4))
            if top < MIN_TOP or bottom - top < 60 or right - left < 700:
                continue
            if best is None or top < best[0]:
                best = (top, (left + right) // 2, top, bottom)
    if best is None:
        return 1
    print(best[1], (best[2] + best[3]) // 2)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
