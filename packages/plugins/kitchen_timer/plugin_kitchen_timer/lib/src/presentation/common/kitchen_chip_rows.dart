import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lo que usan la cocina vacía y el nuevo temporizador.
abstract final class KitchenChipRowsLimits {
  /// Dos fichas por fila, dos filas: los cuatro tiempos guardados.
  static const int perRow = 2;
  static const int maxRows = 2;
}

/// Fichas en filas centradas de hasta [perRow], como en Penpot (05.1 y 05.3).
///
/// Reparte las fichas para que salgan las menos filas posibles: si «Huevo
/// pasado» no cabe junto a «Pasta», va con «Té» y «Arroz» sube junto a
/// «Pasta». Un `Wrap` las pondría en orden, una por fila, y desbordaría.
class KitchenChipRows extends MultiChildRenderObjectWidget {
  KitchenChipRows({
    super.key,
    required this.perRow,
    required this.maxRows,
    required this.spacing,
    required this.runSpacing,
    required List<Widget> children,
    Widget? more,
  }) : hasMore = more != null,
       super(children: <Widget>[...children, ?more]);

  final int perRow;

  /// Si no caben todas, se quedan fuera las últimas (las menos recientes).
  final int maxRows;
  final double spacing;
  final double runSpacing;

  /// Si el último hijo es la ficha «Ver todos». Solo sale cuando alguna ficha
  /// se queda fuera, al final de la última fila (aunque pase de [perRow]); si
  /// no cabe, deja fuera una ficha más.
  final bool hasMore;

  @override
  RenderKitchenChipRows createRenderObject(BuildContext context) =>
      RenderKitchenChipRows(
        perRow: perRow,
        maxRows: maxRows,
        spacing: spacing,
        runSpacing: runSpacing,
        hasMore: hasMore,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderKitchenChipRows renderObject,
  ) => renderObject
    ..perRow = perRow
    ..maxRows = maxRows
    ..spacing = spacing
    ..runSpacing = runSpacing
    ..hasMore = hasMore;
}

class KitchenChipRowsParentData extends ContainerBoxParentData<RenderBox> {}

class RenderKitchenChipRows extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, KitchenChipRowsParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, KitchenChipRowsParentData> {
  RenderKitchenChipRows({
    required int perRow,
    required int maxRows,
    required double spacing,
    required double runSpacing,
    bool hasMore = false,
  }) : _perRow = perRow,
       _maxRows = maxRows,
       _spacing = spacing,
       _runSpacing = runSpacing,
       _hasMore = hasMore;

  bool _hasMore;
  bool get hasMore => _hasMore;
  set hasMore(bool value) {
    if (value != _hasMore) {
      _hasMore = value;
      markNeedsLayout();
    }
  }

  int _perRow;
  int get perRow => _perRow;
  set perRow(int value) {
    if (value != _perRow) {
      _perRow = value;
      markNeedsLayout();
    }
  }

  int _maxRows;
  int get maxRows => _maxRows;
  set maxRows(int value) {
    if (value != _maxRows) {
      _maxRows = value;
      markNeedsLayout();
    }
  }

  /// Las que caben; el resto ni se pinta ni se toca.
  final Set<RenderBox> _shown = <RenderBox>{};

  double _spacing;
  double get spacing => _spacing;
  set spacing(double value) {
    if (value != _spacing) {
      _spacing = value;
      markNeedsLayout();
    }
  }

