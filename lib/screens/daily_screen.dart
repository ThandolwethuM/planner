import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../providers/events_provider.dart';
import '../widgets/event_form_sheet.dart';

// --- Layout constants ---
const double _kHourHeight = 80.0;   // pixels per hour
const int _kDayStart = 6;            // 6 AM
const int _kDayEnd = 23;             // 11 PM  (sleep block shown after 22:30)
const double _kTimeWidth = 52.0;
const double _kEventInset = 4.0;

double _minuteOffset(int hour, int minute) =>
    ((hour - _kDayStart) * 60 + minute) * (_kHourHeight / 60);

class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key});

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  late DateTime _selectedDay;
  late ScrollController _scrollCtrl;

  @override
  void initState() {
    super.initState();
    _selectedDay = _today();
    // Scroll to current time minus 1 hour
    final now = DateTime.now();
    final offset = _minuteOffset(now.hour, now.minute) -
        _kHourHeight; // 1h before now
    _scrollCtrl = ScrollController(
        initialScrollOffset: offset.clamp(0.0, double.infinity));
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _prevDay() =>
      setState(() => _selectedDay = _selectedDay.subtract(const Duration(days: 1)));
  void _nextDay() =>
      setState(() => _selectedDay = _selectedDay.add(const Duration(days: 1)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showEventForm(context, initialDate: _selectedDay),
        backgroundColor: const Color(0xFF4F8EF7),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _DateHeader(
              day: _selectedDay,
              onPrev: _prevDay,
              onNext: _nextDay,
              onToday: () => setState(() => _selectedDay = _today()),
            ),
            Expanded(
              child: _DayGrid(
                day: _selectedDay,
                scrollCtrl: _scrollCtrl,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Date header ────────────────────────────────────────────────────────────

class _DateHeader extends StatelessWidget {
  final DateTime day;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToday;

  const _DateHeader({
    required this.day,
    required this.onPrev,
    required this.onNext,
    required this.onToday,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = day.year == now.year &&
        day.month == now.month &&
        day.day == now.day;
    return Container(
      color: const Color(0xFF111827),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left,
                color: Color(0xFF4F8EF7)),
            onPressed: onPrev,
          ),
          Expanded(
            child: GestureDetector(
              onTap: isToday ? null : onToday,
              child: Column(
                children: [
                  Text(
                    DateFormat('EEEE').format(day).toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF4F8EF7),
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    DateFormat('MMMM d, y').format(day),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!isToday)
                    const Text('Tap to jump to today',
                        style: TextStyle(
                            color: Color(0xFF8899AA), fontSize: 10)),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right,
                color: Color(0xFF4F8EF7)),
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

// ─── Day grid ───────────────────────────────────────────────────────────────

class _DayGrid extends StatelessWidget {
  final DateTime day;
  final ScrollController scrollCtrl;

  const _DayGrid({required this.day, required this.scrollCtrl});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventsProvider>();
    final events = provider.eventsForDay(day);
    final now = DateTime.now();
    final isToday = day.year == now.year &&
        day.month == now.month &&
        day.day == now.day;

    final totalHeight = (_kDayEnd - _kDayStart) * _kHourHeight;

    return SingleChildScrollView(
      controller: scrollCtrl,
      physics: const BouncingScrollPhysics(),
      child: GestureDetector(
        onTapUp: (details) {
          // Tap on empty space → open add-event form at tapped time
          final localY = details.localPosition.dy;
          final totalMinutes =
              (localY / _kHourHeight * 60).round() + _kDayStart * 60;
          final tappedHour = (totalMinutes ~/ 60).clamp(0, 23);
          final tappedMin = (totalMinutes % 60).clamp(0, 59);
          showEventForm(
            context,
            initialDate: day,
            initialStart: TimeOfDay(hour: tappedHour, minute: tappedMin),
          );
        },
        child: SizedBox(
          height: totalHeight,
          child: Stack(
            children: [
              // Hour lines
              ...List.generate(_kDayEnd - _kDayStart, (i) {
                final y = i * _kHourHeight;
                final hour = _kDayStart + i;
                return Positioned(
                  top: y,
                  left: 0,
                  right: 0,
                  child: _HourRow(hour: hour),
                );
              }),

              // Events
              ...events
                  .where((e) => e.category != EventCategory.sleep)
                  .map((e) => _positionedEvent(context, e, day)),

              // Sleep overlay after 22:30
              _sleepOverlay(),

              // Current time indicator
              if (isToday) _CurrentTimeLine(now: now),
            ],
          ),
        ),
      ),
    );
  }

  Widget _positionedEvent(BuildContext context, Event event, DateTime day) {
    final start = event.startTime;
    final end = event.endTime;

    // Clamp to visible range
    final effectiveStart = start.hour < _kDayStart
        ? DateTime(day.year, day.month, day.day, _kDayStart, 0)
        : start;
    final effectiveEnd = end.hour > _kDayEnd
        ? DateTime(day.year, day.month, day.day, _kDayEnd, 0)
        : end;

    final top = _minuteOffset(effectiveStart.hour, effectiveStart.minute);
    final height = ((effectiveEnd.difference(effectiveStart).inMinutes) *
            (_kHourHeight / 60))
        .clamp(24.0, double.infinity);

    return Positioned(
      top: top + _kEventInset,
      left: _kTimeWidth + _kEventInset,
      right: _kEventInset,
      height: height - _kEventInset * 2,
      child: _EventBlock(event: event),
    );
  }

  Widget _sleepOverlay() {
    // Show a dark sleep block from 22:30 to end of view
    final sleepStart = _minuteOffset(22, 30);
    final sleepHeight = (_kDayEnd - 22) * _kHourHeight - 30 * (_kHourHeight / 60);
    return Positioned(
      top: sleepStart,
      left: _kTimeWidth,
      right: 0,
      height: sleepHeight.clamp(0, double.infinity),
      child: Container(
        margin: const EdgeInsets.only(left: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1117).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: const Color(0xFF1565C0).withValues(alpha: 0.2), width: 0.5),
        ),
        child: const Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bedtime, color: Color(0xFF4F8EF7), size: 16),
              SizedBox(width: 6),
              Text('Sleep – 10:30 PM → 6:30 AM',
                  style: TextStyle(
                      color: Color(0xFF4F8EF7),
                      fontSize: 12,
                      letterSpacing: 0.5)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Hour row label ──────────────────────────────────────────────────────────

class _HourRow extends StatelessWidget {
  final int hour;
  const _HourRow({required this.hour});

  @override
  Widget build(BuildContext context) {
    final label = hour == 0
        ? '12\nAM'
        : hour < 12
            ? '$hour\nAM'
            : hour == 12
                ? '12\nPM'
                : '${hour - 12}\nPM';
    return SizedBox(
      height: _kHourHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _kTimeWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Text(
                label,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    color: Color(0xFF8899AA),
                    fontSize: 10,
                    height: 1.3),
              ),
            ),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0xFF1A2236), width: 1),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Event block ─────────────────────────────────────────────────────────────

class _EventBlock extends StatelessWidget {
  final Event event;
  const _EventBlock({required this.event});

  @override
  Widget build(BuildContext context) {
    final short = event.duration.inMinutes < 30;
    return GestureDetector(
      onTap: () {
        if (event.isProtected) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                '🔒 "${event.title}" is protected and cannot be edited.'),
            backgroundColor: const Color(0xFF1A2236),
          ));
          return;
        }
        showEventForm(context, existing: event);
      },
      child: Container(
        decoration: BoxDecoration(
          color: event.category.color.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(8),
          border: Border(
            left: BorderSide(
              color: event.category.color,
              width: 3,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: event.category.color.withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: EdgeInsets.symmetric(
            horizontal: 8, vertical: short ? 2 : 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (event.isProtected)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(Icons.lock,
                              size: 10, color: Colors.white70),
                        ),
                      Expanded(
                        child: Text(
                          event.title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: short ? 11 : 13,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (!short && event.description != null)
                    Text(
                      event.description!,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 10),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  // Subtask progress bar
                  if (!short && event.subtasks.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: event.subtasks.isEmpty
                                  ? 0
                                  : event.completedSubtasks /
                                      event.subtasks.length,
                              minHeight: 3,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.2),
                              valueColor:
                                  const AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${event.completedSubtasks}/${event.subtasks.length}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 9),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (!short)
              Text(
                _timeLabel(event.startTime, event.endTime),
                style: const TextStyle(
                    color: Colors.white70, fontSize: 10),
              ),
          ],
        ),
      ),
    );
  }

  String _timeLabel(DateTime s, DateTime e) {
    String fmt(DateTime d) {
      final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
      final m = d.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }

    return '${fmt(s)}–${fmt(e)}';
  }
}

// ─── Current time indicator ───────────────────────────────────────────────────

class _CurrentTimeLine extends StatelessWidget {
  final DateTime now;
  const _CurrentTimeLine({required this.now});

  @override
  Widget build(BuildContext context) {
    final y = _minuteOffset(now.hour, now.minute);
    if (y < 0 || y > (_kDayEnd - _kDayStart) * _kHourHeight) {
      return const SizedBox.shrink();
    }
    return Positioned(
      top: y - 1,
      left: _kTimeWidth - 6,
      right: 0,
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: Color(0xFFFF3B30),
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Container(
              height: 1.5,
              color: const Color(0xFFFF3B30),
            ),
          ),
        ],
      ),
    );
  }
}
