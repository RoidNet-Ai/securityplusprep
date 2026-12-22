#!/usr/bin/env python3
"""Marketing frames (1080x1920) EN+AR + feature graphic (1024x500)."""
import glob
import hashlib
import os
import re
import shutil, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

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

# Pixels of the device's own chrome to drop from a capture (0 for a render).
SHOT_TOP = int(os.environ.get("SHOT_TOP", "0"))
SHOT_BOTTOM = int(os.environ.get("SHOT_BOTTOM", "0"))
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


def has_shot(shot, lang):
    """Whether this frame's own screen was captured, with no fallback: a frame
    is in a set because its screen was captured, never because another screen
    was there to stand in for it."""
    return (os.path.exists(os.path.join(SH, lang, shot)) or
            os.path.exists(os.path.join(SH, shot)))
NAVY = (8, 36, 94); BLUE = (21, 101, 192); BRIGHT = (41, 139, 255)
AMBER = (255, 191, 59); WHITE = (255, 255, 255); INK = (14, 30, 60)
GREEN = (27, 115, 64)

FONTS = {
    "en": ("/usr/share/fonts/truetype/noto/NotoSans-ExtraBold.ttf", "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"),
    # The app's own Arabic face, so the headline reads the way the screens do.
    # DejaVu drew the full stop as an empty box and merged the dots on ث.
    "ar": (os.path.join(ROOT, "assets", "fonts", "Almarai-Bold.ttf"),
           os.path.join(ROOT, "assets", "fonts", "Almarai-Regular.ttf")),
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

LATIN_RUN = re.compile(r"[A-Za-z0-9][A-Za-z0-9+/\-.,%]*")


def isolate(text):
    """Keep a Latin run inside an Arabic line LTR, so "Security+" keeps its
    plus on the right instead of flipping to the start of the line."""
    return LATIN_RUN.sub(lambda m: "\u2066" + m.group(0) + "\u2069", text)


def draw_center(d, y, text, f, fill, lang, cx=None, isolate_text=True):
    # cx must be read at call time: a default of W // 2 binds the 1080 canvas
    # at import and shifts every wider canvas off-centre.
    cx = W // 2 if cx is None else cx
    # Centred by the text engine (anchor "ma"), not by a measured bbox: a
    # mixed Arabic/Latin line reorders under bidi, and the measured width put
    # the line off the edge on the wider canvases.
    has_ar = any('\u0600' <= ch <= '\u06ff' for ch in text)
    rtl = lang == "ar" and has_ar   # a Latin-only line ("Security+") stays LTR
    if rtl and isolate_text:
        text = isolate(text)
    d.text((cx, y), text, font=f, fill=fill, anchor="ma",
           direction="rtl" if rtl else None, language="ar" if rtl else None)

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

def stat_row(base, y, items, lang, w=560):
    """One or two stat badges in a band of their own, under the headline.

    They used to float over the lower half of the screen and cover the app's
    own text (owner review 2026-12-18, finding 3), so they now sit in the
    empty band between the headline and the device and touch neither.
    """
    d = ImageDraw.Draw(base)
    n = len(items)
    gap = s(28)
    cw = s(w) if n == 1 else (W - s(120) - gap) // 2
    total = cw * n + gap * (n - 1)
    x = (W - total) // 2
    bottom = y
    colors = [BLUE, GREEN]
    for i, item in enumerate(items):
        big, small = item
        box = card(base, x + i * (cw + gap), y / S, big, small, lang,
                   accent=colors[i % 2], w=cw / S, bigsize=64, smallsize=34)
        bottom = max(bottom, box[3])
    return bottom + s(6)


def shadow_rr(base, box, rad, alpha=120, blur=26, off=(0, 18)):
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    oy = s(off[1])
    ImageDraw.Draw(sh).rounded_rectangle([box[0] + off[0], box[1] + oy, box[2] + off[0], box[3] + oy], rad, fill=(0, 10, 40, alpha))
    base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(s(blur))))

def trim_flat(img, floor=0.25, keep=90):
    """Crop the flat band a short screen leaves under its content.

    Inside a device body an even field of background reads as dead space, so
    the body stops where the content does, never above `floor` of the capture.
    """
    px_ = img.load(); w_, h_ = img.size
    last = h_ - 1
    ref = [px_[x, last] for x in range(0, w_, 24)]
    while last > h_ * floor and [px_[x, last] for x in range(0, w_, 24)] == ref:
        last -= 1
    return img.crop((0, 0, w_, min(h_, last + keep)))


