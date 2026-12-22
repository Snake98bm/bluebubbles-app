import 'package:bluebubbles/app/layouts/conversation_view/widgets/message/text/desktop_text_selection.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int popups;
  late int outerSecondaryTaps;
  late int doubleTaps;
  final key = GlobalKey<DesktopTextSelectionState>();
  const bubble = ValueKey('bubble');
  const selectionColor = Color(0x59FFFFFF);

  Future<void> pump(WidgetTester tester) async {
    popups = 0;
    outerSecondaryTaps = 0;
    doubleTaps = 0;
    // Mirrors MessagePopupHolder (right-click, double-tap) around TextBubble, with the bubble padding inside
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GestureDetector(
              onSecondaryTapUp: (_) => outerSecondaryTaps++,
              onDoubleTap: () => doubleTaps++,
              child: DesktopTextSelection(
                key: key,
                onSecondaryClick: () => popups++,
                selectionColor: selectionColor,
                child: Container(
                  key: bubble,
                  padding: const EdgeInsets.fromLTRB(15, 8, 25, 8),
                  child: Builder(
                    builder: (context) => RichText(
                      text: const TextSpan(text: 'Your code is 123456 for login', style: TextStyle(fontSize: 20)),
                      selectionRegistrar: SelectionContainer.maybeOf(context),
                      selectionColor: DefaultSelectionStyle.of(context).selectionColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> rightClick(WidgetTester tester, Offset at) async {
    final gesture = await tester.startGesture(at, kind: PointerDeviceKind.mouse, buttons: kSecondaryButton);
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<void> dragSelect(WidgetTester tester, Offset from, Offset to) async {
    final gesture = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
    await tester.pump();
    // A first small step, like a real mouse, so the drag has to win the gesture arena over any outer drag
    await gesture.moveBy(Offset((to - from).dx.sign * 3, 0));
    await tester.pump();
    await gesture.moveTo(to);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Offset textStart(WidgetTester tester) => tester.getTopLeft(find.byType(RichText).last) + const Offset(2, 10);
  Offset textMiddle(WidgetTester tester) => tester.getCenter(find.byType(RichText).last);
  Offset textEnd(WidgetTester tester) => tester.getTopRight(find.byType(RichText).last) + const Offset(-2, 10);

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);

  testWidgets('right-click with nothing selected opens the popup', (tester) async {
    await pump(tester);
    await rightClick(tester, textMiddle(tester));
    expect(popups, 1);
    expect(find.text('Copy'), findsNothing);
  }, variant: windows);

  testWidgets('drag selects part of the text and right-click on it shows Copy, not the popup', (tester) async {
    await pump(tester);
    await dragSelect(tester, textStart(tester), textMiddle(tester));
    final selected = key.currentState!.selectedText;
    expect(selected, isNotEmpty);
    expect('Your code is 123456 for login'.startsWith(selected), isTrue);

    await rightClick(tester, textStart(tester) + const Offset(4, 0));
    expect(popups, 0);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Select all'), findsOneWidget);

    await tester.tap(find.text('More Options'));
    await tester.pumpAndSettle();
    expect(popups, 1);
  }, variant: windows);

  testWidgets('right-click outside the selection clears it and opens the popup', (tester) async {
    await pump(tester);
    await dragSelect(tester, textStart(tester), textMiddle(tester));
    await rightClick(tester, textEnd(tester));
    expect(key.currentState!.selectedText, isEmpty);
    expect(popups, 1);
  }, variant: windows);

  testWidgets('copy puts only the selected text on the clipboard', (tester) async {
    final clipboard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard.add((call.arguments as Map)['text'] as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pump(tester);
    await dragSelect(tester, textStart(tester), textMiddle(tester));
    final selected = key.currentState!.selectedText;
    await rightClick(tester, textStart(tester) + const Offset(4, 0));
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(clipboard, [selected]);
  }, variant: windows);

  testWidgets('double-click stays with the message (quick tapback / popup)', (tester) async {
    await pump(tester);
    await tester.tapAt(textMiddle(tester), kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(textMiddle(tester), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(doubleTaps, 1);
    expect(outerSecondaryTaps, 0);
  }, variant: windows);

  testWidgets('a drag can start in the bubble padding, just past the last character', (tester) async {
    await pump(tester);
    final text = tester.getRect(find.byType(RichText).last);
    expect(tester.getRect(find.byKey(bubble)).right, greaterThan(text.right + 10));
    await dragSelect(tester, Offset(text.right + 6, text.center.dy), textMiddle(tester));
    final selected = key.currentState!.selectedText;
    expect(selected, isNotEmpty);
    expect('Your code is 123456 for login'.endsWith(selected), isTrue);
  }, variant: windows);

  testWidgets('the text gets the selection color', (tester) async {
    await pump(tester);
    expect(tester.widget<RichText>(find.byType(RichText).last).selectionColor, selectionColor);
  }, variant: windows);
}
