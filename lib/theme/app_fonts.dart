import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Font files the app ships in `assets/fonts/`, named the way google_fonts
/// looks for them: `<family>-<weight>.ttf` (README "Bundling fonts when
/// releasing"; `findFamilyWithVariantAssetPath` in google_fonts_base.dart).
///
/// One entry per variant that `AppText` asks for. `test/app_fonts_test.dart`
/// fails when `AppText` and this list drift apart, and `docs/FONTS.md` says
/// where to get the files.
const List<String> requiredFontFiles = [
  'BarlowCondensed-Bold',
  'PlusJakartaSans-Regular',
  'PlusJakartaSans-Medium',
  'PlusJakartaSans-SemiBold',
  'PlusJakartaSans-Bold',
];

/// The entries of [requiredFontFiles] that no path in [assetPaths] provides.
///
/// Same rule as google_fonts: an asset provides an entry when its name,
/// without `.ttf` / `.otf`, ends with it. The folder does not matter.
List<String> missingFontFiles(Iterable<String> assetPaths) {
  final names = <String>[
    for (final path in assetPaths)
      if (path.endsWith('.ttf') || path.endsWith('.otf'))
        path.substring(0, path.length - 4),
  ];
  return [
    for (final required in requiredFontFiles)
      if (!names.any((name) => name.endsWith(required))) required,
  ];
}

/// Debug builds only: stops the app at start-up when a font file is missing
/// from the asset bundle.
///
/// With runtime fetching switched off, google_fonts alone would only print one
/// log line for a missing file (it ignores the error) and draw the text in the
/// system font, which is easy to miss. This check looks at the asset bundle
/// itself, so a font that an earlier run left in the app's storage cannot
/// hide a missing file either.
Future<void> verifyBundledFonts() async {
  if (!kDebugMode) return;
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final missing = missingFontFiles(manifest.listAssets());
  if (missing.isEmpty) return;
  throw StateError(
    'Missing bundled font files: ${missing.join(', ')}. '
    'Put the .ttf files in assets/fonts/ (see docs/FONTS.md). '
    'The app does not download fonts at runtime.',
  );
}
