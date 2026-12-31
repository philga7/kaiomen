import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/theme/ledger_text.dart';
import 'package:kindling/core/widgets/ledger/hairline_progress.dart';
import 'package:kindling/core/widgets/ledger/label_chip.dart';
import 'package:kindling/core/widgets/ledger/ledger_panel.dart';
import 'package:kindling/core/widgets/ledger/ledger_row.dart';
import 'package:kindling/core/widgets/ledger/ledger_text_helpers.dart';
import 'package:kindling/core/widgets/ledger/now_box.dart';

final _themes = <String, ThemeData Function()>{
  'light': () => AppTheme.light,
  'dark': () => AppTheme.dark,
};

Future<BuildContext> _pump(
  WidgetTester tester,
  Widget child, {
  required ThemeData theme,
}) async {
  late BuildContext captured;
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: Builder(
          builder: (context) {
            captured = context;
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: child,
            );
          },
        ),
      ),
    ),
  );
  return captured;
}

BoxDecoration _decorationOf(WidgetTester tester, Finder finder) {
  final box = tester.widget<DecoratedBox>(finder);
  return box.decoration as BoxDecoration;
}

Text _text(WidgetTester tester, String data) =>
    tester.widget<Text>(find.text(data));

String _fontFamily(WidgetTester tester, String data) =>
    _text(tester, data).style!.fontFamily!;

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  for (final entry in _themes.entries) {
    final mode = entry.key;
    ThemeData theme() => entry.value();

    group('$mode mode', () {
      testWidgets('Kicker is uppercase mono in textSecondary', (tester) async {
        final context = await _pump(
          tester,
          const Kicker('This week'),
          theme: theme(),
        );
        final c = KindlingColors.of(context);
        expect(find.text('THIS WEEK'), findsOneWidget);
        final style = _text(tester, 'THIS WEEK').style!;
        expect(style.fontFamily, startsWith('GeistMono'));
        expect(style.fontSize, LedgerText.of(context).kicker.fontSize);
        expect(style.color, c.textSecondary);
      });

      testWidgets('MetaText uses the mono meta style', (tester) async {
        final context = await _pump(
          tester,
          const MetaText('Dec 19'),
          theme: theme(),
        );
        final style = _text(tester, 'Dec 19').style!;
        expect(style.fontFamily, startsWith('GeistMono'));
        expect(style.fontSize, LedgerText.of(context).meta.fontSize);
        expect(style.color, KindlingColors.of(context).textSecondary);
      });

      testWidgets('LedgerPanel: surface fill, 1px rule, radius 10, kicker '
          'and action', (tester) async {
        final context = await _pump(
          tester,
          LedgerPanel(
            kicker: 'Your ledger',
            action: TextButton(onPressed: () {}, child: const Text('All')),
            child: const Text('Genesis 1'),
          ),
          theme: theme(),
        );
        final c = KindlingColors.of(context);
        final d = _decorationOf(tester, find.byKey(LedgerPanel.frameKey));
        expect(d.color, c.surface);
        final border = d.border! as Border;
        expect(border.top.color, c.rule);
        expect(border.top.width, 1);
        expect(d.borderRadius, BorderRadius.circular(AppRadius.panel));
        expect(d.boxShadow, isNull);
        expect(find.text('YOUR LEDGER'), findsOneWidget);
        expect(find.text('All'), findsOneWidget);
        expect(find.text('Genesis 1'), findsOneWidget);
      });

      testWidgets('LedgerPanel empty state shows one line', (tester) async {
        final context = await _pump(
          tester,
          const LedgerPanel(
            kicker: 'Your ledger',
            emptyMessage: 'Nothing yet.',
          ),
          theme: theme(),
        );
        final line = _text(tester, 'Nothing yet.');
        expect(line.maxLines, 1);
        expect(line.style!.color, KindlingColors.of(context).textSecondary);
        expect(find.byKey(LedgerPanel.skeletonKey), findsNothing);
      });

      testWidgets('LedgerPanel loading shows still skeleton bars and is '
          'announced', (tester) async {
        final handle = tester.ensureSemantics();
        try {
          await _pump(
            tester,
            const LedgerPanel(
              kicker: 'Your ledger',
              loading: true,
              child: Text('Genesis 1'),
            ),
            theme: theme(),
          );
          expect(find.byKey(LedgerPanel.skeletonKey), findsOneWidget);
          expect(find.text('Genesis 1'), findsNothing);
          expect(
            find.bySemanticsLabel(AppStrings.ledgerLoading),
            findsOneWidget,
          );
          // Still: no ticker or animation is running.
          await tester.pump(const Duration(seconds: 1));
          expect(tester.binding.transientCallbackCount, 0);
        } finally {
          handle.dispose();
        }
      });

      testWidgets('LedgerRow: 1px top rule, meta, content and mono figure', (
        tester,
      ) async {
        final context = await _pump(
          tester,
          const LedgerRow(
            leading: 'Dec 19',
            figure: '+20',
            child: Text('Genesis 1'),
          ),
          theme: theme(),
        );
        final c = KindlingColors.of(context);
        final d = _decorationOf(tester, find.byKey(LedgerRow.frameKey));
        final border = d.border! as Border;
        expect(border.top.color, c.rule);
        expect(border.top.width, 1);
        expect(border.bottom, BorderSide.none);
        expect(d.color, isNull);
        expect(find.byKey(LedgerRow.highlightBarKey), findsNothing);
        expect(_fontFamily(tester, 'Dec 19'), startsWith('GeistMono'));
        expect(_fontFamily(tester, '+20'), startsWith('GeistMono'));
        expect(find.text('Genesis 1'), findsOneWidget);
      });

      testWidgets('LedgerRow highlighted: amberWash fill and a 3px amber bar '
          'drawn as a fill', (tester) async {
        final context = await _pump(
          tester,
          const LedgerRow(
            leading: 'Today',
            highlighted: true,
            child: Text('Genesis 2'),
          ),
          theme: theme(),
        );
        final c = KindlingColors.of(context);
        final d = _decorationOf(tester, find.byKey(LedgerRow.frameKey));
        expect(d.color, c.amberWash);
        final border = d.border! as Border;
        expect(border.left, BorderSide.none, reason: 'not a card border');

        final bar = find.byKey(LedgerRow.highlightBarKey);
        expect(bar, findsOneWidget);
        expect(tester.getSize(bar).width, 3);
        expect(tester.widget<ColoredBox>(bar).color, AppColors.amber);
        final row = tester.getRect(find.byKey(LedgerRow.frameKey));
        expect(tester.getRect(bar).left, row.left);
        // Inset: below the 1px top rule.
        expect(tester.getRect(bar).top, row.top + 1);
      });

      for (final v in LabelChipVariant.values) {
        testWidgets('LabelChip ${v.name}: uppercase mono, radius 4, 1px '
            'border', (tester) async {
          final context = await _pump(
            tester,
            LabelChip('Rest day', variant: v),
            theme: theme(),
          );
          final c = KindlingColors.of(context);
          final ink = switch (v) {
            LabelChipVariant.neutral => c.textSecondary,
            LabelChipVariant.accent => c.amberInk,
            LabelChipVariant.positive => c.positiveInk,
            LabelChipVariant.caution => c.cautionInk,
          };
          final text = _text(tester, 'REST DAY');
          expect(text.style!.fontFamily, startsWith('GeistMono'));
          expect(text.style!.fontSize, LedgerText.of(context).chip.fontSize);
          expect(text.style!.color, ink);
          final d = _decorationOf(tester, find.byKey(LabelChip.frameKey));
          expect(d.borderRadius, BorderRadius.circular(AppRadius.chip));
          final border = d.border! as Border;
          expect(border.top.width, 1);
          expect(
            border.top.color,
            v == LabelChipVariant.neutral
                ? c.control(light: c.ruleStrong)
                : ink,
          );
        });
      }

      testWidgets('NowBox: card fill, radius 8, inline NOW kicker then text', (
        tester,
      ) async {
        final context = await _pump(
          tester,
          const NowBox(text: 'You are two chapters from Exodus.'),
          theme: theme(),
        );
        final c = KindlingColors.of(context);
        final d = _decorationOf(tester, find.byKey(NowBox.frameKey));
        expect(d.color, c.card);
        expect(d.borderRadius, BorderRadius.circular(AppRadius.inner));
        expect(
          find.textContaining(
            'NOW You are two chapters from Exodus.',
            findRichText: true,
          ),
          findsOneWidget,
        );
      });

      testWidgets('NowBox kicker can be overridden', (tester) async {
        await _pump(
          tester,
          const NowBox(kicker: 'Why', text: 'Rest is part of the rhythm.'),
          theme: theme(),
        );
        expect(
          find.textContaining('WHY Rest is part', findRichText: true),
          findsOneWidget,
        );
      });

      testWidgets('NowBox textStyle styles the body, not the kicker '
          '(KIN-172)', (tester) async {
        await _pump(
          tester,
          const NowBox(
            kicker: 'Why',
            text: 'A quoted verse.',
            textStyle: TextStyle(fontStyle: FontStyle.italic),
          ),
          theme: theme(),
        );
        final rich = tester.widget<RichText>(
          find.textContaining('WHY A quoted verse.', findRichText: true),
        );
        TextSpan? kicker;
        rich.text.visitChildren((span) {
          if (span is TextSpan && span.text == 'WHY') kicker = span;
          return true;
        });
        expect(rich.text.style?.fontStyle, FontStyle.italic);
        expect(kicker?.style?.fontStyle, FontStyle.normal);
      });

      testWidgets('HairlineProgress: 3px rule track, amber fill at value, '
          'mono labels', (tester) async {
        final context = await _pump(
          tester,
          const SizedBox(
            width: 200,
            child: HairlineProgress(
              value: 0.25,
              label: 'Chapter progress',
              trailingLabel: '25%',
            ),
          ),
          theme: theme(),
        );
        final track = find.byKey(HairlineProgress.trackKey);
        final fill = find.byKey(HairlineProgress.fillKey);
        // Dark parts the fill from the track with a 2px gap (KIN-47).
        expect(tester.getSize(track), Size(mode == 'dark' ? 148 : 200, 3));
        final c = KindlingColors.of(context);
        expect(
          tester.widget<ColoredBox>(track).color,
          c.control(light: c.rule),
        );
        expect(tester.getSize(fill).width, closeTo(50, 0.01));
        expect(tester.widget<ColoredBox>(fill).color, AppColors.amber);
        expect(find.text('CHAPTER PROGRESS'), findsOneWidget);
        expect(_fontFamily(tester, '25%'), startsWith('GeistMono'));
      });
    });
  }

  group('LedgerRow layout (KIN-208)', () {
    Future<void> pumpRow(
      WidgetTester tester, {
      required double width,
      double textScale = 1,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: const LedgerRow(
                leading: 'Dec 19',
                leadingWidth: 84,
                figure: '+20',
                child: Text('Genesis 1'),
              ),
            ),
          ),
        ),
      ),
    );

    Rect rect(WidgetTester tester, String text) =>
        tester.getRect(find.text(text));

    testWidgets('one line at normal text, with the date column as given', (
      tester,
    ) async {
      for (final width in [286.0, 356.0, 686.0]) {
        await pumpRow(tester, width: width);
        expect(rect(tester, 'Genesis 1').left, 12 + 84);
        expect(rect(tester, 'Dec 19').left, 12);
        expect(rect(tester, '+20').right, width - 12);
      }
    });

    testWidgets('the date column grows with the text when there is room', (
      tester,
    ) async {
      await pumpRow(tester, width: 686, textScale: 2);
      expect(rect(tester, 'Genesis 1').left, 12 + 84 * 2);
    });

    testWidgets('the content moves under the date and figure when large text '
        'leaves it no room', (tester) async {
      await pumpRow(tester, width: 286, textScale: 2);
      final content = rect(tester, 'Genesis 1');
      expect(content.left, 12);
      expect(content.top, greaterThanOrEqualTo(rect(tester, 'Dec 19').bottom));
      expect(content.top, greaterThanOrEqualTo(rect(tester, '+20').bottom));
      expect(rect(tester, 'Dec 19').top, rect(tester, '+20').top);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('LedgerRow keeps a stateful child mounted when the highlight '
      'flips', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    Widget row(bool highlighted) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: LedgerRow(highlighted: highlighted, child: const _Counter()),
      ),
    );
    await tester.pumpWidget(row(false));
    await tester.tap(find.byType(_Counter));
    await tester.pump();
    expect(find.text('taps: 1'), findsOneWidget);
    await tester.pumpWidget(row(true));
    expect(find.text('taps: 1'), findsOneWidget);
    await tester.pumpWidget(row(false));
    expect(find.text('taps: 1'), findsOneWidget);
  });

  testWidgets('HairlineProgress gold tone and clamped value', (tester) async {
    await _pump(
      tester,
      const SizedBox(
        width: 100,
        child: HairlineProgress(value: 1.4, tone: HairlineTone.gold),
      ),
      theme: AppTheme.light,
    );
    final fill = find.byKey(HairlineProgress.fillKey);
    expect(tester.getSize(fill).width, 100);
    expect(tester.widget<ColoredBox>(fill).color, AppColors.xpGold);
  });

  testWidgets('HairlineProgress reads its percent out', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await _pump(
        tester,
        const HairlineProgress(value: 0.4, label: 'Level'),
        theme: AppTheme.light,
      );
      expect(
        tester.getSemantics(find.byType(HairlineProgress)),
        matchesSemantics(label: 'Level', value: '40%'),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('LabelChip reads its words out, not letter by letter', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await _pump(tester, const LabelChip('Rest day'), theme: AppTheme.light);
      expect(find.bySemanticsLabel('Rest day'), findsOneWidget);
      expect(find.bySemanticsLabel('REST DAY'), findsNothing);
    } finally {
      handle.dispose();
    }
  });
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  var _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _taps++),
    child: Text('taps: $_taps'),
  );
}