  double _runSpacing;
  double get runSpacing => _runSpacing;
  set runSpacing(double value) {
    if (value != _runSpacing) {
      _runSpacing = value;
      markNeedsLayout();
    }
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! KitchenChipRowsParentData) {
      child.parentData = KitchenChipRowsParentData();
    }
  }

  @override
  void performLayout() {
    final double maxWidth = constraints.maxWidth;
    final List<RenderBox> chips = <RenderBox>[];
    RenderBox? child = firstChild;
    while (child != null) {
      child.layout(BoxConstraints(maxWidth: maxWidth), parentUsesSize: true);
      chips.add(child);
      child = childAfter(child);
    }
    final RenderBox? more = hasMore && chips.isNotEmpty
        ? chips.removeLast()
        : null;
    int count = chips.length;
    ({List<List<int>> rows, List<double> widths}) packed = _pack(
      chips,
      count,
      maxWidth,
    );
    while (packed.rows.length > maxRows && count > 0) {
      count--;
      packed = _pack(chips, count, maxWidth);
    }
    _shown
      ..clear()
      ..addAll(chips.take(count));
    if (more != null && count < chips.length) {
      // «Ver todos» va con el índice siguiente a las fichas: al ordenar queda
      // la última.
      int? row = _rowForMore(more, packed, maxWidth);
      while (row == null && count > 0) {
        count--;
        packed = _pack(chips, count, maxWidth);
        row = _rowForMore(more, packed, maxWidth);
      }
      if (row != null) {
        chips.add(more);
        if (row == packed.rows.length) {
          packed.rows.add(<int>[chips.length - 1]);
          packed.widths.add(more.size.width);
        } else {
          packed.rows[row].add(chips.length - 1);
          packed.widths[row] += spacing + more.size.width;
        }
        _shown
          ..clear()
          ..addAll(chips.take(count))
          ..add(more);
      }
    }
    final List<List<int>> rows = packed.rows;
    final List<double> widths = packed.widths;
    // Luego, en el orden de uso: la fila del primero va arriba y, dentro de
    // cada fila, el más reciente a la izquierda.
    for (final List<int> row in rows) {
      row.sort();
    }
    final List<int> order = <int>[
      for (int row = 0; row < rows.length; row++) row,
    ]..sort((int a, int b) => rows[a].first.compareTo(rows[b].first));
    final double width = constraints.hasBoundedWidth
        ? maxWidth
        : widths.fold(
            0,
            (double widest, double rowWidth) => math.max(widest, rowWidth),
          );
    double y = 0;
    for (final int row in order) {
      if (y > 0) {
        y += runSpacing;
      }
      double x = (width - widths[row]) / 2;
      double height = 0;
      for (final int index in rows[row]) {
        final RenderBox chip = chips[index];
        (chip.parentData! as KitchenChipRowsParentData).offset = Offset(x, y);
        x += chip.size.width + spacing;
        height = math.max(height, chip.size.height);
      }
      y += height;
    }
    size = constraints.constrain(Size(width, y));
  }

  /// La fila (en el orden de [_pack]) donde cabe [more] al final: la que se
  /// ve la última o, si no cabe, una nueva. `null` si tampoco hay sitio.
  int? _rowForMore(
    RenderBox more,
    ({List<List<int>> rows, List<double> widths}) packed,
    double maxWidth,
  ) {
    final List<List<int>> rows = packed.rows;
    if (rows.isNotEmpty) {
      int last = 0;
      for (int row = 1; row < rows.length; row++) {
        if (rows[row].reduce(math.min) > rows[last].reduce(math.min)) {
          last = row;
        }
      }
      if (packed.widths[last] + spacing + more.size.width <= maxWidth) {
        return last;
      }
    }
    return rows.length < maxRows && more.size.width <= maxWidth
        ? rows.length
        : null;
  }

  /// De la más ancha a la más estrecha, cada una de las [count] primeras en
  /// la primera fila donde cabe: así las anchas se emparejan con las
  /// estrechas y salen menos filas.
  ({List<List<int>> rows, List<double> widths}) _pack(
    List<RenderBox> chips,
    int count,
    double maxWidth,
  ) {
    final List<int> byWidth =
        <int>[for (int index = 0; index < count; index++) index]
          ..sort((int a, int b) {
            final int byWidest = chips[b].size.width.compareTo(
              chips[a].size.width,
            );
            return byWidest != 0 ? byWidest : a.compareTo(b);
          });
    final List<List<int>> rows = <List<int>>[];
    final List<double> widths = <double>[];
    for (final int index in byWidth) {
      final double width = chips[index].size.width;
      int row = 0;
      while (row < rows.length &&
          (rows[row].length >= perRow ||
              widths[row] + spacing + width > maxWidth)) {
        row++;
      }
      if (row == rows.length) {
        rows.add(<int>[index]);
        widths.add(width);
      } else {
        rows[row].add(index);
        widths[row] += spacing + width;
      }
    }
    return (rows: rows, widths: widths);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    for (final RenderBox chip in _shown) {
      visitor(chip);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final RenderBox chip in _shown) {
      final bool hit = result.addWithPaintOffset(
        offset: (chip.parentData! as KitchenChipRowsParentData).offset,
        position: position,
        hitTest: (BoxHitTestResult result, Offset transformed) =>
            chip.hitTest(result, position: transformed),
      );
      if (hit) {
        return true;
      }
    }
    return false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final RenderBox chip in _shown) {
      context.paintChild(
        chip,
        (chip.parentData! as KitchenChipRowsParentData).offset + offset,
      );
    }
  }
}
