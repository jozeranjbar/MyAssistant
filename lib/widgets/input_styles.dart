import 'package:flutter/material.dart';

/// ظاهرِ مشترکِ فیلدهای انتخاب (ساعت، دقیقه، روز، ماه، سال) در پنجره‌های انتخاب
/// تاریخ/ساعت و صفحه‌ی تبدیل تاریخ: زمینه‌ی سفید با گوشه‌های گرد و بدون حاشیه.
/// قبلاً همین کد در سه فایل جداگانه تکرار شده بود.
InputDecoration whitePillDecoration({double horizontalPadding = 12}) => InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
