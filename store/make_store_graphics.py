#!/usr/bin/env python3
"""Marketing frames (1080x1920) EN+AR + feature graphic (1024x500)."""
import hashlib
import os
import re
import shutil, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1080, 1920
# Every coordinate below is written in the 1080x1920 design space. Apple takes
# 1320x2868 and 1179x2556, so the canvas is set per render and everything is
# multiplied by S; nothing is stretched or letterboxed.
S = 1.0


def set_canvas(w, h):
    global W, H, S
    W, H = w, h
    # Fit the design in both directions: a canvas that is narrower than 9:16
    # (Apple's 1320x2868 is) would otherwise overflow the width.
    S = min(w / 1080.0, h / 1920.0)


def s(v):
    return int(round(v * S))


# The app has no separate tablet layout, so the iPad frames carry the same
# screen larger rather than a phone-sized picture in the middle of a tablet
# canvas. A tablet layout of its own is an app change, not an art change.
PHONE_SCALE = 1.0
# Inputs and outputs live in the repo, so anyone can regenerate the art.
# Override with SHOTS=<dir> to use a real device capture set instead.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SH = os.environ.get("SHOTS") or os.path.join(ROOT, "test", "screenshots")
OUT = os.environ.get("OUT") or os.path.join(ROOT, "store", "out")
os.makedirs(OUT, exist_ok=True)


def set_out(path):
    global OUT
    OUT = path
    os.makedirs(OUT, exist_ok=True)


def set_shots(path):
    """Which capture set the frames are built from (phone or tablet)."""
    global SH
    SH = path


# "phone" or "tablet": the device body drawn around the capture. The tablet
# captures come from the app's own tablet layout, so this is a device, not a
# stretched phone screen.
DEVICE = "phone"


def set_device(kind):
    global DEVICE, PHONE_SCALE
    DEVICE = kind
    PHONE_SCALE = 1.0


def shot_path(shot, lang):
    """Per-language screenshots, with a fallback so a missing answered frame
    does not silently produce art from another language."""
    for cand in (os.path.join(SH, lang, shot), os.path.join(SH, shot)):
        if os.path.exists(cand):
            return cand
    alt = shot.replace("_answered", "")
    for cand in (os.path.join(SH, lang, alt), os.path.join(SH, alt)):
        if os.path.exists(cand):
            print("WARN: using", cand, "for", shot)
            return cand
    raise FileNotFoundError(shot)
NAVY = (8, 36, 94); BLUE = (21, 101, 192); BRIGHT = (41, 139, 255)
AMBER = (255, 191, 59); WHITE = (255, 255, 255); INK = (14, 30, 60)
GREEN = (27, 115, 64)

FONTS = {
    "en": ("/usr/share/fonts/truetype/noto/NotoSans-ExtraBold.ttf", "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"),
    "ar": ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"),
    "es": ("/usr/share/fonts/truetype/noto/NotoSans-ExtraBold.ttf", "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"),
}

def F(lang, size, heavy=True):
    return ImageFont.truetype(FONTS[lang][0 if heavy else 1], size)

def bg(top=NAVY, mid=BLUE, bot=BRIGHT):
    img = Image.new("RGB", (W, H)); d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        if t < .55:
            a, b, u = top, mid, t / .55
        else:
            a, b, u = mid, bot, (t - .55) / .45
        d.line([(0, y), (W, y)], fill=tuple(int(a[i] + (b[i] - a[i]) * u) for i in range(3)))
    img = img.convert("RGBA")
    # soft glow behind phone
    g = Image.new("RGBA", (W, H), (0, 0, 0, 0)); gd = ImageDraw.Draw(g)
    gd.ellipse([W / 2 - s(520), s(700), W / 2 + s(520), s(1700)],
               fill=(120, 190, 255, 70))
    g = g.filter(ImageFilter.GaussianBlur(s(120)))
    img.alpha_composite(g)
    return img