def trim_partial_row(img, bg=None, min_gap=6, flat=0.98):
    """End a capture on a whole card instead of a row sliced by the screen edge.

    A scrolling list runs to the bottom of the screen, so the last row of a
    capture is cut mid-line. In a store asset that reads as a sliced card. The
    capture is cropped back to the gap above that partial row, so the screen
    ends where a card ends. A capture whose content already ends on background
    comes back unchanged.
    """
    w, h = img.size
    px = img.load()
    bg = bg or px[0, 0]

    def is_bg_row(y):
        same = n = 0
        for x in range(0, w, 4):
            p = px[x, y]
            n += 1
            if (abs(p[0] - bg[0]) <= 6 and abs(p[1] - bg[1]) <= 6
                    and abs(p[2] - bg[2]) <= 6):
                same += 1
        return same / n >= flat

    y = h - 1
    while y > 0 and is_bg_row(y):
        y -= 1
    if y <= 0:
        return img
    while y > 0 and not is_bg_row(y):
        y -= 1
    if y <= 0:
        return img
    gap_end = y
    while y > 0 and is_bg_row(y):
        y -= 1
    gap_start = y + 1
    if gap_end - gap_start + 1 < min_gap:
        return img
    return img.crop((0, 0, w, (gap_start + gap_end) // 2))


def phone(base, shot, lang="en", pw=880, py=470, src_top=0, px=None, bleed=True):
    """Screenshot in a dark bezel, cropped by the canvas bottom."""
    shot_img = Image.open(shot_path(shot, lang)).convert("RGB")
    if DEVICE == "tablet":
        shot_img = trim_flat(shot_img)
    # A device capture carries the phone's own status bar and gesture pill; a
    # widget render carries neither. SHOT_TOP/SHOT_BOTTOM drop them, so a frame
    # made from a device screen has the same framing as the rest of the set.
    top = s(src_top) + SHOT_TOP
    bottom = shot_img.height - SHOT_BOTTOM
    shot_img = shot_img.crop((0, top, shot_img.width, bottom))
    pw = int(s(pw) * PHONE_SCALE)
    if DEVICE == "tablet":
        pw = int(pw * 1.12)
    # A canvas taller than 9:16 (Apple's 1320x2868 is) leaves the phone ending
    # well above the bottom edge, so the frame shows the phone's own chin and
    # the system navigation bar instead of running off the canvas the way the
    # 1080x1920 frames do. Widen the phone to the frame's margins, then drop it
    # far enough that it bleeds again.
    if bleed and DEVICE != "tablet":
        pw = min(pw, W - 2 * s(60) - 2 * s(18))
    r = pw / shot_img.width
    shot_img = shot_img.resize((pw, int(shot_img.height * r)), Image.LANCZOS)
    px = (W - pw) // 2 if px is None else px
    py = s(py)
    if bleed and DEVICE != "tablet":
        scaled_h = int(shot_img.height * (pw / shot_img.width))
        py = max(py, H + s(60) - scaled_h)
    bz = s(22) if DEVICE == "tablet" else s(18)
    radius = s(30) if DEVICE == "tablet" else s(84)
    inner_radius = s(22) if DEVICE == "tablet" else s(66)
    tail_ = bz if (DEVICE == "tablet" or not bleed) else bz + s(400)
    outer = [px - bz, py - bz, px + pw + bz, py + shot_img.height + tail_]
    shadow_rr(base, outer, radius)
    d = ImageDraw.Draw(base)
    d.rounded_rectangle(outer, radius, fill=(12, 18, 32))
    d.rounded_rectangle([outer[0] + s(3), outer[1] + s(3), outer[2] - s(3), outer[3] - s(3)], radius - s(3), outline=(70, 86, 120), width=s(3))
    m = Image.new("L", (pw, shot_img.height), 0)
    ImageDraw.Draw(m).rounded_rectangle(
        [0, 0, pw, shot_img.height + (s(200) if bleed else 0)], inner_radius, fill=255)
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
T = {'en': {'h': [('Pass your', 'Security+ exam'), ('Every answer', 'explained'), ('Practice like', 'exam day'), ('Track your', 'readiness'), ('Real sources.', 'Real prep.'), ('Practice', 'one domain at a time'), ('Search any', 'term'), ('Glossary', 'of terms'), ('Review what', 'you missed'), ('A new question', 'every day'), ('Night mode', 'easy on the eyes')],
        'c1': [('2,300+', 'original questions'), ('Five domains', 'all covered')],
        'c2': [('SY0-801 V8', 'objectives cited')],
        'c3': [('750/900', 'the real pass mark')],
        'c4': [('74%', 'accuracy'), ('75/90', 'full mock passed')],
        't5': [('2,300+', 'original practice questions'), ('SY0-801', 'a source for every answer'), ('Works offline', 'no account needed'), ('Arabic and Spanish', 'interface languages')],
        'note': 'Original practice questions. Not official exam questions. Questions are in English.',
        'fg1': 'Pass your Security+ exam',
        'fg2': '2,300+ original questions'},
 'ar': {'h': [('Security+', 'اجتز الاختبار بثقة'), ('كل إجابة', 'مع شرحها'), ('تدرّب كأنه', 'يوم الامتحان'), ('تابع', 'جاهزيتك'), ('مصادر حقيقية.', 'تحضير حقيقي.'), ('تدرّب', 'مجالاً بمجال'), ('ابحث عن', 'أي مصطلح'), ('قاموس', 'المصطلحات'),
                     ('راجع ما', 'أخطأت فيه'), ('سؤال جديد', 'كل يوم'),
                     ('الوضع الليلي', 'مريح للعين')],
        # Latin digits only, in the app and in the art (owner rule 2026-12-15).
        'c1': [('2,300+', 'سؤال تدريب أصلي'), ('المجالات الخمسة', 'كلها مغطاة')],
        'c2': [('SY0-801 V8', 'أهداف الاختبار مذكورة')],
        'c3': [('750/900', 'درجة النجاح الحقيقية')],
        'c4': [('74%', 'نسبة الدقة'), ('75/90', 'محاكاة كاملة ناجحة')],
        't5': [('2,300+', 'سؤال تدريب أصلي'), ('SY0-801', 'مصدر لكل إجابة'), ('بدون إنترنت', 'ولا حاجة لحساب'), ('الأسئلة بالإنجليزية', 'الواجهة: عربي وإنجليزي وإسباني')],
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

AR_SLIDES = ["1_exam", "2_quiz", "3_stats", "4_daily", "5_practice",
             "6_mock", "7_dark", "8_review"]



def frames_ar():
    """The Arabic set: eight frames, from screens that never print «مجاني».

    The home screen and the practice list print the free/locked split on every
    row for a free account ("100 مجاني · 448 مقفل"), and a store image may not
    carry that word inside the app screen either (review on musa #3,
    2026-12-21). Both screens are out of the Arabic set, so the set is the
    app's other eight screens, each with the headline that belongs to it.

    The honesty note moves from the practice frame to the explanation frame,
    where it belongs anyway: it says the questions are original practice and
    not the exam's own, and that the questions are in English.
    """
    return _compose("ar", AR_PLAN, AR_KEYS)


def play(lang):
    """The Play screenshots for one language, from its clean frames."""
    keys = AR_SLIDES if lang in ("ar", "en") else AR_SLIDES[:3]
    dst = os.path.join(ROOT, "fastlane", "metadata", "android", PLAY_LOCALE[lang],
                       "images", "phoneScreenshots", "designed")
    os.makedirs(dst, exist_ok=True)
    for old in glob.glob(os.path.join(dst, "*.png")):
        os.remove(old)
    for i, key in enumerate(keys, start=1):
        shutil.copyfile(os.path.join(OUT, f"{lang}_{key}.png"),
                        os.path.join(dst, f"{i:02d}.png"))
    print("play", lang, len(keys))


def play_ar():
    """The eight Arabic Play screenshots, from the same eight clean frames.

    The set was frozen at an owner-approved commit; that approval was for art
    whose home and practice frames carried «مجاني» inside the app screen, so it
    no longer holds and the set is generated with the rest again.
    """
    dst = os.path.join(ROOT, "fastlane", "metadata", "android", "ar", "images",
                       "phoneScreenshots", "designed")
    os.makedirs(dst, exist_ok=True)
    for old in glob.glob(os.path.join(dst, "*.png")):
        os.remove(old)
    for i, key in enumerate(AR_KEYS, start=1):
        shutil.copyfile(os.path.join(OUT, f"ar_{key}.png"),
                        os.path.join(dst, f"{i:02d}.png"))
    print("play ar", len(AR_KEYS))


def _compose(lang, plan, keys):
    """Render one language's set from a plan of (capture, headline index, note).

    One body for every language: the frames differ in copy, never in geometry,
    so the halves of a pair cannot drift apart.
    """
    t = T[lang]
    for idx, (shot, hk, note) in enumerate(plan, start=1):
        try:
            shot_path(shot, lang)
        except FileNotFoundError:
            # A screen the capture never reached is skipped by name, not filled
            # with another screen: a set that is one short and says so is
            # honest, a set padded with a repeat is not.
            print(f"SKIP {lang} {shot}: no capture")
            continue
        b = bg(); yb = headline(b, t["h"][hk], lang)
        if idx == 1:
            yb = stat_row(b, yb + s(26), [t["c1"][0]], lang)
        if note:
            d = ImageDraw.Draw(b)
            nf = F(lang, s(30), heavy=False)
            line, lines = "", []
            for word in t["note"].split():
                probe = (line + " " + word).strip()
                if tw(d, probe, nf, lang)[0] <= W - s(120):
                    line = probe
                else:
                    lines.append(line); line = word
            if line:
                lines.append(line)
            for i, l in enumerate(lines):
                draw_center(d, yb + s(26) + i * s(44), l, nf, (225, 238, 255), lang)
            yb = yb + s(26) + len(lines) * s(44)
        # The phone never starts above the shipped 470px line. On the Arabic
        # search frame the headline's ي dots ran under the bezel because the
        # phone was placed straight under the text (review, musa #3): a frame
        # whose headline is tall now pushes the phone down instead of the
        # headline losing its dots.
        phone(b, shot, lang, py=max(470, (yb + s(24)) / S), pw=820)
        save(b, f"{lang}_{keys[idx - 1]}.png")


# The eight frames, in the order the Arabic set established. The two screens the
# set leaves out print the free/locked split on every row for a free account
# ("100 free · 448 locked"), and a store image may not carry that word inside
# the app screen either (review on musa #3, 2026-12-21).
#
# The question count keeps its own band above the device on frame 1, never a
# chip floating over the screen: on the old first frame the chip covered the
# text of the first domain row (review, musa #3). The honesty note sits on the
# explanation frame, where it belongs: it says the questions are original
# practice and not the exam's own, and that the questions are in English.
#
# The glossary frame is one definition on an otherwise empty page. It is the
# weakest frame in the set and it is here because nothing denser is left that
# is not already in it - and because a named weak frame is honest where a home
# screen carrying «مجاني» is not.
EIGHT_PLAN = [("04_exam.png", 0, False), ("02_quiz.png", 1, True),
              ("05_stats.png", 3, False), ("11_daily.png", 9, False),
              ("09_search.png", 6, False), ("13_mock.png", 2, False),
              ("07_dark_quiz.png", 10, False), ("10_review.png", 8, False)]
# The Arabic set keeps the same eight topics except the search screen: its
# results list exposes no clickable node, so the field cannot be unfocused and
# the frame carries a text cursor. The practice list takes that slot, and with
# the Pro seed it no longer prints the free/locked split that kept it out of the
# set before.
# Seven, not eight. The answered-question frame is the one the Arabic walk never
# confirms: the option tap and the submit both land, and the verdict screen's
# guard has never once matched in Arabic (it matches on every English run). The
# frame in the previous set was a widget render, and a render is exactly what the
# review ruled out, so it is not kept to hold the count at eight.
# Eight, with the answered question back in the set. It is a real capture now:
# the walk opens a question it got wrong from the review list, taps the option
# and «تحقق», and the screen shows the wrong option marked, the right one marked,
# the verdict and its explanation. The search screen stays out (its results list
# keeps the field focused, so the frame carries a caret) and the practice list
# keeps that slot.
AR_KEYS = ["1_exam", "2_quiz", "3_stats", "4_daily", "5_practice",
           "6_mock", "7_dark", "8_review"]
AR_PLAN = [EIGHT_PLAN[0], EIGHT_PLAN[1]] + EIGHT_PLAN[2:4] + \
    [("06_practice.png", 5, False)] + EIGHT_PLAN[5:]

# The glossary screen focuses its search field when it opens, so its frame
# carries a blinking caret over an empty field. The review screen makes the
# same point with a populated list and no caret.


def frames(lang):
    """English carries all eight frames now, the same eight as the Arabic set.

    It stopped at three because it had five headlines and the other two screens
    were the free/locked ones; the five headlines the set was missing are in T
    now, one per screen, so English is the same length and the same topics as
    Arabic (review on musa #3). Spanish still has five headlines, so it keeps
    the three screens whose headlines it has until its copy is written.
    """
    if lang == "ar":
        return frames_ar()
    if lang == "en":
        return _compose(lang, EIGHT_PLAN, AR_SLIDES)
    return _compose(lang, EIGHT_PLAN[:3], AR_SLIDES[:3])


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
    # The feature graphic is approved as it stands, so it keeps the original
    # text rendering; only the Apple frames take the bidi fix.
    draw_center(d, 150, t["fg1"], f1, WHITE, lang, cx=cx, isolate_text=False)
    draw_center(d, 150 + f1.size + 40, t["fg2"], f2, AMBER, lang, cx=cx, isolate_text=False)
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
          "6_search", "7_daily", "8_language", "9_dark", "10_dark_quiz"]

# The tablet set has no answered-question frame, so its names are the phone
# set's without the one that frame filled.
TABLET_SLIDES = [k for k in SLIDES if k != "2_explained"]


def tablet_keys(lang):
    """The tablet set's frame names, in order.

    The answered question is the tenth frame. The tablet walk reaches it now,
    and while its capture is missing the set is the nine screens that were
    captured: the slot is left out rather than filled with another screen.
    """
    keys = list(TABLET_SLIDES)
    if has_shot("02_quiz_answered.png", lang):
        keys.insert(1, "2_explained")
    return keys


def wide(lang, w, h, out_path, shot="01_home.png"):
    """Header and search art: the copy in one column, the app's screen in the
    other. The device is as tall as the frame allows (it is the subject), sits
    whole inside a safe margin, and the copy takes the rest of the width.
    """
    set_canvas(w, h)
    t = T[lang]
    b = bg()
    d = ImageDraw.Draw(b)
    im = trim_partial_row(Image.open(shot_path(shot, lang)).convert("RGB"))
    aspect = im.width / im.height
    bz = s(16)
    side = w * 0.045
    # A clear margin above and below the device, not the 2% that left the
    # phone sitting on the image edge (owner review 2026-12-18, finding 5).
    margin = h * 0.055
    ph = int(h - 2 * margin - 2 * bz)
    pw = int(ph * aspect)
    if lang == "ar":
        px = int(side)
        tx0, tx1 = px + pw + 2 * bz + w * 0.04, w - side
    else:
        px = int(w - side - pw)
        tx0, tx1 = side, px - 2 * bz - w * 0.04
    cx, maxw = (tx0 + tx1) / 2, tx1 - tx0
    f1 = fit(d, t["fg1"], lang, int(maxw), s(150))
    f2 = fit(d, t["fg2"], lang, int(maxw), s(64))
    block = f1.size * 1.2 + s(40) + f2.size
    y = (h - block) / 2
    draw_center(d, y, t["fg1"], f1, WHITE, lang, cx=cx)
    draw_center(d, y + f1.size * 1.2 + s(40), t["fg2"], f2, AMBER, lang, cx=cx)
    py = int((h - ph) / 2)
    shot_img = im.resize((pw, ph), Image.LANCZOS)
    outer = [px - bz, py - bz, px + pw + bz, py + ph + bz]
    shadow_rr(b, outer, s(70))
    d = ImageDraw.Draw(b)
    d.rounded_rectangle(outer, s(70), fill=(12, 18, 32))
    d.rounded_rectangle([outer[0] + s(3), outer[1] + s(3), outer[2] - s(3), outer[3] - s(3)],
                        s(67), outline=(70, 86, 120), width=s(3))
    m = Image.new("L", (pw, ph), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, pw, ph], s(54), fill=255)
    b.paste(shot_img, (px, py), m)
    b.convert("RGB").save(out_path, "PNG")
    print("wrote", out_path, "device", pw, "x", ph, "of", w, h)


def _bar_white_frac(a, y):
    """Share of a row that is the system navigation bar's own white."""
    row = a.crop((0, y, a.width, y + 1))
    r, g, b = row.split()
    m = ImageChops.multiply(r.point(lambda v: 255 if v >= 246 else 0),
                            g.point(lambda v: 255 if v >= 246 else 0))
    m = ImageChops.multiply(m, b.point(lambda v: 255 if v >= 252 else 0))
    return m.histogram()[255] / a.width


def app_window_bottom(img):
    """The last row of the app's own window in a tablet capture.

    A fixed fraction of the height is not safe: the light captures end their
    window at y=1464 and the dark ones at y=1480, and the system gesture bar
    under it is the same white on both. A flat 1490px crop therefore left an
    11px white strip along the bottom of every dark frame - a system bar, not
    the app, glaring under a dark theme. The bar is the last band of the
    system's own white, so the crop is that band's first row: the window's
    bottom, with the launcher's taskbar and navigation row below it gone.
    """
    a = img.convert("RGB")
    h = a.height
    # The gesture bar is the first run of the system's white above the
    # launcher's taskbar; the taskbar's own row of icons sits under it, so the
    # band is found from the top of the chrome, not the bottom of the image.
    for y in range(max(0, h - 300), h - 8):
        if _bar_white_frac(a, y) <= 0.98:
            continue
        if _bar_white_frac(a, y - 1) > 0.98:
            continue                  # not the top of the band
        if all(_bar_white_frac(a, y + k) > 0.98 for k in range(1, 9)):
            return y
    return h                          # no system bar in this capture


def tablet_frames(lang):
    """iPad frames: the copy across the top, the app's own tablet layout on a
    tablet body filling the frame under it. Same topics as the phone set, each
    from its own screen. The answered question is not here: the tablet walk
    reaches the review list but has never opened a question from it, so the
    frame it would fill is left out rather than filled with something else.

    The app's tablet layout uses the width (two columns on the home screen, a
    full-width reading column), so the body is shown wide and whole rather than
    as a phone column in a field of navy (owner review, Telegram 175572705).
    """
    t = T[lang]
    # Each screen carries the headline that names what it shows. The search
    # screen is out of this set for the same reason it is out of the phone set:
    # its results list keeps the field focused, so the frame carries a caret.
    # The review list takes the slot, under the headline about the questions
    # answered wrong, and the domains list takes "one domain at a time".
    shots = [("01_home.png", t["h"][0])]
    # The answered question is the tenth frame, and it is only in the set when
    # the walk actually captured it: a missing capture takes the slot out rather
    # than filling it with a screen that is already in the set.
    if has_shot("02_quiz_answered.png", lang):
        shots.append(("02_quiz_answered.png", t["h"][1]))
    shots += [("04_exam.png", t["h"][5]), ("05_stats.png", t["h"][3]),
              ("06_practice.png", t["h"][4]), ("13_mock.png", t["h"][2]),
              ("11_daily.png", t["h"][9]), ("10_review.png", t["h"][8]),
              ("08_dark_home.png", t["h"][10]),
              ("07_dark_quiz.png", ("تدرّب", "في الوضع الليلي"))]
    keys = tablet_keys(lang)
    if len(keys) != len(shots):
        raise SystemExit(
            f"tablet frames: {len(shots)} shots but {len(keys)} frame names")
    for idx, (shot, lines) in enumerate(shots, start=1):
        key = keys[idx - 1]
        b = bg()
        d = ImageDraw.Draw(b)
        tx0, tx1 = W * 0.06, W * 0.94
        cx = (tx0 + tx1) / 2
        f = fit(d, max(lines, key=len), lang, int(tx1 - tx0), s(150))
        y = s(96)
        draw_center(d, y, lines[0], f, WHITE, lang, cx=cx)
        draw_center(d, y + int(f.size * 1.25), lines[1], f, AMBER, lang, cx=cx)
        head_bottom = y + int(f.size * 2.35)
        # The device is the whole screen of the app at tablet width: nothing
        # trimmed off the bottom (that hid the layout's own empty space and
        # left a squat device in a field of navy) and nothing cropped off the
        # top (that sliced the progress bar). It fills what the copy leaves,
        # with a margin on every side.
        shot_img = Image.open(shot_path(shot, lang)).convert("RGB")
        # The iPad set is composed from the tablet walk's landscape captures.
        # A phone capture here would be silently pasted into a tablet body -
        # the same screen, the wrong device - so the shape is checked, not
        # assumed.
        if shot_img.width <= shot_img.height:
            raise SystemExit(
                f"tablet frame {idx:02d}: {shot} is {shot_img.size}, not a landscape capture")
        # The tablet capture carries the launcher's taskbar and the system
        # navigation row under the app's own bottom bar. They are the emulator's
        # chrome, not the app, and a store image may not show them, so the
        # capture is cut where the app's window ends.
        shot_img = shot_img.crop(
            (0, 0, shot_img.width, app_window_bottom(shot_img)))
        bz = s(26)
        avail_h = H - head_bottom - s(70) - s(70) - 2 * bz
        if key == "5_trust":
            # the honesty note sits under the device on this frame; reserve its
            # line so the device cannot push it onto the bottom edge
            avail_h -= s(90)
        dw = int(min(W * 0.94 - 2 * bz, avail_h * shot_img.width / shot_img.height))
        dh = int(dw * shot_img.height / shot_img.width)
        shot_img = shot_img.resize((dw, dh), Image.LANCZOS)
        dx = (W - dw) // 2
        top = int(head_bottom + s(70) + max(0, (avail_h - dh) / 2))
        outer = [dx - bz, top - bz, dx + dw + bz, top + dh + bz]
        shadow_rr(b, outer, s(34))
        d = ImageDraw.Draw(b)
        d.rounded_rectangle(outer, s(34), fill=(12, 18, 32))
        d.rounded_rectangle([outer[0] + s(3), outer[1] + s(3), outer[2] - s(3), outer[3] - s(3)], s(31), outline=(70, 86, 120), width=s(3))
        m = Image.new("L", (dw, dh), 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, dw, dh], s(24), fill=255)
        b.paste(shot_img, (dx, top), m)
        if key == "5_trust":
            nf = F(lang, s(34), heavy=False)
            draw_center(ImageDraw.Draw(b), H - s(120), t["note"], nf, (225, 238, 255), lang)
        save(b, f"{lang}_{key}.png")


def apple_ar():
    """The Arabic Apple set, from the same design and the same captures.

    Apple takes 1320x2868, 1179x2556 and 2064x2752, plus the header and search
    creative assets. Every slide is rendered at each size rather than scaled
    from the Play file, so nothing is stretched and the text stays crisp.
    """
    out_root = os.path.join(ROOT, "fastlane", "screenshots", "ar-SA")
    for (w, h), folder, kind in (((1320, 2868), "designed", "phone"),
                                 ((1179, 2556), "designed-1179x2556", "phone"),
                                 ((2752, 2064), "ipad13", "tablet")):
        set_device(kind)
        set_shots(os.path.join(ROOT, "test", "screenshots") +
                  ("/tablet" if kind == "tablet" else ""))
        set_canvas(w, h)
        tmp = os.path.join(ROOT, "store", "out", "apple", f"{w}x{h}")
        set_out(tmp)
        if kind == "tablet":
            tablet_frames("ar")
        else:
            frames("ar")
        dst = os.path.join(out_root, folder)
        os.makedirs(dst, exist_ok=True)
        # The tablet set is held until the app's own tablet layout is fixed
        # (review on musa #3): it keeps the ten frames it already has.
        # The tablet set has no answered-question frame, so its keys are the
        # phone set's without the one that frame filled.
        keys = tablet_keys("ar") if kind == "tablet" else AR_SLIDES
        for old in glob.glob(os.path.join(dst, "*.png")):
            os.remove(old)
        for i, key in enumerate(keys, start=1):
            src = os.path.join(tmp, f"ar_{key}.png")
            shutil.copyfile(src, os.path.join(dst, f"{i:02d}.png"))
        print("apple ar", folder, len(SLIDES))
    set_device("phone")
    set_shots(os.path.join(ROOT, "test", "screenshots"))
    wide("ar", 3840, 1646, os.path.join(out_root, "designed", "header-3840x1646.png"),
         shot="04_exam.png")
    # The search asset shows the search screen, not the home screen.
    wide("ar", 3840, 2560, os.path.join(out_root, "designed", "search-3840x2560.png"),
         shot="09_search.png")


if __name__ == "__main__":
    for l in ("en", "ar", "es"):
        set_canvas(1080, 1920)
        frames(l); feature(l)
        play(l)
    ship()
    play_ar()
    apple_ar()
