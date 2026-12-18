/// مناسبت‌های مذهبیِ غیرتعطیل، بر اساس تاریخ «قمری».
///
/// مناسبت‌های مذهبیِ تعطیل (تاسوعا، عاشورا، عید فطر و ...) در تقویم رسمی
/// (`official_holidays_data.dart`) هستند و اینجا تکرار نشده‌اند.
///
/// تاریخ شمسیِ این مناسبت‌ها هر سال از روی تقویم هجری قمری محاسبه می‌شود و
/// ممکن است با اعلام رسمی رویت هلال یک روز اختلاف داشته باشد.
class ReligiousOccasion {
  final int hMonth; // ماه قمری ۱ تا ۱۲
  final int hDay;
  final String title;
  const ReligiousOccasion(this.hMonth, this.hDay, this.title);
}

const List<ReligiousOccasion> religiousOccasions = [
  // محرم
  ReligiousOccasion(1, 1, 'آغاز سال جدید هجری قمری'),
  ReligiousOccasion(1, 12, 'شهادت امام زین‌العابدین (ع)'),
  // صفر
  ReligiousOccasion(2, 1, 'ورود کاروان اسرا به شام'),
  ReligiousOccasion(2, 7, 'ولادت امام موسی کاظم (ع)'),
  ReligiousOccasion(2, 13, 'شهادت حضرت رقیه (س)'),
  // ربیع‌الاول
  ReligiousOccasion(3, 1, 'هجرت رسول اکرم (ص) از مکه به مدینه'),
  ReligiousOccasion(3, 9, 'آغاز امامت حضرت ولی‌عصر (عج)'),
  // ربیع‌الثانی
  ReligiousOccasion(4, 8, 'ولادت امام حسن عسکری (ع)'),
  ReligiousOccasion(4, 10, 'وفات حضرت معصومه (س)'),
  // جمادی‌الاول
  ReligiousOccasion(5, 5, 'ولادت حضرت زینب (س) و روز پرستار'),
  // جمادی‌الثانی
  ReligiousOccasion(6, 20, 'ولادت حضرت فاطمه زهرا (س) و روز زن و مادر'),
  // رجب
  ReligiousOccasion(7, 1, 'ولادت امام محمد باقر (ع)'),
  ReligiousOccasion(7, 3, 'شهادت امام علی النقی (ع)'),
  ReligiousOccasion(7, 10, 'ولادت امام محمد تقی (ع)'),
  ReligiousOccasion(7, 15, 'وفات حضرت زینب (س)'),
  ReligiousOccasion(7, 25, 'شهادت امام موسی کاظم (ع)'),
  // شعبان
  ReligiousOccasion(8, 3, 'ولادت امام حسین (ع)'),
  ReligiousOccasion(8, 4, 'ولادت حضرت ابوالفضل (ع) و روز جانباز'),
  ReligiousOccasion(8, 5, 'ولادت امام زین‌العابدین (ع)'),
  ReligiousOccasion(8, 11, 'ولادت حضرت علی‌اکبر (ع) و روز جوان'),
  // رمضان
  ReligiousOccasion(9, 1, 'آغاز ماه مبارک رمضان'),
  ReligiousOccasion(9, 10, 'وفات حضرت خدیجه (س)'),
  ReligiousOccasion(9, 15, 'ولادت امام حسن مجتبی (ع)'),
  ReligiousOccasion(9, 19, 'ضربت خوردن امام علی (ع)'),
  // ذی‌القعده
  ReligiousOccasion(11, 1, 'ولادت حضرت معصومه (س) و روز دختر'),
  ReligiousOccasion(11, 11, 'ولادت امام رضا (ع)'),
  ReligiousOccasion(11, 29, 'شهادت امام محمد تقی (ع)'),
  // ذی‌الحجه
  ReligiousOccasion(12, 1, 'ازدواج حضرت علی (ع) و حضرت فاطمه (س)'),
  ReligiousOccasion(12, 9, 'روز عرفه'),
  ReligiousOccasion(12, 15, 'ولادت امام علی النقی (ع)'),
  ReligiousOccasion(12, 24, 'روز مباهله'),
];
