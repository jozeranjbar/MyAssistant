package com.myassistant.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.text.style.StyleSpan
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import java.util.Calendar
import java.util.Locale

class WeatherClockWidgetProvider : AppWidgetProvider() {

    /** سبک ظاهریِ یک متغیر: معمولی، بولد، یا ساعت (بولد + بزرگ‌تر + درخشان). */
    private enum class ItemStyle { REGULAR, BOLD, CLOCK }

    /** یک متغیرِ منفرد که باید پشت سر بقیه‌ی متغیرها در متنِ پیوسته چیده شود. */
    private data class FlowItem(val text: String, val color: Int, val relativeSize: Float, val style: ItemStyle)

    companion object {
        private const val ACTION_TICK = "com.myassistant.app.WIDGET_TICK"

        // اندازه‌ی پایه‌ی فونت متن (بر حسب sp) که بقیه‌ی اندازه‌ها نسبت به آن محاسبه می‌شوند
        private const val BASE_TEXT_SIZE_SP = 14f

        // برای تخمینِ تعداد سطرهایی که در ارتفاعِ فعلیِ ویجت جا می‌شود (بر حسب dp):
        // سطرِ اول (دارای ساعتِ بزرگ)، هر سطرِ بعدی، و حاشیه‌ی بالا و پایین.
        // چون سیستم اندازه‌ی واقعیِ متن را به ویجت نمی‌دهد، این‌ها تخمینی و کمی
        // محتاطانه‌اند تا آخرین سطر نیمه‌بریده نشود و «…» درست نشان داده شود.
        private const val FIRST_LINE_DP = 40
        private const val OTHER_LINE_DP = 19
        private const val VERTICAL_PADDING_DP = 8
        private const val DEFAULT_MAX_LINES = 3
        private const val MAX_LINES_CAP = 8

        private fun buildTickPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, WeatherClockWidgetProvider::class.java).apply {
                action = ACTION_TICK
            }
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            return PendingIntent.getBroadcast(context, 0, intent, flags)
        }

        /**
         * به‌جای یک آلارم تکرارشونده‌ی غیردقیق (که سیستم برای صرفه‌جویی باتری
         * با تأخیر اجرا می‌کند)، هر بار یک آلارم دقیق فقط برای لحظه‌ی شروع
         * دقیقه‌ی بعد تنظیم می‌شود؛ در هر تیک دوباره برای دقیقه‌ی بعدی
         * زمان‌بندی می‌شود.
         */
        private fun scheduleNextTick(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pendingIntent = buildTickPendingIntent(context)
            val nextMinute = Calendar.getInstance().apply {
                add(Calendar.MINUTE, 1)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }.timeInMillis

            // از اندروید ۱۲ (API 31) به بعد، setExactAndAllowWhileIdle بدون
            // مجوزِ «Alarms & reminders» (که کاربر باید دستی از تنظیمات بدهد)
            // یک SecurityException پرتاب می‌کند و کل برنامه/ویجت کرش می‌کند.
            // این دقیقاً همان چیزی است که باعث می‌شد روی گوشی‌های جدید (اندروید
            // ۱۲ به بالا) که هنوز این مجوز داده نشده، افزودن/بروزرسانیِ ویجت
            // باعث کرش شود. اینجا ابتدا مجوز چک می‌شود و در نبودش، به یک آلارمِ
            // غیردقیق (که مجوز نمی‌خواهد و هرگز کرش نمی‌کند) سقوط می‌کنیم؛ فقط
            // ممکن است تیکِ ساعتِ ویجت با چند دقیقه تاخیر برسد، نه بیشتر.
            try {
                val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                        alarmManager.canScheduleExactAlarms()
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && canExact) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, nextMinute, pendingIntent)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, nextMinute, pendingIntent)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, nextMinute, pendingIntent)
                }
            } catch (e: SecurityException) {
                // شبکه‌ی محافظِ نهایی: بعضی OEMها (شیائومی/هواوی/...) حتی با
                // مجوز داده‌شده هم گاهی این استثنا را می‌دهند؛ در این حالت هم
                // آلارمِ غیردقیق جایگزین می‌شود تا برنامه کرش نکند.
                try {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, nextMinute, pendingIntent)
                } catch (e2: SecurityException) {
                    // اگر حتی این هم رد شد، صرفاً از این تیک صرف‌نظر می‌کنیم؛
                    // ویجت با تیکِ بعدی (onUpdate دوره‌ای سیستم) دوباره تلاش می‌کند.
                }
            }
        }

        /**
         * تعداد سطرهایی از متنِ ویجت که در ارتفاعِ فعلیِ آن جا می‌شود. اگر متن
         * بیشتر باشد، TextView با ellipsize=end آخرِ سطرِ آخر را با «…» می‌بُرد.
         * اگر ارتفاع در دسترس نبود، همان سقفِ قدیمی (۳ سطر) استفاده می‌شود.
         */
        private fun estimateMaxLines(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int): Int {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val portrait = context.resources.configuration.orientation != Configuration.ORIENTATION_LANDSCAPE
            // در حالت عمودی ارتفاعِ ویجت = MAX_HEIGHT و در حالت افقی = MIN_HEIGHT
            val heightDp = if (portrait) {
                options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            } else {
                options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
            }
            if (heightDp <= 0) return DEFAULT_MAX_LINES
            val available = heightDp - VERTICAL_PADDING_DP - FIRST_LINE_DP
            val lines = 1 + (if (available > 0) available / OTHER_LINE_DP else 0)
            return lines.coerceIn(1, MAX_LINES_CAP)
        }

        private fun cancelPeriodicTick(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(buildTickPendingIntent(context))
        }
    }

    /** یک متغیر را به builder اضافه می‌کند؛ separator دقیقاً همانی است که پیش از متن درج می‌شود
     *  (""=بدون فاصله، " "=فقط فاصله برای چسباندن به‌هم، "  •  "=نقطه‌ی سفیدِ جداکننده). */
    private fun appendItem(builder: SpannableStringBuilder, item: FlowItem, separator: String) {
        // نقطه‌ی جداکننده و فاصله‌ی ساده رنگ پیش‌فرضِ TextView (سفید) را می‌گیرند،
        // پس نیازی به اسپن رنگ جداگانه برای خودِ separator نیست.
        builder.append(separator)
        val start = builder.length
        builder.append(item.text)
        val end = builder.length
        builder.setSpan(ForegroundColorSpan(item.color), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        builder.setSpan(RelativeSizeSpan(item.relativeSize), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        if (item.style != ItemStyle.REGULAR) {
            builder.setSpan(StyleSpan(Typeface.BOLD), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
    }

    /**
     * ساخت کاملِ RemoteViews، دقیقاً به همین ترتیب:
     * ساعت (زرد طلایی، فونت ۳۰) ← شهر+دما+وضعیت‌آسمان (آبی غلیظ، بدون نقطه‌ی
     * داخلی) ← •(سفید) ← هفته (سبز غلیظ) ← روز/ماه شمسی ← روز/ماه قمری ←
     * روز/ماه میلادی (این سه‌تای آخر بدون نقطه، فقط با فاصله) ← •(سفید) ←
     * مناسبت‌های امروز (تعطیل‌ها قرمز، بقیه سبز روشن). مناسبت‌ها آخرِ متن‌اند؛ اگر جا نشود،
     * ادامه‌شان با «…» بریده می‌شود.
     */
    private fun buildViews(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int): RemoteViews {
        val widgetData = HomeWidgetPlugin.getData(context)
        val views = RemoteViews(context.packageName, R.layout.weather_clock_widget)

        val clockColor = 0xFFFFD700.toInt() // زرد طلایی (ساعت)
        val darkBlueColor = 0xFF0D47A1.toInt() // آبی غلیظ (شهر/دما/وضعیت آسمان)
        val holidayColor = 0xFFA31515.toInt() // قرمز تیره (مناسبت‌های تعطیل)
        val otherOccasionColor = 0xFF006400.toInt() // سبز غلیظ (مناسبت‌های غیرتعطیل)
        val darkGreenColor = 0xFF1B5E20.toInt() // سبز غلیظ (روز هفته)
        val dateColor = 0xFF000000.toInt() // سیاه (تاریخ‌های شمسی/قمری/میلادی)

        val clock = FlowItem(currentTimeText(), clockColor, 30f / BASE_TEXT_SIZE_SP, ItemStyle.CLOCK)
        val city = FlowItem(widgetData.getString("city_name", "—") ?: "—", darkBlueColor, 1.0f, ItemStyle.BOLD)
        val temp = FlowItem(widgetData.getString("temperature", "--") ?: "--", darkBlueColor, 1.3f, ItemStyle.BOLD)
        val emoji = FlowItem(widgetData.getString("weather_emoji", "🌤️") ?: "🌤️", darkBlueColor, 1.4f, ItemStyle.REGULAR)
        // هفته/شمسی/میلادی به‌صورت بومی و زنده محاسبه می‌شوند (نه از حافظه‌ی
        // مشترک) تا همیشه، حتی بلافاصله بعد از روشن‌شدنِ گوشی، درست باشند.
        val today = Calendar.getInstance()
        val gy = today.get(Calendar.YEAR)
        val gm = today.get(Calendar.MONTH) + 1
        val gd = today.get(Calendar.DAY_OF_MONTH)
        val shamsi = PersianCalendarUtils.gregorianToJalali(gy, gm, gd)
        val weekdayIndex = today.get(Calendar.DAY_OF_WEEK) % 7
        val weekdayText = FlowItem(PersianCalendarUtils.shamsiWeekdayNamesFa[weekdayIndex], darkGreenColor, 0.85f, ItemStyle.BOLD)
        val dateShamsi = FlowItem(
            "${shamsi.day} ${PersianCalendarUtils.shamsiMonthNamesFa[shamsi.month - 1]}",
            dateColor, 0.8f, ItemStyle.REGULAR,
        )
        // تاریخِ قمری، برخلاف بقیه، همچنان از حافظه‌ی مشترک خوانده می‌شود؛
        // توضیحِ کامل در PersianCalendarUtils.kt آمده است.
        val dateHijri = FlowItem(widgetData.getString("date_hijri", "—") ?: "—", dateColor, 0.8f, ItemStyle.REGULAR)
        val dateGregorian = FlowItem(
            "$gd ${PersianCalendarUtils.gregorianMonthNamesFa[gm - 1]}",
            dateColor, 0.8f, ItemStyle.REGULAR,
        )

        // مناسبت‌های امروز را فقط وقتی نشان بده که برای همین «امروز» ذخیره شده باشند
        // (بعد از نیمه‌شب تا بروزرسانیِ بعدی، مناسبت‌های دیروز نمایش داده نمی‌شوند).
        val occasionsDate = widgetData.getString("occasions_date", "") ?: ""
        val holidayText = widgetData.getString("occasions_holiday_text", "") ?: ""
        val otherText = widgetData.getString("occasions_other_text", "") ?: ""
        val isToday = occasionsDate == "$gy-$gm-$gd"

        val dot = "  •  "
        val builder = SpannableStringBuilder()
        appendItem(builder, clock, "")
        appendItem(builder, city, " ")
        appendItem(builder, temp, " ")
        appendItem(builder, emoji, " ")
        appendItem(builder, weekdayText, dot)
        appendItem(builder, dateShamsi, " ")
        appendItem(builder, dateHijri, " ")
        appendItem(builder, dateGregorian, " ")
        // اول مناسبت‌های تعطیل (قرمز)، بعد غیرتعطیل (آبی)
        if (isToday && holidayText.isNotEmpty()) {
            appendItem(builder, FlowItem(holidayText, holidayColor, 0.9f, ItemStyle.BOLD), dot)
        }
        if (isToday && otherText.isNotEmpty()) {
            appendItem(builder, FlowItem(otherText, otherOccasionColor, 0.9f, ItemStyle.BOLD), if (holidayText.isNotEmpty()) "،  " else dot)
        }

        views.setTextViewText(R.id.widget_content, builder)
        views.setTextViewTextSize(R.id.widget_content, android.util.TypedValue.COMPLEX_UNIT_SP, BASE_TEXT_SIZE_SP)
        // فقط به اندازه‌ی ارتفاعِ ویجت سطر نشان بده؛ بقیه با «…» بریده می‌شود
        views.setInt(R.id.widget_content, "setMaxLines", estimateMaxLines(context, appWidgetManager, appWidgetId))

        return views
    }

    private fun updateOneWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
        val views = buildViews(context, appWidgetManager, appWidgetId)
        views.setOnClickPendingIntent(R.id.widget_root, buildLaunchAppIntent(context, appWidgetId))
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateOneWidget(context, appWidgetManager, appWidgetId)
        }
        scheduleNextTick(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        // وقتی کاربر اندازه‌ی ویجت را تغییر می‌دهد، چیدمان دوباره بازسازی می‌شود.
        updateOneWidget(context, appWidgetManager, appWidgetId)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TICK) {
            // چون ساعت هم یکی از متغیرهای همان متنِ پویاست، برای تیکِ هر دقیقه
            // هم کل محتوا با updateOneWidget بازسازی می‌شود.
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val ids = appWidgetManager.getAppWidgetIds(ComponentName(context, WeatherClockWidgetProvider::class.java))
            for (appWidgetId in ids) {
                updateOneWidget(context, appWidgetManager, appWidgetId)
            }
            // زمان‌بندی تیک دقیق بعدی
            scheduleNextTick(context)
        }
    }

    private fun buildLaunchAppIntent(context: Context, appWidgetId: Int): PendingIntent {
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(context, appWidgetId, launchIntent, flags)
    }

    private fun currentTimeText(): String {
        // اعداد انگلیسی (بدون تبدیل به فارسی)، به‌صورت ۲۴ ساعتی.
        val calendar = Calendar.getInstance()
        val hour24 = calendar.get(Calendar.HOUR_OF_DAY)
        val minute = calendar.get(Calendar.MINUTE)
        return String.format(Locale.US, "%02d:%02d", hour24, minute)
    }

    override fun onEnabled(context: Context) {
        scheduleNextTick(context)
    }

    override fun onDisabled(context: Context) {
        cancelPeriodicTick(context)
    }
}
