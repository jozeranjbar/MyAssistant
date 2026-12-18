part of '../chart_maker_screen.dart';

class _ZoomableChart extends StatefulWidget {
  final List<ChartRow> rows;
  final List<bool> visibility;
  final List<int> colorIndices;
  final _ChartScale scale;
  final bool showValues;
  const _ZoomableChart({
    required this.rows,
    required this.visibility,
    required this.colorIndices,
    required this.scale,
    this.showValues = false,
  });

  @override
  State<_ZoomableChart> createState() => _ZoomableChartState();
}

class _ZoomableChartState extends State<_ZoomableChart> {
  static const double _leftAxis = 46, _rightPad = 14, _topPad = 14, _bottomPad = 46;
  static const double _xEdge = 0.4; // کمی حاشیه تا نقطه‌های اول و آخر بریده نشوند

  double _zoom = 1;
  double _x0 = 0; // اندیسِ ستونی که لبه‌ی چپِ نمودار است
  double _y0 = 0; // مقداری که لبه‌ی پایینِ نمودار است
  double _startZoom = 1, _focusX = 0, _focusY = 0;
  double _plotW = 1, _plotH = 1;

  int get _n => widget.rows.length;
  double get _fullX0 => -_xEdge;
  double get _fullXW => (_n > 1 ? (_n - 1).toDouble() : 0.0) + 2 * _xEdge;
  double get _fullY0 => widget.scale.min;
  double get _fullYW => widget.scale.max - widget.scale.min;
  double get _maxZoom => math.max(8.0, 2.0 * (_n - 1));

  @override
  void initState() {
    super.initState();
    _resetView();
  }

  @override
  void didUpdateWidget(covariant _ZoomableChart old) {
    super.didUpdateWidget(old);
    // اگر تعدادِ تاریخ‌ها یا بازه‌ی عددی عوض شد، به نمایشِ کامل برگرد
    if (old.rows.length != widget.rows.length ||
        old.scale.min != widget.scale.min ||
        old.scale.max != widget.scale.max) {
      _resetView();
    }
  }

  void _resetView() {
    _zoom = 1;
    _x0 = _fullX0;
    _y0 = _fullY0;
  }

  void _clampView() {
    final wx = _fullXW / _zoom, wy = _fullYW / _zoom;
    // به‌خاطرِ خطای گردکردنِ اعشاری، حدِ بالا ممکن است ذره‌ای کمتر از حدِ پایین شود
    // (مثلاً وقتی فقط ۲ تاریخ دارید) و clamp خطا بدهد؛ پس با max محافظت می‌کنیم.
    final maxX0 = math.max(_fullX0, _fullX0 + _fullXW - wx);
    final maxY0 = math.max(_fullY0, _fullY0 + _fullYW - wy);
    _x0 = _x0.clamp(_fullX0, maxX0).toDouble();
    _y0 = _y0.clamp(_fullY0, maxY0).toDouble();
  }

  Offset _toData(Offset local) {
    final wx = _fullXW / _zoom, wy = _fullYW / _zoom;
    final dx = _x0 + (local.dx - _leftAxis) / _plotW * wx;
    final dy = _y0 + (1 - (local.dy - _topPad) / _plotH) * wy;
    return Offset(dx, dy);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      _plotW = math.max(1.0, size.width - _leftAxis - _rightPad);
      _plotH = math.max(1.0, size.height - _topPad - _bottomPad);
      _clampView();
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: () => setState(_resetView),
        onScaleStart: (d) {
          _startZoom = _zoom;
          final p = _toData(d.localFocalPoint);
          _focusX = p.dx;
          _focusY = p.dy;
        },
        onScaleUpdate: (d) {
          setState(() {
            _zoom = (_startZoom * d.scale).clamp(1.0, _maxZoom).toDouble();
            final wx = _fullXW / _zoom, wy = _fullYW / _zoom;
            // نقطه‌ی زیرِ انگشت‌ها ثابت می‌ماند (هم برای زوم، هم برای جابه‌جایی)
            _x0 = _focusX - (d.localFocalPoint.dx - _leftAxis) / _plotW * wx;
            _y0 = _focusY - (1 - (d.localFocalPoint.dy - _topPad) / _plotH) * wy;
            _clampView();
          });
        },
        child: CustomPaint(
          size: size,
          painter: _ZoomChartPainter(
            rows: widget.rows,
            visibility: widget.visibility,
            colorIndices: widget.colorIndices,
            showValues: widget.showValues,
            x0: _x0,
            wx: _fullXW / _zoom,
            y0: _y0,
            wy: _fullYW / _zoom,
            plotL: _leftAxis,
            plotT: _topPad,
            plotW: _plotW,
            plotH: _plotH,
          ),
        ),
      );
    });
  }
}

class _ZoomChartPainter extends CustomPainter {
  final List<ChartRow> rows;
  final List<bool> visibility;
  final List<int> colorIndices;
  final bool showValues;
  final double x0, wx, y0, wy;
  final double plotL, plotT, plotW, plotH;

  _ZoomChartPainter({
    required this.rows,
    required this.visibility,
    required this.colorIndices,
    required this.showValues,
    required this.x0,
    required this.wx,
    required this.y0,
    required this.wy,
    required this.plotL,
    required this.plotT,
    required this.plotW,
    required this.plotH,
  });

