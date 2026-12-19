import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import 'basics.dart';

/// One value on a chart, with the words that name it.
typedef ChartPoint = ({String label, num value});

/// The one hue every chart uses. Each chart shows a single series, so colour
/// never has to tell series apart.
const _mark = AppColors.navy;
const _selected = AppColors.accent;
const _grid = AppColors.border;
const _baseline = Color(0xFFC5CED8);

/// Rounds an axis step to 1, 2, 2.5 or 5 times a power of ten.
num niceStep(num range, {int ticks = 4}) {
  if (range <= 0) return 1;
  final raw = range / ticks;
  final power = math.pow(10, (math.log(raw) / math.ln10).floor());
  final fraction = raw / power;
  final nice = fraction <= 1
      ? 1
      : fraction <= 2
          ? 2
          : fraction <= 2.5
              ? 2.5
              : fraction <= 5
                  ? 5
                  : 10;
  final step = nice * power;
  return step < 1 ? 1 : step;
}

/// Axis labels in full below 10,000, and as 10K or 1.2M above.
String axisLabel(num value, {required bool compact}) {
  if (!compact || value.abs() < 1000) return formatNumber(value);
  if (value >= 1000000) return '${formatNumber(value / 1000000, maxDecimals: 1)}M';
  return '${formatNumber(value / 1000, maxDecimals: 1)}K';
}

/// Columns over time or over the days of the week. Tapping a column shows its
/// value above the chart; [ChartTable] lists every value for those who prefer.
class ColumnChart extends StatefulWidget {
  const ColumnChart({
    required this.points,
    required this.format,
    required this.summary,
    this.height = 180,
    super.key,
  });

  final List<ChartPoint> points;
  final String Function(num value) format;

  /// What a screen reader announces for the whole chart.
  final String summary;
  final double height;

  @override
  State<ColumnChart> createState() => _ColumnChartState();
}

class _ColumnChartState extends State<ColumnChart> {
  int? _selected;

  @override
  void didUpdateWidget(ColumnChart old) {
    super.didUpdateWidget(old);
    if (old.points.length != widget.points.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final selected = _selected;
    final peak = points.isEmpty ? null : points.reduce((a, b) => b.value > a.value ? b : a);
    final shown = selected == null ? peak : points[selected];
    final style = context.text.labelSmall!.copyWith(color: AppColors.muted, fontFeatures: tabular);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shown != null)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: widget.format(shown.value), style: context.text.titleMedium!.tab),
                TextSpan(
                  text: '  ${selected == null ? context.l('Highest', 'الأعلى') : ''}'
                      '${selected == null ? ' · ' : ''}${shown.label}',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
        const SizedBox(height: Gap.sm),
        Semantics(
          label: widget.summary,
          excludeSemantics: true,
          child: Directionality(
            // Time runs left to right in both languages, as on the web.
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final painter = _ColumnPainter(
                  points: points,
                  selected: selected,
                  labelStyle: style,
                );
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final index = painter.indexAt(details.localPosition, constraints.maxWidth);
                    setState(() => _selected = index == _selected ? null : index);
                  },
                  onHorizontalDragUpdate: (details) {
                    final index = painter.indexAt(details.localPosition, constraints.maxWidth);
                    if (index != null && index != _selected) setState(() => _selected = index);
                  },
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, widget.height),
                    painter: painter,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ColumnPainter extends CustomPainter {
  _ColumnPainter({required this.points, required this.selected, required this.labelStyle});

  final List<ChartPoint> points;
  final int? selected;
  final TextStyle labelStyle;

  static const _axisBand = 22.0;
  static const _top = 6.0;

  late final num _max = points.fold<num>(0, (max, p) => p.value > max ? p.value : max);
  late final num _step = niceStep(_max);
  late final num _ceiling = _max <= 0 ? _step * 4 : (_max / _step).ceil() * _step;
  late final bool _compact = _ceiling >= 10000;

  TextPainter _text(String text) =>
      TextPainter(text: TextSpan(text: text, style: labelStyle), textDirection: TextDirection.ltr)
        ..layout();

  double _gutter() {
    var widest = 0.0;
    for (var tick = 0.0; tick <= _ceiling; tick += _step) {
      widest = math.max(widest, _text(axisLabel(tick, compact: _compact)).width);
    }
    return widest + 8;
  }

  late final double _left = _gutter();

  int? indexAt(Offset position, double width) {
    if (points.isEmpty) return null;
    final slot = (width - _left) / points.length;
    final index = ((position.dx - _left) / slot).floor();
    return index.clamp(0, points.length - 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plotHeight = size.height - _axisBand - _top;
    final bottom = _top + plotHeight;
    final width = size.width - _left;
    final grid = Paint()
      ..color = _grid
      ..strokeWidth = 1;

    for (var tick = 0.0; tick <= _ceiling; tick += _step) {
      final y = bottom - plotHeight * (tick / _ceiling);
      if (tick > 0) canvas.drawLine(Offset(_left, y), Offset(size.width, y), grid);
      final label = _text(axisLabel(tick, compact: _compact));
      label.paint(canvas, Offset(_left - 8 - label.width, y - label.height / 2));
    }
    canvas.drawLine(
      Offset(_left, bottom),
      Offset(size.width, bottom),
      Paint()
        ..color = _baseline
        ..strokeWidth = 1,
    );
    if (points.isEmpty) return;

    final slot = width / points.length;
    final barWidth = math.min(24.0, math.max(2.0, slot - 2));
    for (final (index, point) in points.indexed) {
      if (point.value <= 0) continue;
      final height = math.max(2.0, plotHeight * (point.value / _ceiling));
      final x = _left + slot * index + (slot - barWidth) / 2;
      final radius = Radius.circular(math.min(4, barWidth / 2));
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, bottom - height, barWidth, height),
          topLeft: radius,
          topRight: radius,
        ),
        Paint()..color = index == selected ? _selected : _mark,
      );
    }

    // As many labels as fit, always including the first and the last.
    final labels = [for (final point in points) _text(point.label)];
    final widest = labels.fold<double>(0, (max, label) => math.max(max, label.width));
    final every = math.max(1, ((widest + 10) / slot).ceil());
    for (final (index, label) in labels.indexed) {
      final last = index == points.length - 1;
      if (index % every != 0 && !last) continue;
      if (last && index % every != 0 && (index % every) < every / 2) continue;
      final center = _left + slot * index + slot / 2;
      final x = (center - label.width / 2).clamp(_left, size.width - label.width);
      label.paint(canvas, Offset(x, bottom + 6));
    }
  }

