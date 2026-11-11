import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/leaderboard_rules.dart';
import 'package:JRun/models/leaderboard_entry.dart';
import 'package:JRun/theme/app_colors.dart';
import 'package:JRun/theme/app_motion.dart';
import 'package:JRun/widgets/stat_value.dart';
import 'package:JRun/views/rank/rank_screen.dart';

LeaderboardEntry e(String uid, String name, double km) =>
    LeaderboardEntry(uid: uid, displayName: name, totalDistanceKm: km);

// Without the bundled fonts the test font is wider than the real ones (every
// glyph is one em wide), with them it is the real font. Either way nothing
// may overflow.
final _longChinese = '阿诚' * 15;
const _longMalay = 'Muhammad Aiman Hakim bin Abdul Rahman Al-Hafiz bin Ismail';

List<RankedEntry> _rows() => rankEntries([
  e('me', _longMalay, 12345.67),
  e('a', _longChinese, 20),
  e('b', 'Mei', 12),
  e('c', 'Ravi', 12),
  e('d', 'Siti', 5),
]);

Future<void> _pump(
  WidgetTester tester,
  double width,
  Widget child, {
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: disableAnimations),
        child: app!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
  await tester.pump();
}

/// How much of its track each bar covers right now, row by row.
List<double> _bars(WidgetTester tester) => [
  for (final w in tester.widgetList<FractionallySizedBox>(
    find.byType(FractionallySizedBox),
  ))
    w.widthFactor!,
];