def fit(d, text, lang, maxw, size):
    while size > s(24):
        f = F(lang, size)
        w = d.textlength(text, font=f,
                         direction="rtl" if lang == "ar" else None,
                         language="ar" if lang == "ar" else None)
        if w <= maxw: return f
        size -= s(4)
    return F(lang, size)

def tw(d, text, f, lang):
    b = d.textbbox((0, 0), text, font=f, direction="rtl" if lang == "ar" else None, language="ar" if lang == "ar" else None)
    return b[2] - b[0], b

def draw_center(d, y, text, f, fill, lang, cx=None):
    # cx must be read at call time: a default of W // 2 binds the 1080 canvas
    # at import and shifts every wider canvas off-centre.
    cx = W // 2 if cx is None else cx
    # Centred by the text engine (anchor "ma"), not by a measured bbox: a
    # mixed Arabic/Latin line reorders under bidi, and the measured width put
    # the line off the edge on the wider canvases.
    d.text((cx, y), text, font=f, fill=fill, anchor="ma",
           direction="rtl" if lang == "ar" else None, language="ar" if lang == "ar" else None)

def headline(base, lines, lang, y=96, size=124):
    d = ImageDraw.Draw(base)
    sz = s(size)
    fonts = [fit(d, l, lang, s(940), sz) for l in lines]
    sz = min(f.size for f in fonts)
    f = F(lang, sz)
    lh = int(sz * (1.28 if lang == "ar" else 1.1))
    draw_center(d, s(y), lines[0], f, WHITE, lang)
    draw_center(d, s(y) + lh, lines[1], f, AMBER, lang)
    return s(y) + lh * 2

def shadow_rr(base, box, rad, alpha=120, blur=26, off=(0, 18)):
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    oy = s(off[1])
    ImageDraw.Draw(sh).rounded_rectangle([box[0] + off[0], box[1] + oy, box[2] + off[0], box[3] + oy], rad, fill=(0, 10, 40, alpha))
    base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(s(blur))))

def phone(base, shot, lang="en", pw=880, py=470, src_top=0, px=None):
    """Screenshot in a dark bezel, cropped by the canvas bottom."""
    shot_img = Image.open(shot_path(shot, lang)).convert("RGB")
    shot_img = shot_img.crop((0, s(src_top), shot_img.width, shot_img.height))
    pw = int(s(pw) * PHONE_SCALE)
    if DEVICE == "tablet":
        pw = int(pw * 1.05)
    r = pw / shot_img.width
    shot_img = shot_img.resize((pw, int(shot_img.height * r)), Image.LANCZOS)
    px = (W - pw) // 2 if px is None else px
    py = s(py)
    bz = s(22) if DEVICE == "tablet" else s(18)
    radius = s(30) if DEVICE == "tablet" else s(84)
    inner_radius = s(22) if DEVICE == "tablet" else s(66)
    outer = [px - bz, py - bz, px + pw + bz, py + shot_img.height + bz + s(400)]
    shadow_rr(base, outer, radius)
    d = ImageDraw.Draw(base)
    d.rounded_rectangle(outer, radius, fill=(12, 18, 32))
    d.rounded_rectangle([outer[0] + s(3), outer[1] + s(3), outer[2] - s(3), outer[3] - s(3)], radius - s(3), outline=(70, 86, 120), width=s(3))
    m = Image.new("L", (pw, shot_img.height), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, pw, shot_img.height + s(200)], inner_radius, fill=255)
    base.paste(shot_img, (px, py), m)
    return px, py

