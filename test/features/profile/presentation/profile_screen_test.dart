import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:train_libre/data/drift_database.dart' as db;
import 'package:train_libre/features/profile/domain/repositories/profile_repository.dart';
import 'package:train_libre/features/profile/presentation/profile_screen.dart';
import 'package:train_libre/generated/app_localizations.dart';
import 'package:train_libre/services/profile_service.dart';

class _EmptyProfile extends Fake implements IProfileRepository {
  @override
  Future<db.Profile?> getUserProfile() async => null;
}

void main() {
  testWidgets(
    'Profile keeps goals and daily targets distinct on compact screens',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: ProfileService(),
          child: MaterialApp(
            theme: ThemeData.dark(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ProfileScreen(repository: _EmptyProfile()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your Name'), findsOneWidget);
      expect(find.text('My goals'), findsOneWidget);
      expect(find.text('Active Goal · Goal History'), findsOneWidget);
      expect(find.text('Daily Targets'), findsOneWidget);
      expect(find.text('Calories, Macronutrients & Water'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
