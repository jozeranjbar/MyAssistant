part of '../calendar_screen.dart';

class _EventsListView extends StatefulWidget {
  final EventsService eventsService;
  const _EventsListView({required this.eventsService});

  @override
  State<_EventsListView> createState() => _EventsListViewState();
}

class _EventsListViewState extends State<_EventsListView> {
  List<CalendarEvent> _events = [];
  bool _loading = true;
  final _scrollController = ScrollController();
  final Map<String, GlobalKey> _itemKeys = {};
  String? _lastAddedKey;
  bool _didAutoScroll = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _eventKey(CalendarEvent e) => e.id ?? '${e.year ?? ''}-${e.month}-${e.day}-${e.title}';

  Future<void> _load() async {
    final events = await widget.eventsService.getAllEvents();
    if (!mounted) return;
    setState(() {
      _events = events;
      _loading = false;
      _itemKeys.clear();
      for (final e in _events) {
        _itemKeys[_eventKey(e)] = GlobalKey();
      }
    });

    // بار اولی که صفحه باز می‌شود، لیست روی اولین مناسبتِ «ماه جاری» اسکرول می‌شود
    if (!_didAutoScroll && _lastAddedKey == null) {
      _didAutoScroll = true;
      final month = Jalali.now().month;
      final index = _events.indexWhere((e) => e.month == month);
      if (index != -1) {
        final targetKey = _eventKey(_events[index]);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final itemContext = _itemKeys[targetKey]?.currentContext;
          if (itemContext != null) {
            Scrollable.ensureVisible(itemContext, duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
          }
        });
      }
    }

    // بعد از رندر شدن لیست، به مناسبتی که تازه اضافه شده اسکرول می‌کنیم
    if (_lastAddedKey != null) {
      final targetKey = _lastAddedKey;
      _lastAddedKey = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final key = _itemKeys[targetKey];
        if (key?.currentContext != null) {
          Scrollable.ensureVisible(
            key!.currentContext!,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            alignment: 0.3,
          );
        }
      });
    }
  }

  Future<void> _addEvent() async {
    final jPicked = await showJalaliDatePicker(context, allowGregorian: true);
    if (jPicked == null || !mounted) return;

    final titleController = TextEditingController();
    final gDate = jPicked.toDateTime();
    final hPicked = HijriCalendar.fromDate(gDate);

    await showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFDE1EC),
                Color(0xFFFFE8CC),
                Color(0xFFE3F3FF),
              ],
            ),
            boxShadow: [
              BoxShadow(color: Colors.purple.withOpacity(0.25), blurRadius: 24, offset: const Offset(0, 10)),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF8E24AA), Color(0xFFEC407A)]),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(color: Colors.pink.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 5)),
                    ],
                  ),
                  child: const Text('✨ مناسبت جدید ✨',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '📅 شمسی: ${toPersianDigits(jPicked.day.toString())} ${jPicked.formatter.mN} ${toPersianDigits(jPicked.year.toString())}',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.blue.shade800),
                    ),
                    const SizedBox(height: 10),
                    Text('🌍 میلادی: ${DateFormat('d MMMM y').format(gDate)}',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.teal.shade700)),
                    const SizedBox(height: 10),
                    Text(
                      '🌙 قمری: ${toPersianDigits(hPicked.hDay.toString())} ${hijriMonthNamesFa[hPicked.hMonth - 1]} ${toPersianDigits(hPicked.hYear.toString())}',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.orange.shade800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: titleController,
                autofocus: true,
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19, color: Colors.deepPurple),
                decoration: InputDecoration(
                  hintText: 'عنوان مناسبت را بنویسید...',
                  hintStyle: TextStyle(color: Colors.deepPurple.shade200, fontSize: 17),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.deepPurple.shade100, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('انصراف', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF8E24AA), Color(0xFFEC407A)]),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(color: Colors.pink.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 5)),
                          ],
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () async {
                            if (titleController.text.trim().isEmpty) return;
                            await widget.eventsService.addPrivateEvent(jPicked, titleController.text.trim());
                            if (dialogContext.mounted) Navigator.pop(dialogContext);
                            // شناسه‌ی موقت برای پیدا کردن مناسبت تازه اضافه‌شده بعد از رفرش لیست
                            _lastAddedKey = '${jPicked.month}-${jPicked.day}-${titleController.text.trim()}';
                            await _load();
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text('افزودن 🎉',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    titleController.dispose();
  }

  /// رنگِ مناسبت‌ها در این صفحه: تعطیل صورتی، غیرتعطیل آبی
  Color _occasionColor(CalendarEvent e) => e.isHoliday ? Colors.pink.shade600 : Colors.blue.shade700;

  Future<void> _deleteEvent(CalendarEvent e) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف مناسبت'),
        content: Text('آیا از حذف این مناسبت مطمئنید؟\n«${e.title}»'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    if (e.isPublic) {
      await widget.eventsService.hidePublicEvent(e.month, e.day, e.title);
    } else if (e.id != null) {
      await widget.eventsService.removePrivateEvent(e.id!);
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Container(
      color: Colors.pink.shade50,
      child: Stack(
        children: [
          _events.isEmpty
              ? const Center(child: Text('هیچ مناسبتی ثبت نشده است.'))
              : ListView.builder(
                  controller: _scrollController,
                  // همه‌ی ردیف‌ها از قبل ساخته شوند (تعدادشان محدود است) تا اسکرول به
                  // یک مناسبتِ دور، مثلاً ماه جاری، دقیق کار کند.
                  cacheExtent: 100000,
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: _events.length,
                  itemBuilder: (context, index) {
                    final e = _events[index];
                    final isJustAdded = _eventKey(e) == _lastAddedKey;
                    return Container(
                      key: _itemKeys[_eventKey(e)],
                      margin: isJustAdded ? const EdgeInsets.symmetric(horizontal: 6, vertical: 3) : EdgeInsets.zero,
                      decoration: isJustAdded
                          ? BoxDecoration(
                              color: Colors.amber.shade100,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.deepOrange.shade300, width: 2),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.orange.withOpacity(0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3)),
                              ],
                            )
                          : null,
                      child: ListTile(
                        leading: Icon(e.isPublic ? Icons.public : Icons.star, color: _occasionColor(e)),
                        title: Text(e.title,
                            style: TextStyle(
                                color: _occasionColor(e),
                                fontSize: _kOccasionFontSize,
                                fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            '${toPersianDigits(e.day.toString())} ${Jalali(1400, e.month, 1).formatter.mN}${e.year != null ? ' ${toPersianDigits(e.year.toString())}' : ''}'),
                        trailing: e.isHoliday
                            ? null
                            : isJustAdded
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.deepOrange,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text('جدید',
                                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _deleteEvent(e),
                                  ),
                                ],
                              )
                            : IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteEvent(e),
                              ),
                      ),
                    );
                  },
                ),
          Positioned(
            right: 16,
            bottom: MediaQuery.of(context).padding.bottom + 24,
            child: FloatingActionButton.extended(
              onPressed: _addEvent,
              icon: const Icon(Icons.add),
              label: const Text('مناسبت جدید'),
            ),
          ),
        ],
      ),
    );
  }
}