def card(base, x, y, big, small, lang, accent=BLUE, w=None, bigsize=64, smallsize=36, icon=None):
    d = ImageDraw.Draw(base)
    bl = 'en' if not any('\u0600' <= ch <= '\u06ff' for ch in big) else lang   # Latin/number-only big text drawn LTR with the Latin font
    bigsize, smallsize = s(bigsize), s(smallsize)
    fb, fs = F(bl, bigsize), F(lang, smallsize, heavy=False)
    wb, bb = tw(d, big, fb, bl); ws, bs = tw(d, small, fs, lang)
    pad = s(36)
    cw = (s(w) if w else max(wb, ws) + pad * 2)
    ch = bigsize + smallsize + pad * 2 + s(14 if lang == "ar" else 6)
    y = s(y)
    if x <= 0:
        x = W - s(28) + x - cw  # x=-k means the right edge sits 28 design px in
    box = [x, y, x + cw, y + ch]
    shadow_rr(base, box, s(38), alpha=140, blur=22, off=(0, 14))
    d = ImageDraw.Draw(base)
    d.rounded_rectangle(box, s(38), fill=WHITE)
    d.rounded_rectangle([x, y + s(26), x + s(12), y + ch - s(26)], s(6), fill=accent)
    cx = x + cw / 2
    ty = y + pad - s(8)
    draw_center(d, ty, big, fb, accent, bl, cx=cx)
    draw_center(d, ty + bigsize + s(22 if lang == "ar" else 14), small, fs, (60, 72, 96), lang, cx=cx)
    return box

def save(base, name):
    p = os.path.join(OUT, name)
    base.convert("RGB").save(p, "PNG"); print("wrote", p)

# The count on the art is a rounded floor, never the live bank count: a count
# baked into an image means regenerating the art, the goldens and the store
# screenshots on every content change, and a shipped listing would show a
# stale number between releases. The exact number belongs in the text fields,
# which cost nothing to update. test/store_art_count_test.dart holds this.
T = {'en': {'h': [('Pass your', 'Security+ exam'), ('Every answer', 'explained'), ('Practice like', 'exam day'), ('Track your', 'readiness'), ('Real sources.', 'Real prep.')],
        'c1': [('2,300+', 'original questions'), ('Five domains', 'all covered')],
        'c2': [('SY0-801 V8', 'objectives cited')],
        'c3': [('750/900', 'the real pass mark')],
        'c4': [('74%', 'accuracy'), ('75/90', 'full mock passed')],
        't5': [('2,300+', 'original practice questions'), ('SY0-801', 'a source for every answer'), ('Works offline', 'no account needed'), ('Arabic and Spanish', 'interface languages')],
        'note': 'Original practice questions. Not official exam questions. Questions are in English.',
        'fg1': 'Pass your Security+ exam',
        'fg2': '2,300+ original questions'},
 'ar': {'h': [('اجتز اختبار', 'Security+ بثقة'), ('كل إجابة', 'مع شرحها'), ('تدرّب كأنه', 'يوم الامتحان'), ('تابع', 'جاهزيتك'), ('مصادر حقيقية.', 'تحضير حقيقي.'), ('تدرّب', 'مجالاً بمجال'), ('ابحث عن', 'أي مصطلح'), ('قاموس', 'المصطلحات')],
        # Latin digits only, in the app and in the art (owner rule 2026-12-15).
        'c1': [('2,300+', 'سؤال تدريب أصلي'), ('المجالات الخمسة', 'كلها مغطاة')],
        'c2': [('SY0-801 V8', 'أهداف الاختبار مذكورة')],
        'c3': [('750/900', 'درجة النجاح الحقيقية')],
        'c4': [('74%', 'نسبة الدقة'), ('75/90', 'محاكاة كاملة ناجحة')],
        't5': [('2,300+', 'سؤال تدريب أصلي'), ('SY0-801', 'مصدر لكل إجابة'), ('بدون إنترنت', 'ولا حاجة لحساب'), ('بالعربية والإنجليزية', 'والواجهة بالإسبانية أيضاً')],
        'note': 'أسئلة تدريب أصلية وليست أسئلة الامتحان الرسمية. والأسئلة بالإنجليزية.',
        'fg1': 'اجتز اختبار Security+',
        'fg2': 'أكثر من 2,300 سؤال تدريب أصلي'},
 'es': {'h': [('Pasa tu', 'examen Security+'), ('Cada respuesta', 'explicada'), ('Practica como', 'el día del examen'), ('Sigue tu', 'preparación'), ('Fuentes reales.', 'Preparación real.')],
        'c1': [('2,300+', 'preguntas originales'), ('Cinco dominios', 'todos cubiertos')],
        'c2': [('SY0-801 V8', 'objetivos citados')],
        'c3': [('750/900', 'la nota real de aprobado')],
        'c4': [('74%', 'de acierto'), ('75/90', 'simulacro aprobado')],
        't5': [('2,300+', 'preguntas originales'), ('SY0-801', 'una fuente por respuesta'), ('Sin conexión', 'sin cuenta')],
        'note': 'Preguntas originales. No son preguntas oficiales. Las preguntas están en inglés.',
        'fg1': 'Pasa tu examen Security+',
        'fg2': '2,300+ preguntas originales'}}

