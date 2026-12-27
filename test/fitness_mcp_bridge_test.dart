import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:train_libre/features/fitness_mcp/bridge_screen.dart';

void main() {
  testWidgets('never sends a token over remote HTTP', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FitnessBridgeScreen()));
    await tester.enterText(find.byType(TextField).first, 'http://example.org');
    await tester.tap(find.text('Connect'));
    await tester.pump();
    expect(find.textContaining('Use an HTTPS origin'), findsOneWidget);
  });

  testWidgets('write is held for review and can be rejected', (tester) async {
    const token = '0123456789abcdef0123456789abcdef';
    final replies = <dynamic>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer $token');
      if (request.url.path == '/result') {
        replies.add(jsonDecode(request.body));
        return http.Response('{}', 200);
      }
      if (replies.isNotEmpty) return http.Response('', 204);
      return http.Response(
        jsonEncode({
          'id': 'demo',
          'tool': 'log_meal',
          'arguments': {'name': 'Test meal', 'calories': 200, 'proteinG': 16},
        }),
        200,
      );
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: FitnessBridgeScreen()));
      await tester.enterText(find.byType(TextField).last, token);
      await tester.tap(find.text('Connect'));
      await tester.pumpAndSettle();
      expect(replies, isEmpty);
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      expect(replies, [
        {'id': 'demo', 'error': 'Declined on device'},
      ]);
      await tester.tap(find.text('Disconnect'));
      await tester.pump(const Duration(seconds: 2));
    }, () => client);
  });
}
