part of '../chart_maker_screen.dart';

class _ChartScale {
  final double min;
  final double max;
  final double step;
  const _ChartScale(this.min, this.max, this.step);
}

double _niceNumber(double range, bool round) {
  if (range == 0) return 0;
  final exponent = (math.log(range.abs()) / math.ln10).floor();
  final fraction = range.abs() / math.pow(10, exponent);
  double niceFraction;
  if (round) {
    if (fraction < 1.5) {
      niceFraction = 1;
    } else if (fraction < 3) {
      niceFraction = 2;
    } else if (fraction < 7) {
      niceFraction = 5;
    } else {
      niceFraction = 10;
    }
  } else {
    if (fraction <= 1) {
      niceFraction = 1;
    } else if (fraction <= 2) {
      niceFraction = 2;
    } else if (fraction <= 5) {
      niceFraction = 5;
    } else {
      niceFraction = 10;
    }
  }
  return niceFraction * math.pow(10, exponent).toDouble();
}

String _formatAxisValue(double val, double step) {
  final decimalsRaw = -(math.log(step) / math.ln10).floor();
  final decimals = decimalsRaw < 0 ? 0 : decimalsRaw;
  final fixed = val.abs() < step / 1e6 ? 0.0 : val;
  return toFaDigits(fixed.toStringAsFixed(decimals));
}