def frames(lang):
    t = T[lang]; sfx = lang
    # 1 hook: home
    b = bg(); headline(b, t["h"][0], lang)
    phone(b, "01_home.png", lang, py=470)
    card(b, 0, 1250, *t["c1"][0], lang, accent=BLUE, bigsize=78)
    save(b, f"{sfx}_1_hook.png")
    # 2 explanation
    b = bg(); headline(b, t["h"][1], lang)
    phone(b, "02_quiz_answered.png", lang, py=450, src_top=285)
    save(b, f"{sfx}_2_explained.png")
    # 3 exam
    b = bg(); headline(b, t["h"][2], lang)
    phone(b, "04_exam.png", lang, py=470, src_top=0)
    card(b, 0, 1330, *t["c3"][0], lang, accent=BLUE, bigsize=70)
    save(b, f"{sfx}_3_exam.png")
    # 4 progress
    b = bg(); headline(b, t["h"][3], lang)
    phone(b, "05_stats.png", lang, py=470, src_top=0)
    card(b, 0, 1180, *t["c4"][0], lang, accent=BLUE, bigsize=78)
    card(b, 0, 1580, *t["c4"][1], lang, accent=GREEN, bigsize=70)
    save(b, f"{sfx}_4_progress.png")
    # 5 trust (no phone): 4 trust tiles
    b = bg(); y = headline(b, t["h"][4], lang)
    d = ImageDraw.Draw(b)
    colors = [BLUE, GREEN, BLUE, GREEN]
    yy = 480
    for (big, small), col in zip(t["t5"], colors):
        box = card(b, 90, yy, big, small, lang, accent=col, w=900, bigsize=92, smallsize=46)
        # card() works in real pixels and scales its own y, so advance in
        # design units: adding the real height and scaling again doubled it.
        yy = yy + (box[3] - s(yy)) / S + 56
    d = ImageDraw.Draw(b)
    # The note wraps: at this width it used to run past both edges of the frame.
    nf = F(lang, s(34), heavy=False)
    words = t["note"].split()
    line, lines = "", []
    for word in words:
        probe = (line + " " + word).strip()
        if tw(d, probe, nf, lang)[0] <= W - s(120):
            line = probe
        else:
            lines.append(line); line = word
    if line:
        lines.append(line)
    ny = s(1780) - (len(lines) - 1) * s(46)
    for i, l in enumerate(lines):
        draw_center(d, ny + i * s(46), l, nf, (225, 238, 255), lang)
    save(b, f"{sfx}_5_trust.png")
    if lang == "ar":
        # Three more slides, from screens the five above do not show, so the
        # Arabic Play set reaches the eight the platform takes.
        for idx, (shot, key) in enumerate((("06_practice.png", 5),
                                           ("09_search.png", 6),
                                           ("12_glossary.png", 7)), start=6):
            b = bg(); headline(b, t["h"][key], lang)
            phone(b, shot, lang, py=470)
            save(b, f"{sfx}_{idx}_{shot.split('_')[1].replace('.png', '')}.png")

