import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../models/weight_log.dart';
import '../theme/app_theme.dart';

class WeightTrendChart extends StatelessWidget {
  final List<WeightLog> logs;
  final bool usePounds;

  const WeightTrendChart({
    super.key,
    required this.logs,
    required this.usePounds,
  });

  double _displayValue(double kg) => usePounds ? kg * 2.20462 : kg;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final unit = usePounds ? 'lb' : 'kg';

    if (logs.isEmpty) {
      return SizedBox(
        height: 110,
        child: Center(
          child: Text(
            'Log your first weight to start the trend chart.',
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
          ),
        ),
      );
    }

    final sorted = [...logs]..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final vals = sorted.map((e) => _displayValue(e.weightKg)).toList();
    final minV = vals.reduce((a, b) => a < b ? a : b);
    final maxV = vals.reduce((a, b) => a > b ? a : b);
    final firstDate = DateFormat('MMM d').format(sorted.first.recordedAt);
    final lastDate = DateFormat('MMM d').format(sorted.last.recordedAt);

    return Column(
      children: [
        SizedBox(
          height: 150,
          width: double.infinity,
          child: CustomPaint(
            painter: _WeightChartPainter(
              values: vals,
              lineColor: cs.primary,
              gridColor: cs.outlineVariant.withValues(alpha: 0.45),
              labelColor: cs.onSurfaceVariant,
              unit: unit,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 2,
          children: [
            Text(
              firstDate,
              style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
            ),
            Text(
              'Range: ${minV.toStringAsFixed(1)}–${maxV.toStringAsFixed(1)} $unit',
              style: TextStyle(
                fontSize: 11.5,
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              lastDate,
              style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ],
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final String unit;

  _WeightChartPainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    required this.unit,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 40.0;
    const padRight = 14.0;
    const padTop = 14.0;
    const padBottom = 10.0;

    final chartW = (size.width - padLeft - padRight).clamp(10.0, size.width);
    final chartH = (size.height - padTop - padBottom).clamp(10.0, size.height);

    final minRaw = values.reduce((a, b) => a < b ? a : b);
    final maxRaw = values.reduce((a, b) => a > b ? a : b);
    final span = (maxRaw - minRaw).abs();
    final pad = span < 0.5 ? 1.0 : span * 0.2;
    final minY = (minRaw - pad).clamp(0.0, double.infinity);
    final maxY = maxRaw + pad;
    final yRange = (maxY - minY) <= 0 ? 1.0 : (maxY - minY);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // 3 horizontal gridlines
    for (int i = 0; i <= 2; i++) {
      final frac = i / 2.0;
      final y = padTop + chartH * frac;
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(padLeft + chartW, y),
        gridPaint,
      );
      final labelVal = maxY - yRange * frac;
      final tp = TextPainter(
        text: TextSpan(
          text: labelVal.toStringAsFixed(labelVal < 10 ? 1 : 0),
          style: TextStyle(fontSize: 10, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padLeft - tp.width - 6, y - tp.height / 2));
    }

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? padLeft + chartW / 2
          : padLeft + (i / (values.length - 1)) * chartW;
      final y = padTop + chartH * (1 - (values[i] - minY) / yRange);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }

      final fillPath = Path.from(linePath)
        ..lineTo(points.last.dx, padTop + chartH)
        ..lineTo(points.first.dx, padTop + chartH)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.28),
            lineColor.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(padLeft, padTop, chartW, chartH));
      canvas.drawPath(fillPath, fillPaint);

      final strokePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(linePath, strokePaint);
    }

    final dotFill = Paint()..color = AppColors.warmSurface;
    final dotStroke = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    for (final pt in points) {
      canvas.drawCircle(pt, 4.5, dotFill);
      canvas.drawCircle(pt, 4.5, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.lineColor != lineColor;
}
