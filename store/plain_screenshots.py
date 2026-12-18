"""Plain store screenshots: the app's own screen, nothing added.

The store listing's screenshots are pictures of the app. This writes them
straight from the capture set: no headline, no gradient plate, no device
bezel, the whole screen edge to edge. Ten screens in the set's order, at the
sizes Apple takes (1320x2868, 1179x2556) and the iPad frame (2752x2064).

The captures already carry the app's own typeface: the harness loads
assets/fonts/Almarai-*.ttf and NotoSans-Regular.ttf before it renders.
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, "test", "screenshots")

# The ten screens of the set, in order.
SCREENS = ["01_home", "02_quiz", "04_exam", "05_stats", "06_practice",
           "09_search", "12_glossary", "10_settings", "11_daily",
           "07_dark_quiz"]

SIZES = [(1320, 2868), (1179, 2556)]


def fit(src, w, h):
    """Fill the target exactly: scale to cover, centre-crop the overflow."""
    im = Image.open(src).convert("RGB")
    r = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * r), round(im.height * r)), Image.LANCZOS)
    x = (im.width - w) // 2
    y = (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


def main():
    out_root = os.path.join(ROOT, "fastlane", "screenshots", "ar-SA")
    for w, h in SIZES:
        dst = os.path.join(out_root, f"plain-{w}x{h}")
        os.makedirs(dst, exist_ok=True)
        for i, name in enumerate(SCREENS, start=1):
            src = os.path.join(SHOTS, "ar", f"{name}.png")
            fit(src, w, h).save(os.path.join(dst, f"{i:02d}.png"), "PNG")
        print("plain", w, h, len(SCREENS))
    # iPad: the tablet captures are already 2752x2064.
    dst = os.path.join(out_root, "plain-ipad13")
    os.makedirs(dst, exist_ok=True)
    for i, name in enumerate(SCREENS, start=1):
        src = os.path.join(SHOTS, "tablet", "ar", f"{name}.png")
        Image.open(src).convert("RGB").save(os.path.join(dst, f"{i:02d}.png"), "PNG")
    print("plain ipad 2752x2064", len(SCREENS))


if __name__ == "__main__":
    main()
