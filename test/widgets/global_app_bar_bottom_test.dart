import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:train_libre/widgets/common/global_app_bar.dart';

void main() {
  testWidgets('app bar bottom receives taps and horizontal drags', (
    tester,
  ) async {
    var taps = 0;
    var drags = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: GlobalAppBar(
            title: 'Statistics',
            bottom: GestureDetector(
              onTap: () => taps++,
              onHorizontalDragUpdate: (_) => drags++,
              child: const SizedBox.expand(child: Text('Date filters')),
            ),
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );

    expect(find.text('Date filters'), findsOneWidget);
    await tester.tap(find.text('Date filters'));
    expect(taps, 1);
    await tester.drag(find.text('Date filters'), const Offset(-80, 0));
    expect(drags, greaterThan(0));
  });

  testWidgets(
    'GlobalAppBar covers the toolbar without compositing a backdrop while scrolling',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(
            extendBodyBehindAppBar: true,
            appBar: GlobalAppBar(title: 'Statistiken'),
            body: SizedBox.expand(),
          ),
        ),
      );

      final blurFinder = find.descendant(
        of: find.byType(GlobalAppBar),
        matching: find.byType(ProgressiveBlur),
      );
      expect(blurFinder, findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
      final toolbar = tester.widget<AppBar>(find.byType(AppBar));
      expect(toolbar.backgroundColor, ThemeData.dark().scaffoldBackgroundColor);
      expect(toolbar.backgroundColor!.a, 1);
      final border = toolbar.shape! as Border;
      expect(border.bottom.width, 1);
      expect(border.bottom.color, ThemeData.dark().colorScheme.outlineVariant);
      expect(
        tester.getRect(find.byType(AppBar)),
        tester.getRect(find.byType(GlobalAppBar)),
      );
      expect(find.text('Statistiken'), findsOneWidget);
    },
  );
}
