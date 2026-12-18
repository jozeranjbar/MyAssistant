part of '../reminder_screen.dart';

class _ReminderList extends StatelessWidget {
  final List<Reminder> reminders;
  final Color color;
  final String emptyEmoji;
  final String emptyText;
  final String addLabel;
  final VoidCallback onAdd;
  final void Function(Reminder) onEdit;
  final void Function(Reminder, bool) onToggle;
  final void Function(Reminder) onDelete;

  const _ReminderList({
    required this.reminders,
    required this.color,
    required this.emptyEmoji,
    required this.emptyText,
    required this.addLabel,
    required this.onAdd,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 100),
      children: [
        if (reminders.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 50),
            child: Column(
              children: [
                Text(emptyEmoji, style: const TextStyle(fontSize: 40)),
                const SizedBox(height: 10),
                Text(emptyText, style: const TextStyle(color: Colors.grey, fontSize: 14)),
              ],
            ),
          )
        else
          ...reminders.map((r) => _ReminderCard(
                reminder: r,
                color: color,
                onTap: () => onEdit(r),
                onToggle: (v) => onToggle(r, v),
                onDelete: () => onDelete(r),
              )),
        const SizedBox(height: 6),
        Material(
          color: color,
          borderRadius: BorderRadius.circular(18),
          elevation: 4,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onAdd,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                addLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final Reminder reminder;
  final Color color;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const _ReminderCard({
    required this.reminder,
    required this.color,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = reminder.category == ReminderCategory.medication ? reminder.dose : reminder.note;
    return Opacity(
      opacity: reminder.isActive ? 1 : 0.5,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(18),
          border: Border(right: BorderSide(color: color, width: 5)),
          boxShadow: [BoxShadow(color: color.withOpacity(0.15), blurRadius: 16, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 62,
                  child: Text(
                    toPersianDigits(reminder.isCycleDayPaused(DateTime.now())
                        ? 'توقف'
                        : reminder.cycleTodaySlot() != null
                        ? Reminder.formatMinutesOfDay(
                            reminder.cycleTodaySlot()!.hour * 60 + reminder.cycleTodaySlot()!.minute)
                        : reminder.timeLabel),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(reminder.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                          if (subtitle.isNotEmpty)
                            Text(subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(_repeatLabelFa(reminder), style: TextStyle(fontSize: 11, color: color)),
                          ),
                          if (reminder.repeatType == RepeatType.cycle && reminder.cycleMinutes.isNotEmpty)
                            Text(
                              toPersianDigits(reminder.cycleSummary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: color.withOpacity(0.8)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Switch(value: reminder.isActive, onChanged: onToggle, activeColor: color),
              ],
            ),
            const Divider(height: 1),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: onTap,
                  icon: Icon(Icons.edit_outlined, size: 16, color: color),
                  label: Text('ویرایش', style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.bold)),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                  label: const Text('حذف این یادآوری', style: TextStyle(color: Colors.red, fontSize: 12.5, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _repeatLabelFa(Reminder r) {
    final label = r.repeatLabel;
    // اعداد داخل برچسب (برای «هر چند روز/ساعت یک‌بار») هم فارسی نمایش داده شوند
    return toPersianDigits(label);
  }
}

/// ---------------- فرم افزودن/ویرایش (Bottom Sheet) ----------------
