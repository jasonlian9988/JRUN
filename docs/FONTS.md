# Fonts

JRun ships its two fonts inside the app, in `assets/fonts/`. `main.dart` switches off
google_fonts' runtime download (`GoogleFonts.config.allowRuntimeFetching = false`), so text never
needs the network. Debug builds stop at start-up with `Missing bundled font files: ...` when a
file is missing (`lib/theme/app_fonts.dart`).

## Files that must be in `assets/fonts/`

Flat folder (no subfolders: a directory entry in `pubspec.yaml` does not include them). **Do not
rename the font files**: google_fonts finds them by name.

| File | Used by |
|---|---|
| `BarlowCondensed-Bold.ttf` | page titles and all numbers (`AppText.number`, `headlineLg`, `telemetry*`) |
| `PlusJakartaSans-Regular.ttf` | body text (`bodyMd`, `bodySm`, `bodyMuted`) |
| `PlusJakartaSans-Medium.ttf` | small labels (`labelUnit`, `labelCaption`) |
| `PlusJakartaSans-SemiBold.ttf` | list row titles (`rowTitle`) |
| `PlusJakartaSans-Bold.ttf` | headings, buttons, links (`headlineMd`, `headlineSm`, `labelAction`, `link`) |
| `OFL-BarlowCondensed.txt` | licence of Barlow Condensed (copy of the `OFL.txt` from its download) |
| `OFL-PlusJakartaSans.txt` | licence of Plus Jakarta Sans (copy of the `OFL.txt` from its download) |

No italic and no other weights are used. Do not add the variable-font files: their names do not
end in `<Family>-<Weight>`, so google_fonts ignores them (and they only make the app bigger).

## Where to get them

1. fonts.google.com, search "Barlow Condensed", download the family. Copy `BarlowCondensed-Bold.ttf`
   and `OFL.txt` (rename it `OFL-BarlowCondensed.txt`).
2. Same for "Plus Jakarta Sans". The four static files are usually inside a `static/` folder of the
   zip. If the zip only contains variable fonts, stop and ask: google_fonts cannot use those.

## Checks

```
flutter analyze
flutter test        # app_fonts_test: file list vs. what AppText really asks for
flutter run         # debug: stops at start-up if a file is missing
```

Offline check on a phone (the order matters):

1. Uninstall JRun from the phone. A font that an older build downloaded stays in the app's
   storage and would hide a missing file (see "Sources" below); "Clear cache" does not remove it.
2. Install and run the new debug build with internet, log in. Nothing is downloaded any more.
3. Airplane mode on, force-stop JRun, open it. Look at Home, Events, Rank, Profile, Run (start a
   run screen) and an Activity detail, then log out and look at Login, Register and Forgot
   password (log out works offline).
4. Numbers and page titles must be Barlow Condensed (tall and narrow), all other text Plus Jakarta
   Sans (geometric, round). The Run console must not print `google_fonts was unable to load font`.

Text without an `AppText` style uses the system font (Roboto): the two SnackBars
(`lib/utils/link_opener.dart`, `lib/views/run/run_screen.dart`), button tooltips, the OpenStreetMap
attribution (`lib/widgets/route_maps.dart`) and the debug-only tile-error line in the Run screen.

## Changing a font or a weight later

A new weight or family in `AppText` needs its file in `assets/fonts/`, an entry in
`requiredFontFiles` (`lib/theme/app_fonts.dart`) and a row in `test/app_fonts_test.dart`; that test
fails until all three agree. `copyWith(fontWeight: ...)` on an `AppText` style does **not** load
another file: Flutter makes the existing face bolder. Ask `GoogleFonts` for the weight (in
`AppText`) if a real SemiBold/Bold is needed.

## Sources (google_fonts 9.0.0, `C:\Users\ASUS\AppData\Local\Pub\Cache\hosted\pub.dev\google_fonts-9.0.0\`)

- `README.md` 157-194: bundling steps (any asset folder, files must keep their names);
  196-215: licences and `LicenseRegistry`.
- `lib/src/google_fonts_base.dart` 296-321 `findFamilyWithVariantAssetPath`: an asset matches when
  its name without `.ttf`/`.otf` ends with `<Family>-<Weight>`, in any folder.
- `lib/src/google_fonts_base.dart` 127-202 `loadFontIfNecessary`: order is bundled asset (143-154),
  font saved on the device (156-164), HTTP only when allowed (166-171); otherwise it throws (172-178).
  The error is only logged (179-201) and then ignored by the caller (107-109), so the text silently
  falls back to the system font: that is why `verifyBundledFonts` exists.
- `lib/src/google_fonts_all_parts.dart` 58-60 and `lib/src/google_fonts_config.dart` 13:
  `GoogleFonts.config.allowRuntimeFetching`, default `true`.
- `lib/src/google_fonts_family_with_variant.dart` 23-25 and `lib/src/google_fonts_variant.dart`
  116-125, 177-185: file name = `<Family>-<Weight name>` (Regular, Medium, SemiBold, Bold ...).
  The families are `BarlowCondensed` (`google_fonts_parts/part_b.dart` 3720) and `PlusJakartaSans`
  (`google_fonts_parts/part_p.dart` 16478).
- `lib/src/file_io_desktop_and_mobile.dart` 51-62: downloaded fonts are stored in
  `getApplicationSupportDirectory()`, which is `filesDir` on Android
  (`path_provider_android-2.3.1/lib/src/path_provider_android_real.dart` 28-33), not in the cache.

## Licence

Both fonts are under the SIL Open Font License 1.1. Copyright lines from the bundled files:
Barlow Condensed: "Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow)";
Plus Jakarta Sans: "Copyright 2020 The Plus Jakarta Sans Project Authors
(https://github.com/tokotype/PlusJakartaSans)". The licence texts are bundled next to the
fonts (the OFL requires them to travel with the fonts). The app has no licence screen; if one is
added, register the texts with `LicenseRegistry` (README 196-215).