/// Lets the bars finish (a controller is only done when more than its
/// duration has passed).
Future<void> _finishBars(WidgetTester tester) async {
  await tester.pump(AppMotion.long);
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  group('RankListCard layout', () {
    for (final width in [360.0, rankContentMaxWidth, 900.0]) {
      testWidgets('long names and a big total fit at ${width.toInt()} px', (
        tester,
      ) async {
        final rows = _rows();
        await _pump(
          tester,
          width,
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: rankContentMaxWidth),
            child: RankListCard(
              rows: rows,
              myUid: 'me',
              hint: 'You lead by 12325.7 km',
              leaderTotalKm: rows.first.totalDistanceKm,
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(RankListCard), findsOneWidget);
      });
    }

    testWidgets('a row without a leader total draws no bars', (tester) async {
      await _pump(
        tester,
        360,
        RankListCard(rows: _rows(), myUid: 'x', leaderTotalKm: null),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty list still builds', (tester) async {
      await _pump(tester, 360, const RankListCard(rows: [], myUid: 'x'));
      expect(tester.takeException(), isNull);
    });
  });

  group('RankListCard bars move', () {
    testWidgets('they grow from 0 when the list first appears', (tester) async {
      final rows = rankEntries([e('a', 'A', 20), e('b', 'B', 10)]);
      await _pump(
        tester,
        360,
        RankListCard(rows: rows, myUid: 'x', leaderTotalKm: 20),
      );
      expect(_bars(tester), [0.0, 0.0]);

      await tester.pump(const Duration(milliseconds: 150));
      final mid = _bars(tester);
      expect(mid[0], inExclusiveRange(0.0, 1.0));
      expect(mid[1], inExclusiveRange(0.0, 0.5));

      await _finishBars(tester);
      expect(_bars(tester), [closeTo(1.0, 1e-9), closeTo(0.5, 1e-9)]);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a bar keeps following its runner when the order changes', (
      tester,
    ) async {
      final before = rankEntries([e('a', 'A', 20), e('b', 'B', 10)]);
      await _pump(
        tester,
        360,
        RankListCard(rows: before, myUid: 'x', leaderTotalKm: 20),
      );
      await _finishBars(tester); // a: 1.0, b: 0.5

      // b overtakes a: b is now the first row.
      final after = rankEntries([e('b', 'B', 30), e('a', 'A', 20)]);
      await _pump(
        tester,
        360,
        RankListCard(rows: after, myUid: 'x', leaderTotalKm: 30),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final mid = _bars(tester);
      expect(mid[0], inExclusiveRange(0.5, 1.0), reason: 'b grows from 0.5 to 1');
      expect(
        mid[1],
        inExclusiveRange(2 / 3, 1.0),
        reason: 'a shrinks from 1 to 2/3',
      );
      await _finishBars(tester);
      expect(_bars(tester), [closeTo(1.0, 1e-9), closeTo(2 / 3, 1e-9)]);
    });

    testWidgets('a refresh with the same totals does not move anything', (
      tester,
    ) async {
      final rows = rankEntries([e('a', 'A', 20), e('b', 'B', 10)]);
      await _pump(
        tester,
        360,
        RankListCard(rows: rows, myUid: 'x', leaderTotalKm: 20),
      );
      await _finishBars(tester);
      await _pump(
        tester,
        360,
        RankListCard(
          rows: rankEntries([e('a', 'A', 20), e('b', 'B', 10)]),
          myUid: 'x',
          leaderTotalKm: 20,
        ),
      );
      expect(tester.hasRunningAnimations, isFalse);
      expect(_bars(tester), [closeTo(1.0, 1e-9), closeTo(0.5, 1e-9)]);
    });

    testWidgets('with "Remove animations" the bars are full at once', (
      tester,
    ) async {
      final rows = rankEntries([e('a', 'A', 20), e('b', 'B', 10)]);
      await _pump(
        tester,
        360,
        RankListCard(rows: rows, myUid: 'x', leaderTotalKm: 20),
        disableAnimations: true,
      );
      expect(_bars(tester), [closeTo(1.0, 1e-9), closeTo(0.5, 1e-9)]);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('RankListCard alignment', () {
    testWidgets('rows and hairlines all end at the same right padding', (
      tester,
    ) async {
      final rows = rankEntries([
        e('me', 'Me', 30),
        e('a', 'Aiman', 20),
        e('b', 'Mei', 12),
        e('c', 'Ravi', 5),
      ]);
      await _pump(
        tester,
        360,
        RankListCard(
          rows: rows,
          myUid: 'me',
          hint: 'You lead by 10.0 km',
          leaderTotalKm: 30,
        ),
      );

      final numbers = find.byType(StatValue);
      expect(numbers, findsNWidgets(4));
      final contentRight = tester.getTopRight(numbers.first).dx;
      for (var i = 0; i < 4; i++) {
        expect(
          tester.getTopRight(numbers.at(i)).dx,
          closeTo(contentRight, 0.01),
          reason: 'row $i',
        );
      }

      // No hairline next to the highlighted row, so two remain.
      final lines = find.descendant(
        of: find.byType(Divider),
        matching: find.byType(DecoratedBox),
      );
      expect(lines, findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        expect(
          tester.getTopRight(lines.at(i)).dx,
          closeTo(contentRight, 0.01),
          reason: 'hairline $i',
        );
      }
    });

    testWidgets('the highlighted row is inset from the card edge', (
      tester,
    ) async {
      final rows = rankEntries([e('me', 'Me', 30), e('a', 'Aiman', 20)]);
      await _pump(
        tester,
        360,
        RankListCard(rows: rows, myUid: 'me', leaderTotalKm: 30),
      );
      final highlight = find.descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == AppColors.tint,
        ),
        matching: find.byType(DecoratedBox),
      );
      final card = tester.getRect(find.byType(RankListCard));
      final box = tester.getRect(highlight.first);
      // 1 px card border + 9 px margin on the sides.
      expect(box.left - card.left, greaterThanOrEqualTo(10));
      expect(card.right - box.right, greaterThanOrEqualTo(10));
      // 1 px border + 6 px card padding + 5 px margin above the first row.
      expect(box.top - card.top, greaterThanOrEqualTo(12));
    });
  });

  group('rank badge semantics', () {
    testWidgets('medals are announced with their rank, others as plain ranks', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final rows = rankEntries([
        e('a', 'A', 20),
        e('b', 'B', 15),
        e('c', 'C', 10),
        e('d', 'D', 10),
        e('f', 'F', 4),
      ]);
      await _pump(
        tester,
        360,
        RankListCard(
          rows: rows,
          myUid: 'a',
          leaderTotalKm: rows.first.totalDistanceKm,
        ),
      );
      expect(find.bySemanticsLabel('Gold medal, rank 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Silver medal, rank 2'), findsOneWidget);
      // Two runners share rank 3.
      expect(find.bySemanticsLabel('Bronze medal, rank 3'), findsNWidgets(2));
      expect(find.bySemanticsLabel('Rank 5'), findsOneWidget);
      expect(find.bySemanticsLabel('Rank 4'), findsNothing);
      handle.dispose();
    });
  });

  group('RankSkeletonCard', () {
    testWidgets('builds at phone and tablet widths', (tester) async {
      for (final width in [360.0, 900.0]) {
        await _pump(tester, width, const RankSkeletonCard());
        expect(tester.takeException(), isNull);
      }
      expect(find.byType(RankSkeletonCard), findsOneWidget);
    });
  });
}
