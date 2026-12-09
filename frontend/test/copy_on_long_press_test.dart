import 'package:basement_music/widgets/copy_on_long_press.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> clipboard;

  setUp(() {
    clipboard = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  Future<int Function()> pump(WidgetTester tester, {String text = 'Some Long Track Name'}) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          // Mirrors the app shell, which wraps every page in a SelectionArea.
          body: SelectionArea(
            child: GestureDetector(
              onTap: () => taps++,
              child: CopyOnLongPress(text: text, label: 'Track name', child: Text(text)),
            ),
          ),
        ),
      ),
    );
    return () => taps;
  }

  testWidgets('long-press copies the whole name, not a single word', (tester) async {
    await pump(tester);

    await tester.longPress(find.text('Some Long Track Name'));
    await tester.pumpAndSettle();

    expect(clipboard, ['Some Long Track Name']);
    expect(find.text('Track name copied'), findsOneWidget);
  });

  testWidgets('tap still reaches the surrounding widget', (tester) async {
    final taps = await pump(tester);

    await tester.tap(find.text('Some Long Track Name'));
    await tester.pumpAndSettle();

    expect(taps(), 1);
    expect(clipboard, isEmpty);
  });

  testWidgets('empty text is not copied', (tester) async {
    await pump(tester, text: '');

    await tester.longPress(find.byType(CopyOnLongPress), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(clipboard, isEmpty);
  });
}
