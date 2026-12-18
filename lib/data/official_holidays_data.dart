/// تعطیلات رسمیِ «قمری» (مذهبی) سال‌های ۱۴۰۵ و ۱۴۰۶ با تاریخِ «شمسی».
///
/// تاریخ تعطیلات قمری هر سال پس از محاسبه و انتشارِ تقویم رسمی کشور مشخص
/// می‌شود و ممکن است با محاسبه‌ی نجومی ساده یک روز اختلاف داشته باشد. برای
/// همین، این دو سال به‌صورت آماده داخل برنامه هست و بدون اینترنت هم تاریخ
/// درست نمایش داده می‌شود.
///
/// اگر تقویم رسمیِ یک سال بعداً تغییر کرد، یا سال‌های بعدی اضافه شد، کافی است
/// فایل `calendar_update/holidays.json` در گیت‌هاب تکمیل شود؛ برنامه آن را
/// دانلود می‌کند و برای همان سال، جای این فهرست را می‌گیرد.
///
/// تعطیلات ثابتِ شمسی (نوروز، ۲۲ بهمن و ...) در `iranian_holidays.dart` هست.
class BuiltInLunarHoliday {
  final int month; // ماه شمسی ۱ تا ۱۲
  final int day;
  final String title;
  const BuiltInLunarHoliday(this.month, this.day, this.title);
}

const Map<int, List<BuiltInLunarHoliday>> builtInLunarHolidays = {
  1405: [
    BuiltInLunarHoliday(1, 1, 'عید سعید فطر'),
    BuiltInLunarHoliday(1, 2, 'تعطیل به مناسبت عید سعید فطر'),
    BuiltInLunarHoliday(1, 25, 'شهادت امام جعفر صادق (ع)'),
    BuiltInLunarHoliday(3, 6, 'عید سعید قربان'),
    BuiltInLunarHoliday(3, 14, 'عید سعید غدیر خم'),
    BuiltInLunarHoliday(4, 3, 'تاسوعای حسینی'),
    BuiltInLunarHoliday(4, 4, 'عاشورای حسینی'),
    BuiltInLunarHoliday(5, 13, 'اربعین حسینی'),
    BuiltInLunarHoliday(5, 21, 'رحلت رسول اکرم (ص) و شهادت امام حسن مجتبی (ع)'),
    BuiltInLunarHoliday(5, 22, 'شهادت امام رضا (ع)'),
    BuiltInLunarHoliday(5, 30, 'شهادت امام حسن عسکری (ع)'),
    BuiltInLunarHoliday(6, 8, 'میلاد رسول اکرم (ص) و امام جعفر صادق (ع)'),
    BuiltInLunarHoliday(8, 22, 'شهادت حضرت فاطمه زهرا (س)'),
    BuiltInLunarHoliday(10, 2, 'ولادت امام علی (ع) و روز پدر'),
    BuiltInLunarHoliday(10, 16, 'مبعث رسول اکرم (ص)'),
    BuiltInLunarHoliday(11, 4, 'ولادت حضرت قائم (عج) و جشن نیمه شعبان'),
    BuiltInLunarHoliday(12, 9, 'شهادت امام علی (ع)'),
    BuiltInLunarHoliday(12, 19, 'عید سعید فطر'),
    BuiltInLunarHoliday(12, 20, 'تعطیل به مناسبت عید سعید فطر'),
  ],
  1406: [
    BuiltInLunarHoliday(1, 14, 'شهادت امام جعفر صادق (ع)'),
    BuiltInLunarHoliday(2, 27, 'عید سعید قربان'),
    BuiltInLunarHoliday(3, 4, 'عید سعید غدیر خم'),
    BuiltInLunarHoliday(3, 24, 'تاسوعای حسینی'),
    BuiltInLunarHoliday(3, 25, 'عاشورای حسینی'),
    BuiltInLunarHoliday(5, 3, 'اربعین حسینی'),
    BuiltInLunarHoliday(5, 11, 'رحلت رسول اکرم (ص) و شهادت امام حسن مجتبی (ع)'),
    BuiltInLunarHoliday(5, 12, 'شهادت امام رضا (ع)'),
    BuiltInLunarHoliday(5, 20, 'شهادت امام حسن عسکری (ع)'),
    BuiltInLunarHoliday(5, 29, 'میلاد رسول اکرم (ص) و امام جعفر صادق (ع)'),
    BuiltInLunarHoliday(8, 11, 'شهادت حضرت فاطمه زهرا (س)'),
    BuiltInLunarHoliday(9, 21, 'ولادت امام علی (ع) و روز پدر'),
    BuiltInLunarHoliday(10, 5, 'مبعث رسول اکرم (ص)'),
    BuiltInLunarHoliday(10, 23, 'ولادت حضرت قائم (عج) و جشن نیمه شعبان'),
    BuiltInLunarHoliday(11, 28, 'شهادت امام علی (ع)'),
    BuiltInLunarHoliday(12, 8, 'عید سعید فطر'),
    BuiltInLunarHoliday(12, 9, 'تعطیل به مناسبت عید سعید فطر'),
  ],
};