def feature(lang):
    set_canvas(1080, 1920)
    t = T[lang]
    FW, FH = 1024, 500
    img = Image.new("RGB", (FW, FH)); d = ImageDraw.Draw(img)
    for x in range(FW):
        u = x / FW
        d.line([(x, 0), (x, FH)], fill=tuple(int(NAVY[i] + (BRIGHT[i] - NAVY[i]) * u) for i in range(3)))
    img = img.convert("RGBA")
    # phone on the right (LTR) or left (AR)
    s = Image.open(shot_path("02_quiz_answered.png", lang)).convert("RGB").crop((0, 285, 1170, 2532))
    pw = 330; r = pw / s.width; s = s.resize((pw, int(s.height * r)), Image.LANCZOS)
    px = FW - 70 - pw - 14 if lang == "en" else 70 + 14
    py = 60
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0)); ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle([px - 14 + 0, py - 14 + 14, px + pw + 14, py + 900], 54, fill=(0, 10, 40, 150))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(18)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([px - 14, py - 14, px + pw + 14, py + 900], 54, fill=(12, 18, 32))
    m = Image.new("L", (pw, s.height), 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, pw, s.height + 100], 40, fill=255)
    img.paste(s, (px, py), m)
    # clip phone overflow below canvas automatically
    d = ImageDraw.Draw(img)
    tx0, tx1 = (60, px - 40) if lang == "en" else (px + pw + 54, FW - 60)
    cx = (tx0 + tx1) / 2; mw = tx1 - tx0
    f1 = fit(d, t["fg1"], lang, mw, 92)
    f2 = fit(d, t["fg2"], lang, mw, 38)
    draw_center(d, 150, t["fg1"], f1, WHITE, lang, cx=cx)
    draw_center(d, 150 + f1.size + 40, t["fg2"], f2, AMBER, lang, cx=cx)
    d.rounded_rectangle([cx - 60, 150 + f1.size + 40 + f2.size + 40, cx + 60, 150 + f1.size + 40 + f2.size + 48], 4, fill=AMBER)
    save(img, f"{lang}_feature_graphic.png")

# The feature graphic the store actually uploads is the copy under
# fastlane/metadata/android/<play locale>/images/, not the one in store/out or
# store/graphics. Nothing used to copy it there, so the shipping file kept an old
# painted count while the generator's own output was current: on 2026-12-14 the
# shipped spp image still said 2,202 against a bank of 2,305. The copy is now part
# of the generator, and store/art_manifest.txt records the sha256 and the painted
# count of every shipping path so test/art_manifest_test.dart can catch a stale
# copy, a skipped copy step, or a bank move that the art did not follow.
PLAY_LOCALE = {"en": "en-US", "ar": "ar", "es": "es-US"}
SHIP = "fastlane/metadata/android/{locale}/images/featureGraphic.png"
MANIFEST = "store/art_manifest.txt"

AR_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")


def painted_count(lang):
    """The question count the art actually paints, read back out of the string."""
    raw = T[lang]["fg2"].translate(AR_DIGITS)
    m = re.search(r"(\d[\d,]*)", raw)
    return int(m.group(1).replace(",", "")) if m else None


def ship():
    rows = []
    for l in ("en", "ar", "es"):
        src = os.path.join(OUT, f"{l}_feature_graphic.png")
        dst = SHIP.format(locale=PLAY_LOCALE[l])
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copyfile(src, dst)
        digest = hashlib.sha256(open(dst, "rb").read()).hexdigest()
        rows.append((dst, digest, painted_count(l)))
        print("shipped", dst, digest[:12], painted_count(l))
    with open(MANIFEST, "w", encoding="utf-8") as fh:
        fh.write("# Feature graphics the store uploads, written by store/make_store_graphics.py.\n")
        fh.write("# path<TAB>sha256<TAB>painted question count. test/art_manifest_test.dart\n")
        fh.write("# fails when a shipping file does not match its hash or when the painted\n")
        fh.write("# count is not the bank floored to the nearest hundred.\n")
        for path, digest, count in rows:
            fh.write(f"{path}\t{digest}\t{count}\n")
    print("wrote", MANIFEST)


