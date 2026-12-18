import 'dart:async';
import 'package:flutter/material.dart';
import '../models/reminder.dart';
import '../services/reminder_storage_service.dart';
import '../services/notification_service.dart';
import '../utils/persian_numbers.dart';
import 'wake_alarm_screen.dart';
import '../utils/app_log.dart';
import '../widgets/input_styles.dart';

part 'reminder/time_picker.dart';
part 'reminder/reminder_list.dart';
part 'reminder/reminder_edit_sheet.dart';
part 'reminder/form_widgets.dart';

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> with SingleTickerProviderStateMixin {
  final _storage = ReminderStorageService();
  final _notifications = NotificationService();
  List<Reminder> _reminders = [];
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final reminders = await _storage.loadReminders();
    if (!mounted) return;
    setState(() => _reminders = reminders);
  }

  List<Reminder> get _medReminders =>
      _reminders.where((r) => r.category == ReminderCategory.medication).toList()
        ..sort((a, b) => a.timeLabel.compareTo(b.timeLabel));

  List<Reminder> get _dailyReminders =>
      _reminders.where((r) => r.category == ReminderCategory.daily).toList()
        ..sort((a, b) => a.timeLabel.compareTo(b.timeLabel));

  Future<void> _toggleActive(Reminder r, bool value) async {
    r.isActive = value;
    if (value) r.lastFiredAt = DateTime.now();
    await _storage.updateReminder(r);
    await _load();
    if (value) {
      try {
        await _notifications.scheduleReminder(r);
      } catch (e) {
        if (mounted) _showSnack('خطا در فعال‌سازی یادآوری: $e');
      }
    } else {
      unawaited(_notifications.cancelReminder(r.id));
    }
  }

  Future<void> _quickDelete(Reminder r) async {
    final confirmed = await _showConfirmDialog('آیا از حذف مطمئنید؟');
    if (confirmed != true) return;
    await _storage.removeReminder(r.id);
    await _notifications.cancelReminder(r.id);
    await _load();
  }

  Future<bool?> _showConfirmDialog(String message) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openAddOrEdit(ReminderCategory category, {Reminder? existing}) async {
    // پنجره‌ی کوچکِ افزودن/ویرایش بالاترین نقطه‌ی صفحه قرار می‌گیرد (نه پایین
    // یا وسط). دکمه‌ی «ذخیره» و «انصراف» ندارد: هر تغییری که کاربر می‌دهد
    // خودکار ذخیره می‌شود و پنجره با ✕ یا لمسِ بیرون از آن بسته می‌شود.
    await showDialog<void>(
      context: context,
      builder: (_) => _ReminderEditSheet(
        category: category,
        existing: existing,
        onChanged: _persistReminder,
      ),
    );
    if (mounted) await _load();
  }

  /// ذخیره‌ی خودکارِ یک یادآوری (جدید یا ویرایش‌شده) و زمان‌بندی اعلانش.
  /// [ReminderStorageService.updateReminder] اگر یادآوری هنوز در لیست نباشد،
  /// آن را اضافه می‌کند؛ پس برای یادآوریِ تازه هم همین تابع کافی است.
  Future<void> _persistReminder(Reminder saved) async {
    await _storage.updateReminder(saved);
    // لیست را همین الان به‌روزرسانی کن؛ زمان‌بندی اعلان ممکن است روی برخی
    // گوشی‌ها (به‌خصوص بار اول) چند ثانیه طول بکشد و نباید صفحه را معطل کند.
    await _load();
    if (saved.isActive) {
      try {
        // اعلان‌های قبلیِ این یادآوری (مثلاً از برنامه‌ی چندروزه‌ی قبلی) پاک
        // شوند تا اعلانِ تکراریِ قدیمی باقی نماند.
        await _notifications.cancelReminder(saved.id);
        await _notifications.scheduleReminder(saved);
      } catch (e) {
        if (mounted) _showSnack('خطا در زمان‌بندی یادآوری: $e');
      }
    } else {
      unawaited(_notifications.cancelReminder(saved.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    const medColor = Color(0xFF1D4ED8);
    const dailyColor = Color(0xFF20C997);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🔔 تنظیمات اعلان‌ها',
          style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF1B5E20),
          labelColor: const Color(0xFF1B5E20),
          unselectedLabelColor: const Color(0xFF1B5E20).withOpacity(0.55),
          tabs: const [
            Tab(text: '💊 داروها'),
            Tab(text: '⏰ زنگ بیداری'),
            Tab(text: '📝 یادآوری‌های روزمره'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ReminderList(
            reminders: _medReminders,
            color: medColor,
            emptyEmoji: '💊',
            emptyText: 'هنوز دارویی ثبت نشده',
            addLabel: '+ افزودن دارو',
            onAdd: () => _openAddOrEdit(ReminderCategory.medication),
            onEdit: (r) => _openAddOrEdit(ReminderCategory.medication, existing: r),
            onToggle: _toggleActive,
            onDelete: _quickDelete,
          ),
          const WakeAlarmScreen(),
          _ReminderList(
            reminders: _dailyReminders,
            color: dailyColor,
            emptyEmoji: '📝',
            emptyText: 'هنوز یادآوری روزمره‌ای ثبت نشده',
            addLabel: '+ افزودن یادآوری روزمره',
            onAdd: () => _openAddOrEdit(ReminderCategory.daily),
            onEdit: (r) => _openAddOrEdit(ReminderCategory.daily, existing: r),
            onToggle: _toggleActive,
            onDelete: _quickDelete,
          ),
        ],
      ),
    );
  }
}
