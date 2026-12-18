part of '../compass_screen.dart';

class _CoordChip extends StatelessWidget {
  final String label;
  final String value;
  const _CoordChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.indigo.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: Colors.indigo.shade400, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.indigo.shade800)),
        ],
      ),
    );
  }
}

/// رسم صفحه‌ی چرخان قطب‌نما: دایره‌ی بیرونی، خط‌کش درجات، حروف جهت‌ها و
/// (در صورت وجود) نشانگرِ جهتِ قبله.
class _CompassDialPainter extends CustomPainter {
  /// جهتِ قبله بر حسب درجه (نسبت به شمال)؛ اگر null باشد نشانگر رسم نمی‌شود.
  final double? qiblaBearingDeg;

  _CompassDialPainter({this.qiblaBearingDeg});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.045
      ..shader = SweepGradient(
        colors: [Colors.indigo.shade300, Colors.pink.shade200, Colors.indigo.shade300],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius * 0.93, ringPaint);

    final tickPaint = Paint()..color = Colors.indigo.shade200;
    final majorTickPaint = Paint()..color = Colors.indigo.shade700;

    for (int deg = 0; deg < 360; deg += 15) {
      final isCardinal = deg % 90 == 0;
      final isMid = deg % 45 == 0;
      final angle = (deg - 90) * math.pi / 180;
      final outerR = radius * 0.86;
      final innerR = isCardinal ? radius * 0.68 : (isMid ? radius * 0.74 : radius * 0.79);
      final p1 = center + Offset(math.cos(angle), math.sin(angle)) * outerR;
      final p2 = center + Offset(math.cos(angle), math.sin(angle)) * innerR;
      canvas.drawLine(
        p1,
        p2,
        (isCardinal ? majorTickPaint : tickPaint)
          ..strokeWidth = isCardinal ? radius * 0.03 : radius * 0.016,
      );
    }

    _drawLabel(canvas, center, radius * 0.58, 0, 'N', Colors.pink.shade600);
    _drawLabel(canvas, center, radius * 0.58, 90, 'E', Colors.indigo.shade700);
    _drawLabel(canvas, center, radius * 0.58, 180, 'S', Colors.indigo.shade700);
    _drawLabel(canvas, center, radius * 0.58, 270, 'W', Colors.indigo.shade700);

    if (qiblaBearingDeg != null) {
      _drawQiblaMarker(canvas, center, radius, qiblaBearingDeg!);
    }
  }

  /// نشانگرِ جهتِ قبله: یک نقطه‌ی سبز روی حلقه‌ی بیرونی به‌همراه ایموجیِ
  /// کعبه، دقیقاً روی زاویه‌ی محاسبه‌شده — این نشانگر هم مثلِ حروفِ N/E/S/W
  /// جزوِ صفحه‌ی چرخان است، پس با چرخشِ گوشی، خودش را با جهتِ واقعیِ قبله
  /// هماهنگ نگه می‌دارد.
  void _drawQiblaMarker(Canvas canvas, Offset center, double radius, double deg) {
    final angle = (deg - 90) * math.pi / 180;
    final dotCenter = center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.93;
    final dotPaint = Paint()..color = Colors.green.shade600;
    canvas.drawCircle(dotCenter, radius * 0.055, dotPaint);
    canvas.drawCircle(dotCenter, radius * 0.055, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = radius * 0.012);

    final labelCenter = center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.755;
    final tp = TextPainter(
      text: TextSpan(text: '🕋', style: TextStyle(fontSize: radius * 0.16)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, labelCenter - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawLabel(Canvas canvas, Offset center, double r, double deg, String text, Color color) {
    final angle = (deg - 90) * math.pi / 180;
    final pos = center + Offset(math.cos(angle), math.sin(angle)) * r;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: r * 0.42),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _CompassDialPainter oldDelegate) =>
      oldDelegate.qiblaBearingDeg != qiblaBearingDeg;
}

/// کدام صفحه‌ی تنظیماتِ سیستمی باید برای رفعِ خطای فعلی پیشنهاد شود.
enum _LocationSettingsAction {
  /// تنظیماتِ خودِ برنامه (برای مجوزِ رد‌شده‌ی همیشگی — deniedForever).
  openAppSettings,

  /// تنظیماتِ سیستمیِ موقعیت مکانی (برای وقتی GPS/Location Service خاموش است).
  openLocationSettings,
}

/// نشانگر ثابت مثلثی که همیشه رو به بالا (جهت روبه‌رو) اشاره می‌کند.
class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.redAccent.shade200
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawShadow(path, Colors.black, 2, false);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
