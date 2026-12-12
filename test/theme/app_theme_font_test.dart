import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:petrol_log/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('both themes load the bundled font without network access', () async {
    GoogleFonts.config.allowRuntimeFetching = false;

    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final text = theme.textTheme;
      for (final style in [text.bodyMedium, text.titleLarge, text.labelSmall]) {
        expect(style?.fontFamily, 'SpaceGrotesk_regular');
      }
    }
    await expectLater(GoogleFonts.pendingFonts(), completes);
  });
}
