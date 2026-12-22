#!/usr/bin/env python3
"""Upload approved English Play images only: 8 phone screenshots + feature graphic.

Package-guarded to com.roidnet.securityplusprep, locale en-US only.
Other locales and image types are untouched. Plain commit = sent for review.
Read-back in a fresh edit compares Play sha256 values with the source files.
"""
import hashlib
import os
import sys

from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account
from PIL import Image

PKG = "com.roidnet.securityplusprep"
LOCALE = "en-US"
ART = sys.argv[1] if len(sys.argv) > 1 else "."
BASE = f"fastlane/metadata/android/{LOCALE}/images"
JOBS = [
    ("featureGraphic", [f"{BASE}/featureGraphic.png"], (1024, 500)),
    (
        "phoneScreenshots",
        [f"{BASE}/phoneScreenshots/designed/{i:02d}.png" for i in range(1, 9)],
        (1080, 1920),
    ),
]

expected = {}
for image_type, files, size in JOBS:
    hashes = []
    for rel in files:
        path = os.path.join(ART, rel)
        if not os.path.exists(path):
            print("MISSING", path)
            sys.exit(1)
        with Image.open(path) as im:
            if im.size != size:
                print("BAD_SIZE", path, im.size, "expected", size)
                sys.exit(1)
        digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
        hashes.append(digest)
        print("SRC", image_type, rel, size, digest)
    if len(set(hashes)) != len(hashes):
        print("DUPLICATE_SOURCE", image_type)
        sys.exit(1)
    expected[image_type] = hashes

creds = service_account.Credentials.from_service_account_file(
    "play-sa.json", scopes=["https://www.googleapis.com/auth/androidpublisher"]
)
s = AuthorizedSession(creds)
B = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"
U = f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{PKG}"

r = s.post(B + "/edits", json={})
print("EDIT", r.status_code)
r.raise_for_status()
eid = r.json()["id"]

for image_type, files, _size in JOBS:
    r = s.delete(f"{B}/edits/{eid}/listings/{LOCALE}/{image_type}")
    print("DELETE", image_type, r.status_code, "" if r.ok else r.text[:300])
    if not r.ok:
        sys.exit(1)
    for rel in files:
        data = open(os.path.join(ART, rel), "rb").read()
        r = s.post(
            f"{U}/edits/{eid}/listings/{LOCALE}/{image_type}?uploadType=media",
            data=data,
            headers={"Content-Type": "image/png"},
        )
        print("UPLOAD", image_type, rel, r.status_code, "" if r.ok else r.text[:300])
        if not r.ok:
            sys.exit(1)

r = s.post(f"{B}/edits/{eid}:validate")
print("VALIDATE", r.status_code, "" if r.ok else r.text[:500])
if not r.ok:
    sys.exit(1)

# Plain commit sends the changes for review.
r = s.post(f"{B}/edits/{eid}:commit")
print("COMMIT_SEND", r.status_code, "" if r.ok else r.text[:500])
if not r.ok:
    sys.exit(1)

# Independent read-back in a fresh edit, then discard that edit.
r = s.post(B + "/edits", json={})
print("READBACK_EDIT", r.status_code)
r.raise_for_status()
rid = r.json()["id"]
ok = True
for image_type, _files, _size in JOBS:
    r = s.get(f"{B}/edits/{rid}/listings/{LOCALE}/{image_type}")
    print("READBACK_GET", image_type, r.status_code)
    if not r.ok:
        print(r.text[:300])
        ok = False
        continue
    images = r.json().get("images", [])
    got = [im.get("sha256") for im in images]
    match = got == expected[image_type]
    print("READBACK", image_type, "count", len(images), "sha_match", match)
    print("READBACK_SHA", image_type, got)
    ok = ok and match
r = s.delete(f"{B}/edits/{rid}")
print("READBACK_EDIT_DELETE", r.status_code)
print("RESULT", "ok" if ok else "mismatch")
sys.exit(0 if ok else 1)
