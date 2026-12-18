part of '../chart_maker_screen.dart';

/// نتیجه‌ی بررسیِ متنِ پشتیبان
class _BackupCheck {
  final ChartBoardData? data;
  final String message;
  const _BackupCheck(this.data, this.message);
  bool get ok => data != null;
}

/// فقط بخشِ عددیِ مقدار («۵۲ کیلو» ← «۵۲»؛ «51.65» ← «۵۱٫۶۵»)
String chartValueLabel(String raw) {
  final match = RegExp(r'-?\d+(\.\d+)?').firstMatch(normalizeDigits(raw.trim()));
  if (match == null) return '';
  return toFaDigits(match.group(0)!).replaceAll('.', '٫');
}