  double _px(double i) => plotL + (i - x0) / wx * plotW;
  double _py(double v) => plotT + (1 - (v - y0) / wy) * plotH;

  @override
  void paint(Canvas canvas, Size size) {
    final plotRect = Rect.fromLTWH(plotL, plotT, plotW, plotH);

    // ---- خط‌های راهنما و عددهای محور عمودی (متناسب با زوم) ----
    final ns = _computeNiceScale(y0, y0 + wy, 6);
    final gridPaint = Paint()
      ..color = const Color(0xFFD7DFDA)
      ..strokeWidth = 1;
    final tickCount = ((ns.max - ns.min) / ns.step).round();
    for (int i = 0; i <= tickCount; i++) {
      final v = ns.min + i * ns.step;
      if (v < y0 - ns.step * 1e-6 || v > y0 + wy + ns.step * 1e-6) continue;
      final y = _py(v);
      canvas.drawLine(Offset(plotL, y), Offset(plotL + plotW, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: _formatAxisValue(v, ns.step),
          style: const TextStyle(color: Color(0xFF4A5B57), fontWeight: FontWeight.bold, fontSize: 12),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, Offset(plotL - tp.width - 5, y - tp.height / 2));
    }
    canvas.drawLine(Offset(plotL, plotT + plotH), Offset(plotL + plotW, plotT + plotH),
        Paint()..color = const Color(0xFF9AA8A2)..strokeWidth = 1.2);

    // ---- خط‌ها و نقطه‌ها (بریده‌شده به ناحیه‌ی نمودار) ----
    final pxPerIdx = plotW / wx;
    // فاصله‌ی عددها: وقتی دور هستید یکی‌درمیان/کمتر، با زوم همه‌ی عددها نوشته می‌شود
    final labelStride = math.max(1, (34 / pxPerIdx).ceil());
    int order = 0;
    canvas.save();
    canvas.clipRect(plotRect.inflate(8));
    for (int p = 0; p < visibility.length; p++) {
      if (!visibility[p]) continue;
      final color = Color(chartColorPalette[colorIndices[p] % chartColorPalette.length]);
      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      final dotPaint = Paint()..color = color;
      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;

      final points = <Offset>[];
      final rowOf = <int>[];
      for (int r = 0; r < rows.length; r++) {
        final v = p < rows[r].values.length ? parseFaNumber(rows[r].values[p]) : null;
        if (v != null) {
          points.add(Offset(_px(r.toDouble()), _py(v)));
          rowOf.add(r);
        }
      }
      for (int i = 0; i < points.length - 1; i++) {
        final a = points[i], b = points[i + 1];
        if ((a.dx < plotL - 8 && b.dx < plotL - 8) || (a.dx > plotL + plotW + 8 && b.dx > plotL + plotW + 8)) {
          continue;
        }
        canvas.drawLine(a, b, linePaint);
      }
      for (final pt in points) {
        if (pt.dx < plotL - 8 || pt.dx > plotL + plotW + 8) continue;
        canvas.drawCircle(pt, 5, dotPaint);
        canvas.drawCircle(pt, 5, borderPaint);
      }
      if (showValues) {
        for (int i = 0; i < points.length; i++) {
          final pt = points[i];
          if (pt.dx < plotL || pt.dx > plotL + plotW) continue;
          if (rowOf[i] % labelStride != 0) continue;
          // نفرِ اول بالای نقطه، نفرِ دوم زیرِ آن، تا روی هم نیفتند
          _paintValueLabel(canvas, chartValueLabel(rows[rowOf[i]].values[p]), pt, color,
              above: order.isEven, fontSize: 11);
        }
      }
      order++;
    }
    canvas.restore();

    // ---- تاریخ‌های زیرِ محور؛ هرچه بیشتر زوم کنید، تاریخ‌های بیشتری دیده می‌شود ----
    final pxPerIndex = plotW / wx;
    final stride = math.max(1, (38 / pxPerIndex).ceil());
    final first = math.max(0, x0.ceil());
    final last = math.min(rows.length - 1, (x0 + wx).floor());
    final axisY = plotT + plotH + 8;
    for (int r = first; r <= last; r++) {
      if (r % stride != 0) continue;
      final x = _px(r.toDouble());
      if (x < plotL - 4 || x > plotL + plotW + 4) continue;
      canvas.drawLine(Offset(x, plotT + plotH), Offset(x, plotT + plotH + 4),
          Paint()..color = const Color(0xFF9AA8A2)..strokeWidth = 1);
      final tp = TextPainter(
        text: TextSpan(
          text: rows[r].date,
          style: const TextStyle(fontSize: 11, color: Color(0xFF4A5B57), fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      canvas.save();
      canvas.translate(x, axisY);
      canvas.rotate(-0.6);
      tp.paint(canvas, Offset(-tp.width, 0));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ZoomChartPainter old) => true;
}

// =============================================================================
// نقاش نسخه‌ی خروجیِ (کامل و بدون اسکرول) نمودار، برای تبدیل به تصویر PNG
// =============================================================================
