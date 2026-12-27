import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:train_libre/features/onboarding/presentation/widgets/welcome_slide.dart';
import 'package:train_libre/generated/app_localizations.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'Setup and restore are reachable on a narrow phone in $brightness',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 568));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final actions = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WelcomeSlide(
                isRestoring: false,
                onContinue: () => actions.add('setup'),
                onRestore: () => actions.add('restore'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Welcome to Upstride'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('onboarding_continue_setup_button')),
        );
        await tester.pumpAndSettle();
        expect(actions, ['setup']);

        final restore = find.text('Restore from Backup');
        await tester.ensureVisible(restore);
        await tester.pumpAndSettle();
        await tester.tap(restore);
        await tester.pumpAndSettle();
        expect(actions, ['setup', 'restore']);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
