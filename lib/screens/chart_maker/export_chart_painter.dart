part of '../chart_maker_screen.dart';

class _ExportChartPainter extends CustomPainter {
  final List<ChartRow> rows;
  final List<int> visibleIndividuals;
  final List<int> colorIndices;
  final _ChartScale scale;
  final double leftPad;
  final double rightPad;
  final double spacing;
  final bool showValues;

  _ExportChartPainter({
    required this.rows,
    required this.visibleIndividuals,
    required this.colorIndices,
    required this.scale,
    required this.leftPad,
    required this.rightPad,
    required this.spacing,
    required this.showValues,
  });

  @override
  void paint(Canvas canvas, Size size) {
    double valueToY(double val) => (1 - (val - scale.min) / (scale.max - scale.min)) * size.height;
    final n = rows.length;

    final gridPaint = Paint()
      ..color = const Color(0xFFDBE4E0)
      ..strokeWidth = 1;
    final tickCount = ((scale.max - scale.min) / scale.step).round();
    for (int i = 0; i <= tickCount; i++) {
      final tickVal = scale.min + i * scale.step;
      final y = valueToY(tickVal);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);
      final label = _formatAxisValue(tickVal, scale.step);
      final tp = TextPainter(
        text: TextSpan(text: label, style: const TextStyle(color: Color(0xFF4A5B57), fontWeight: FontWeight.bold, fontSize: 17)),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 10, y - tp.height / 2));
    }

    for (int k = 0; k < visibleIndividuals.length; k++) {
      final p = visibleIndividuals[k];
      final color = Color(chartColorPalette[colorIndices[p] % chartColorPalette.length]);
      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      final dotPaint = Paint()..color = color;
      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      final points = <Offset>[];
      final labels = <String>[];
      for (int idx = 0; idx < rows.length; idx++) {
        final raw = p < rows[idx].values.length ? rows[idx].values[p] : '';
        final v = parseFaNumber(raw);
        if (v != null) {
          points.add(Offset(leftPad + idx * (n > 1 ? spacing : 0), valueToY(v)));
          labels.add(chartValueLabel(raw));
        }
      }
      for (int i = 0; i < points.length - 1; i++) {
        canvas.drawLine(points[i], points[i + 1], linePaint);
      }
      for (final pt in points) {
        canvas.drawCircle(pt, 7, dotPaint);
        canvas.drawCircle(pt, 7, borderPaint);
      }
      if (showValues) {
        for (int i = 0; i < points.length; i++) {
          _paintValueLabel(canvas, labels[i], points[i], color, above: k.isEven, fontSize: 15);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ExportChartPainter oldDelegate) => true;
}
