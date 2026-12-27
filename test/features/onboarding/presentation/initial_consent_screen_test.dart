import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:train_libre/features/onboarding/presentation/initial_consent_screen.dart';
import 'package:train_libre/widgets/common/app_button.dart';
import 'package:train_libre/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'InitialConsentScreen button remains disabled until GDPR consent checkbox is checked',
    (tester) async {
      await tester.pumpWidget(
        _wrap(const InitialConsentScreen(nextScreen: Text('Next Screen'))),
      );
      await tester.pumpAndSettle();

      final checkbox = find.byType(Checkbox);
      final accept = find.byType(AppButton);
      expect(tester.widget<Checkbox>(checkbox).value, isFalse);
      expect(tester.widget<AppButton>(accept).onPressed, isNull);

      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(checkbox).value, isTrue);
      expect(tester.widget<AppButton>(accept).onPressed, isNotNull);

      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(tester.widget<AppButton>(accept).onPressed, isNull);
    },
  );
}