  @override
  bool shouldRepaint(_ColumnPainter old) =>
      old.points != points || old.selected != selected || old.labelStyle != labelStyle;
}

/// Ranked rows, each with its name, its figure and a bar on one shared scale.
class BarList extends StatelessWidget {
  const BarList({required this.rows, required this.format, this.max, super.key});

  final List<ChartPoint> rows;
  final String Function(num value) format;

  /// The value a full bar stands for. Defaults to the largest row.
  final num? max;

  @override
  Widget build(BuildContext context) {
    final top = max ?? rows.fold<num>(0, (m, row) => row.value > m ? row.value : m);
    return Column(
      children: [
        for (final (index, row) in rows.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : Gap.md),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          row.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: Gap.sm),
                      Text(format(row.value), style: context.text.titleSmall!.tab),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.all(Radius.circular(4)),
                      child: SizedBox(
                        height: 8,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const ColoredBox(color: AppColors.navyTint),
                            FractionallySizedBox(
                              alignment: AlignmentDirectional.centerStart,
                              widthFactor: top <= 0 ? 0 : (row.value / top).clamp(0, 1).toDouble(),
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  color: _mark,
                                  borderRadius: BorderRadius.all(Radius.circular(4)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Every value of a chart as rows, for reading figures exactly.
class ChartTable extends StatelessWidget {
  const ChartTable({required this.points, required this.format, super.key});

  final List<ChartPoint> points;
  final String Function(num value) format;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final point in points)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(child: Text(point.label, style: context.text.bodyMedium)),
                  Text(format(point.value), style: context.text.bodyMedium!.tab),
                ],
              ),
            ),
        ],
      );
}

/// A chart card with a switch between the chart and its numbers.
class ChartCard extends StatefulWidget {
  const ChartCard({
    required this.title,
    required this.points,
    required this.format,
    required this.summary,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<ChartPoint> points;
  final String Function(num value) format;
  final String summary;

  @override
  State<ChartCard> createState() => _ChartCardState();
}

class _ChartCardState extends State<ChartCard> {
  bool _table = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AppCard(
      padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.md, Gap.sm, Gap.lg),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title, style: context.text.titleMedium!.tint(AppColors.title)),
                      if (widget.subtitle != null)
                        Text(widget.subtitle!, style: context.text.bodySmall),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _table = !_table),
                  child: Text(_table ? l('Chart', 'رسم') : l('Numbers', 'الأرقام')),
                ),
              ],
            ),
            const SizedBox(height: Gap.sm),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Gap.sm),
              child: _table
                  ? ChartTable(points: widget.points, format: widget.format)
                  : ColumnChart(
                      points: widget.points,
                      format: widget.format,
                      summary: widget.summary,
                    ),
            ),
          ],
      ),
    );
  }
}

/// Short names for chart buckets.
extension ChartLabels on L10n {
  String bucketDay(DateTime d) => '${d.day} ${month(d)}';
}
