import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:train_libre/features/settings/presentation/widgets/bonsai_settings.dart';
import 'package:train_libre/generated/app_localizations.dart';
import 'package:train_libre/services/bonsai_service.dart';

class _Model implements BonsaiService {
  var installed = false;
  late Completer<void> transfer;

  @override
  Future<bool> isInstalled() async => installed;

  @override
  Future<void> download({required void Function(double) onProgress}) async {
    transfer = Completer<void>();
    onProgress(.5);
    await transfer.future;
    installed = true;
    onProgress(1);
  }

  @override
  void cancelDownload() => transfer.completeError(StateError('Cancelled'));

  @override
  Future<void> remove() async => installed = false;

  @override
  Future<String> generate({
    required String systemPrompt,
    required String prompt,
  }) async => 'OK';
}

void main() {
  late _Model model;
  late bool tested;
  setUp(() {
    model = _Model();
    tested = false;
  });

  Widget app() => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: BonsaiSettings(
        service: model,
        onTest: () => tested = true,
        isTesting: false,
      ),
    ),
  );

  testWidgets('cancel, retry, and test a completed local model', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Test'), findsNothing);
    await tester.tap(find.text('Download · 2.56 GB'));
    await tester.pump();
    expect(find.textContaining('50%'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Download failed'), findsNothing);
    expect(model.installed, isFalse);

    await tester.tap(find.text('Download · 2.56 GB'));
    await tester.pump();
    model.transfer.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test'));
    expect(tested, isTrue);
  });

  testWidgets(
    'failed verification allows retry and leaving cancels the retry',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final download = find.text('Download · 2.56 GB');
      await tester.tap(download);
      await tester.pump();
      model.transfer.completeError(StateError('Verification failed'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Download failed'), findsOneWidget);
      expect(find.text('Test'), findsNothing);
      await tester.tap(download);
      await tester.pump();
      expect(find.textContaining('Download failed'), findsNothing);
      expect(model.transfer.isCompleted, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(model.transfer.isCompleted, isTrue);
      expect(model.installed, isFalse);
    },
  );

  testWidgets('removal requires explicit confirmation', (tester) async {
    model.installed = true;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final remove = find.textContaining('Remove model');
    await tester.tap(remove);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(model.installed, isTrue);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(model.installed, isFalse);
    expect(find.text('Download · 2.56 GB'), findsOneWidget);
  });
}
