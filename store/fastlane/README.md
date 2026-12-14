# Store metadata: where the copy lives

The listing text for this app is in `fastlane/metadata/`, one place only:

- `fastlane/metadata/android/<locale>/` — Google Play: `title.txt`,
  `short_description.txt`, `full_description.txt`. Locales: `en-US` (default),
  `ar`, `es-US`.
- `fastlane/metadata/ios/<locale>/` — App Store: `name.txt`, `subtitle.txt`,
  `description.txt`, `keywords.txt`, `privacy_url.txt`, `support_url.txt`.
  Locales: `en-US`, `ar-SA`, `es-MX`.

Nothing under `store/` holds listing copy any more: the older
`store/fastlane/metadata/` tree was a second copy of the same fields and it
disagreed with this one (a 405-character English description against the
869-character one, and two different short descriptions). It was removed on
14 Dec 2026 so nobody can paste the wrong version. `store/listing.md` is the
sheet that maps each field to its file and records the console answers; if it
disagrees with a file under `fastlane/metadata/`, the file is right.

`store/art_manifest.txt`, `store/make_store_graphics.py` and the frames under
`store/` are art, not copy, and are unchanged.

Spanish (`es-US` on Play, `es-MX` on Apple) ships with the Spanish UI. Questions
stay English, and the Spanish listings say so.
