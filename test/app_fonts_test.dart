import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:JRun/theme/app_fonts.dart';
import 'package:JRun/theme/app_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // No network in tests: a font that is not bundled only prints one log line.
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  List<String> allRequiredExcept(String name) => [
    for (final f in requiredFontFiles)
      if (f != name) 'assets/fonts/$f.ttf',
  ];

  group('missingFontFiles', () {
    test('nothing bundled: every required file is missing', () {
      expect(missingFontFiles(const []), requiredFontFiles);
    });

    test('all required files bundled: nothing is missing', () {
      expect(
        missingFontFiles([for (final f in requiredFontFiles) 'assets/fonts/$f.ttf']),
        isEmpty,
      );
    });

    test('reports only the file that is missing', () {
      expect(
        missingFontFiles(allRequiredExcept('PlusJakartaSans-Medium')),
        ['PlusJakartaSans-Medium'],
      );
    });

    test('the folder does not matter, subfolders and .otf count', () {
      final assets = [
        'fonts/deep/BarlowCondensed-Bold.ttf',
        'PlusJakartaSans-Regular.otf',
        'x/PlusJakartaSans-Medium.ttf',
        'PlusJakartaSans-SemiBold.ttf',
        'a/b/c/PlusJakartaSans-Bold.ttf',
      ];
      expect(missingFontFiles(assets), isEmpty);
    });

    test('another weight does not stand in for a missing one', () {
      final assets = [
        ...allRequiredExcept('PlusJakartaSans-Bold'),
        'assets/fonts/PlusJakartaSans-ExtraBold.ttf',
      ];
      expect(missingFontFiles(assets), ['PlusJakartaSans-Bold']);
    });

    test('a variable font file is not found by google_fonts, so it does not count', () {
      final assets = [
        ...allRequiredExcept('PlusJakartaSans-Regular'),
        'assets/fonts/PlusJakartaSans[wght].ttf',
        'assets/fonts/PlusJakartaSans-VariableFont_wght.ttf',
      ];
      expect(missingFontFiles(assets), ['PlusJakartaSans-Regular']);
    });

    test('another family with a similar name does not count', () {
      final assets = [
        ...allRequiredExcept('BarlowCondensed-Bold'),
        'assets/fonts/Barlow-Bold.ttf',
      ];
      expect(missingFontFiles(assets), ['BarlowCondensed-Bold']);
    });

    test('licence files and other assets are ignored', () {
      final assets = [
        'assets/fonts/.gitkeep',
        'assets/fonts/OFL-BarlowCondensed.txt',
        'assets/images/logo.png',
      ];
      expect(missingFontFiles(assets), requiredFontFiles);
    });
  });

  group('AppText and requiredFontFiles', () {
    test('AppText asks for exactly the variants that are bundled', () {
      // google_fonts names the family it hands to Flutter '<Family>_<variant>'
      // (google_fonts_base.dart, googleFontsTextStyle).
      const fileForFamily = {
        'BarlowCondensed_700': 'BarlowCondensed-Bold',
        'PlusJakartaSans_regular': 'PlusJakartaSans-Regular',
        'PlusJakartaSans_500': 'PlusJakartaSans-Medium',
        'PlusJakartaSans_600': 'PlusJakartaSans-SemiBold',
        'PlusJakartaSans_700': 'PlusJakartaSans-Bold',
      };
      final styles = <TextStyle>[
        AppText.number(12),
        AppText.telemetry,
        AppText.telemetrySm,
        AppText.headlineLg,
        AppText.headlineMd,
        AppText.headlineSm,
        AppText.rowTitle,
        AppText.bodyMd,
        AppText.bodyMuted,
        AppText.bodySm,
        AppText.labelUnit,
        AppText.labelAction,
        AppText.link,
        AppText.labelCaption,
      ];
      expect(
        {for (final s in styles) s.fontFamily},
        fileForFamily.keys.toSet(),
        reason:
            'AppText asks for a font variant that is not listed here. Add the '
            '.ttf to assets/fonts/, to requiredFontFiles and to this table.',
      );
      expect(fileForFamily.values.toSet(), requiredFontFiles.toSet());
    });
  });
}
