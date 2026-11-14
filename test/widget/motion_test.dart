import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/widgets/motion.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

Widget _count(double v) =>
    CountUp(value: v, builder: (_, x) => Text(x.toStringAsFixed(0)));

void main() {
  testWidgets('CountUp counts from 0 to the value, then rolls to a new one', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_count(1000)));
    expect(find.text('0'), findsOneWidget);

    // It is on screen, so counting starts on the next frame.
    await tester.pump();
    await tester.pump(LifeFlowMotion.countDuration ~/ 2);
    final mid = int.parse(tester.widget<Text>(find.byType(Text)).data!);
    expect(mid, inExclusiveRange(0, 1000));

    await tester.pumpAndSettle();
    expect(find.text('1000'), findsOneWidget);

    // Month changes: rolls from 1000 down to 400, not from 0.
    await tester.pumpWidget(_host(_count(400)));
    await tester.pump(const Duration(milliseconds: 50));
    final rolling = int.parse(tester.widget<Text>(find.byType(Text)).data!);
    expect(rolling, greaterThan(400));
    await tester.pumpAndSettle();
    expect(find.text('400'), findsOneWidget);
  });

  testWidgets('with animations turned off the final value shows at once', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_count(1000), disableAnimations: true));
    expect(find.text('1000'), findsOneWidget);
  });

  testWidgets('EntranceMotion fades in and leaves no timers behind', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const EntranceMotion(index: 3, child: Text('card'))),
    );
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0);
    // Index 3 waits 3 stagger steps before it starts.
    await tester.pump(LifeFlowMotion.entranceStagger * 3);
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
  });

  testWidgets('GrowIn goes from 0 to 1 once on screen', (tester) async {
    final seen = <double>[];
    await tester.pumpWidget(
      _host(
        GrowIn(
          builder: (_, p) {
            seen.add(p);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    expect(seen.first, 0);
    expect(seen.last, 1);
  });

  testWidgets('a chart further down waits until it is scrolled into view', (
    tester,
  ) async {
    final seen = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          // Like the dashboard: one column, all built, taller than the screen.
          body: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 2000), // the top of the dashboard
                GrowIn(
                  builder: (_, p) {
                    seen.add(p);
                    return const SizedBox(height: 200);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(seen.last, 0, reason: 'still off screen');

    Scrollable.of(tester.element(find.byType(GrowIn))).position.jumpTo(1600);
    await tester.pump();
    await tester.pump(); // seen after layout, rebuilt next frame
    expect(seen.last, 1, reason: 'scrolled into view');
  });

  test('staggeredEntrances wraps cards but leaves spacers alone', () {
    final out = staggeredEntrances([
      const Text('a'),
      const SizedBox(height: 8),
      const Divider(),
      const Text('b'),
    ], firstStyle: EntranceStyle.flip);
    expect(out[0], isA<EntranceMotion>());
    expect((out[0] as EntranceMotion).style, EntranceStyle.flip);
    expect((out[0] as EntranceMotion).index, 0);
    expect(out[1], isA<SizedBox>());
    expect(out[2], isA<Divider>());
    final b = out[3] as EntranceMotion;
    expect(b.style, EntranceStyle.rise);
    expect(b.index, 1, reason: 'spacers do not use a stagger step');
  });

  testWidgets('Pressable shrinks while held and still passes the tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Pressable(
          child: TextButton(onPressed: () => taps++, child: const Text('Go')),
        ),
      ),
    );
    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(scale(), 1);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Go')),
    );
    await tester.pump();
    expect(scale(), lessThan(1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scale(), 1);
    expect(taps, 1);
  });

  testWidgets('Pressable does nothing when animations are off', (tester) async {
    await tester.pumpWidget(
      _host(const Pressable(child: Text('x')), disableAnimations: true),
    );
    expect(find.byType(AnimatedScale), findsNothing);
  });
}
