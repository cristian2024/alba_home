import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_kitchen_timer/src/presentation/common/kitchen_chip_rows.dart';

/// Una ficha de [width] × 40 que cuenta sus toques.
class _Chip extends StatelessWidget {
  const _Chip(this.label, this.width, this.taps);

  final String label;
  final double width;
  final List<String> taps;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => taps.add(label),
    child: Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      child: SizedBox(width: width, height: 40, child: Text(label)),
    ),
  );
}

void main() {
  final List<String> taps = <String>[];

  setUp(taps.clear);

  Future<void> pumpRows(
    WidgetTester tester,
    List<(String, double)> chips, {
    double? width = 300,
    int perRow = 2,
    int maxRows = 2,
    double spacing = 10,
    double runSpacing = 5,
    (String, double)? more,
  }) async {
    final (String, double)? moreChip = more;
    final Widget rows = KitchenChipRows(
      perRow: perRow,
      maxRows: maxRows,
      spacing: spacing,
      runSpacing: runSpacing,
      more: moreChip == null ? null : _Chip(moreChip.$1, moreChip.$2, taps),
      children: <Widget>[
        for (final (String, double) chip in chips)
          _Chip(chip.$1, chip.$2, taps),
      ],
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: width == null
              ? UnconstrainedBox(child: rows)
              : SizedBox(width: width, child: rows),
        ),
      ),
    );
  }

  testWidgets(
    'empareja anchas con estrechas y deja arriba la fila del más reciente',
    (WidgetTester tester) async {
      await pumpRows(tester, <(String, double)>[
        ('pasta', 100),
        ('huevo', 180),
        ('arroz', 100),
        ('té', 60),
      ], width: 280);

      expect(tester.getTopLeft(find.text('pasta')), const Offset(35, 0));
      expect(tester.getTopLeft(find.text('arroz')), const Offset(145, 0));
      expect(tester.getTopLeft(find.text('huevo')), const Offset(15, 45));
      expect(tester.getTopLeft(find.text('té')), const Offset(205, 45));
      expect(tester.getSize(find.byType(KitchenChipRows)), const Size(280, 85));
    },
  );

  testWidgets('si no caben en las filas, quedan fuera las últimas', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pumpRows(tester, <(String, double)>[
      ('a', 200),
      ('b', 200),
      ('c', 200),
    ]);

    expect(find.bySemanticsLabel('c'), findsNothing);
    expect(find.bySemanticsLabel('a'), findsOneWidget);
    await tester.tap(find.text('b'));
    await tester.tapAt(const Offset(299, 84));
    expect(taps, <String>['b']);
    semantics.dispose();
  });

  group('«Ver todos»', () {
    testWidgets('no sale si caben todas', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpRows(
        tester,
        <(String, double)>[('a', 100), ('b', 100)],
        more: ('todos', 60),
      );

      expect(find.bySemanticsLabel('todos'), findsNothing);
      await tester.tapAt(
        tester.getTopLeft(find.text('todos')) + const Offset(5, 5),
      );
      expect(taps, isEmpty);
      semantics.dispose();
    });

    testWidgets('si alguna queda fuera, va al final de la última fila', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpRows(
        tester,
        <(String, double)>[
          ('a', 100),
          ('b', 100),
          ('c', 100),
          ('d', 100),
          ('e', 100),
        ],
        more: ('todos', 60),
      );

      expect(find.bySemanticsLabel('e'), findsNothing);
      expect(find.bySemanticsLabel('todos'), findsOneWidget);
      // c, d y «Ver todos» en la segunda fila: 100 + 10 + 100 + 10 + 60.
      expect(tester.getTopLeft(find.text('c')), const Offset(10, 45));
      expect(tester.getTopLeft(find.text('todos')), const Offset(230, 45));
      await tester.tap(find.text('todos'));
      expect(taps, <String>['todos']);
      semantics.dispose();
    });

    testWidgets('si no cabe junto a las fichas, deja fuera una más', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpRows(
        tester,
        <(String, double)>[
          ('a', 140),
          ('b', 140),
          ('c', 140),
          ('d', 140),
          ('e', 140),
        ],
        more: ('todos', 60),
      );

      expect(find.bySemanticsLabel('d'), findsNothing);
      expect(find.bySemanticsLabel('c'), findsOneWidget);
      expect(tester.getTopLeft(find.text('todos')).dy, 45);
      semantics.dispose();
    });

    testWidgets('si la última fila está llena, abre otra para él', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpRows(
        tester,
        <(String, double)>[('a', 280), ('b', 280), ('c', 280), ('d', 280)],
        perRow: 1,
        maxRows: 3,
        more: ('todos', 60),
      );

      expect(find.bySemanticsLabel('c'), findsNothing);
      expect(tester.getTopLeft(find.text('todos')).dy, 90);
      semantics.dispose();
    });

    testWidgets('aparece al añadirlo después', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final List<(String, double)> chips = <(String, double)>[
        ('a', 200),
        ('b', 200),
        ('c', 200),
      ];
      await pumpRows(tester, chips);
      expect(find.bySemanticsLabel('todos'), findsNothing);

      await pumpRows(tester, chips, more: ('todos', 60));
      expect(find.bySemanticsLabel('todos'), findsOneWidget);
      semantics.dispose();
    });
  });

  testWidgets('sin ancho fijo mide la fila más ancha', (
    WidgetTester tester,
  ) async {
    await pumpRows(
      tester,
      <(String, double)>[('a', 50), ('b', 70), ('c', 30)],
      width: null,
      perRow: 1,
      maxRows: 3,
    );

    expect(tester.getSize(find.byType(KitchenChipRows)), const Size(70, 130));
  });

  testWidgets('se recoloca al cambiar sus medidas', (
    WidgetTester tester,
  ) async {
    await pumpRows(tester, <(String, double)>[('a', 100), ('b', 100)]);
    expect(tester.getTopLeft(find.text('b')).dy, 0);

    await pumpRows(tester, <(String, double)>[
      ('a', 100),
      ('b', 100),
    ], perRow: 1);
    expect(tester.getTopLeft(find.text('b')).dy, 45);

    await pumpRows(
      tester,
      <(String, double)>[('a', 100), ('b', 100)],
      perRow: 1,
      maxRows: 1,
    );
    expect(find.text('b').hitTestable(), findsNothing);

    await pumpRows(
      tester,
      <(String, double)>[('a', 100), ('b', 100)],
      spacing: 20,
      runSpacing: 8,
    );
    expect(tester.getTopLeft(find.text('b')), const Offset(160, 0));

    await pumpRows(
      tester,
      <(String, double)>[('a', 100), ('b', 100)],
      perRow: 1,
      runSpacing: 8,
    );
    expect(tester.getTopLeft(find.text('b')).dy, 48);
  });
}
