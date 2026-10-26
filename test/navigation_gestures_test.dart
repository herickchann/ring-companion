import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/widgets/day_history_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'Calendar swipes and controls agree, reduced motion: $reduced',
      (tester) async {
        // Cross both the month boundary and a daylight-saving boundary using
        // calendar dates, not 24-hour durations.
        final today = DateTime(2026, 11, 2);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [todayDateProvider.overrideWithValue(today)],
            child: MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: DayHistoryScreen(
                  title: 'Test history',
                  initialDate: today,
                  dayBuilder: (context, date, showDate) => DayHistoryContent(
                    date: date,
                    children: [
                      Text('${date.year}-${date.month}-${date.day}'),
                      TextButton(
                        onPressed: () => showDate(DateTime(2026, 10, 1)),
                        child: const Text('Jump to October'),
                      ),
                      for (var i = 0; i < 25; i++)
                        SizedBox(height: 64, child: Text('Row $i')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        Future<void> finishTransition() async {
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }

        final pages = find.byKey(const ValueKey('day-history-pages'));
        DateTime selected() =>
            tester.widget<DayPager>(find.byType(DayPager)).date;
        expect(selected(), today);
        await tester.drag(pages, const Offset(-600, 0));
        await finishTransition();
        expect(selected(), today, reason: 'Cannot page into the future');
        await tester.drag(pages, const Offset(600, 0));
        await finishTransition();
        expect(selected(), DateTime(2026, 11, 1));
        await tester.drag(pages, const Offset(600, 0));
        await finishTransition();
        expect(selected(), DateTime(2026, 10, 31));
        await tester.tap(find.byTooltip('Next day'));
        await finishTransition();
        expect(selected(), DateTime(2026, 11, 1));
        await tester.tap(find.byTooltip('Previous day'));
        await finishTransition();
        expect(selected(), DateTime(2026, 10, 31));
        await tester.tap(find.text('Jump to October').hitTestable());
        await finishTransition();
        expect(selected(), DateTime(2026, 10, 1));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