SLIDES = ["1_hook", "2_explained", "3_exam", "4_progress", "5_trust",
          "6_practice", "7_search", "8_glossary"]


def wide(lang, w, h, out_path):
    """Header and search art: text in one column, the app's screen in the other."""
    set_canvas(w, h)
    t = T[lang]
    b = bg()
    d = ImageDraw.Draw(b)
    if lang == "ar":
        cx, maxw = w * 0.72, w * 0.42
    else:
        cx, maxw = w * 0.28, w * 0.42
    f1 = fit(d, t["fg1"], lang, int(maxw), s(150))
    f2 = fit(d, t["fg2"], lang, int(maxw), s(64))
    block = f1.size * 1.2 + s(40) + f2.size
    y = (h - block) / 2
    draw_center(d, y, t["fg1"], f1, WHITE, lang, cx=cx)
    draw_center(d, y + f1.size * 1.2 + s(40), t["fg2"], f2, AMBER, lang, cx=cx)
    pw = min(w * 0.36, h * 0.92) / S
    # The screen sits on the side the text is not on: right for Latin, left
    # for Arabic, which reads from the right.
    px = int(w * 0.94 - pw * S) if lang != "ar" else int(w * 0.06)
    phone(b, "01_home.png", lang, pw=pw, py=h * 0.10 / S, px=px)
    b.convert("RGB").save(out_path, "PNG")
    print("wrote", out_path)


def apple_ar():
    """The Arabic Apple set, from the same design and the same captures.

    Apple takes 1320x2868, 1179x2556 and 2064x2752, plus the header and search
    creative assets. Every slide is rendered at each size rather than scaled
    from the Play file, so nothing is stretched and the text stays crisp.
    """
    out_root = os.path.join(ROOT, "fastlane", "screenshots", "ar-SA")
    for (w, h), folder, kind in (((1320, 2868), "designed", "phone"),
                                 ((1179, 2556), "designed-1179x2556", "phone"),
                                 ((2064, 2752), "ipad13", "tablet")):
        set_device(kind)
        set_shots(os.path.join(ROOT, "test", "screenshots") +
                  ("/tablet" if kind == "tablet" else ""))
        set_canvas(w, h)
        tmp = os.path.join(ROOT, "store", "out", "apple", f"{w}x{h}")
        set_out(tmp)
        frames("ar")
        dst = os.path.join(out_root, folder)
        os.makedirs(dst, exist_ok=True)
        for i, key in enumerate(SLIDES, start=1):
            src = os.path.join(tmp, f"ar_{key}.png")
            shutil.copyfile(src, os.path.join(dst, f"{i:02d}.png"))
        print("apple ar", folder, len(SLIDES))
    set_device("phone")
    wide("ar", 3840, 1646, os.path.join(out_root, "designed", "header-3840x1646.png"))
    wide("ar", 3840, 2560, os.path.join(out_root, "designed", "search-3840x2560.png"))


def play_ar():
    """The eight Arabic Play screenshots, in the order the set is read."""
    set_canvas(1080, 1920)
    set_out(os.path.join(ROOT, "store", "out"))
    frames("ar")
    dst = os.path.join(ROOT, "fastlane", "metadata", "android", "ar", "images",
                       "phoneScreenshots", "designed")
    os.makedirs(dst, exist_ok=True)
    for i, key in enumerate(SLIDES, start=1):
        src = os.path.join(ROOT, "store", "out", f"ar_{key}.png")
        shutil.copyfile(src, os.path.join(dst, f"{i:02d}.png"))
    print("play ar", len(SLIDES))


if __name__ == "__main__":
    for l in ("en", "ar", "es"):
        set_canvas(1080, 1920)
        frames(l); feature(l)
    ship()
    play_ar()
    apple_ar()
