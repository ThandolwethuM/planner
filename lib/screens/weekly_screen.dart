import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../providers/events_provider.dart';
import '../widgets/event_form_sheet.dart';

const double _kHourH = 48.0;
const int _kStart = 6;
const int _kEnd = 23;
const double _kLabelW = 40.0;

class WeeklyScreen extends StatefulWidget {
  const WeeklyScreen({super.key});

  @override
  State<WeeklyScreen> createState() => _WeeklyScreenState();
}

class _WeeklyScreenState extends State<WeeklyScreen> {
  late DateTime _weekStart; // Monday of selected week
  late ScrollController _scrollCtrl;

  @override
  void initState() {
    super.initState();
    _weekStart = _mondayOf(DateTime.now());
    final now = DateTime.now();
    final offset =
        ((now.hour - _kStart - 1) * _kHourH).clamp(0.0, double.infinity);
    _scrollCtrl = ScrollController(initialScrollOffset: offset);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  DateTime _mondayOf(DateTime d) =>
      d.subtract(Duration(days: d.weekday - 1));

  void _prevWeek() =>
      setState(() => _weekStart = _weekStart.subtract(const Duration(days: 7)));
  void _nextWeek() =>
      setState(() => _weekStart = _weekStart.add(const Duration(days: 7)));

  @override
  Widget build(BuildContext context) {
    final days = List.generate(7, (i) => _weekStart.add(Duration(days: i)));
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            showEventForm(context, initialDate: DateTime.now()),
        backgroundColor: const Color(0xFF4F8EF7),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _WeekHeader(
              weekStart: _weekStart,
              days: days,
              onPrev: _prevWeek,
              onNext: _nextWeek,
              onToday: () =>
                  setState(() => _weekStart = _mondayOf(DateTime.now())),
            ),
            Expanded(
              child: _WeekGrid(days: days, scrollCtrl: _scrollCtrl),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Week header (day column labels) ─────────────────────────────────────────

class _WeekHeader extends StatelessWidget {
  final DateTime weekStart;
  final List<DateTime> days;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToday;

  const _WeekHeader({
    required this.weekStart,
    required this.days,
    required this.onPrev,
    required this.onNext,
    required this.onToday,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Container(
      color: const Color(0xFF111827),
      child: Column(
        children: [
          // Week range + nav
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left,
                      color: Color(0xFF4F8EF7)),
                  onPressed: onPrev,
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: onToday,
                    child: Text(
                      '${DateFormat('MMM d').format(days.first)} – '
                      '${DateFormat('MMM d, y').format(days.last)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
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
          ),

          // Day labels
          Row(
            children: [
              SizedBox(width: _kLabelW),
              ...days.map((d) {
                final isToday = d.year == now.year &&
                    d.month == now.month &&
                    d.day == now.day;
                return Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        Text(
                          DateFormat('E').format(d),
                          style: TextStyle(
                            color: isToday
                                ? const Color(0xFF4F8EF7)
                                : const Color(0xFF8899AA),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: isToday
                              ? const BoxDecoration(
                                  color: Color(0xFF4F8EF7),
                                  shape: BoxShape.circle,
                                )
                              : null,
                          alignment: Alignment.center,
                          child: Text(
                            '${d.day}',
                            style: TextStyle(
                              color: isToday
                                  ? Colors.white
                                  : Colors.white70,
                              fontSize: 13,
                              fontWeight: isToday
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
          const Divider(height: 1, color: Color(0xFF1A2236)),
        ],
      ),
    );
  }
}

// ─── Week grid ────────────────────────────────────────────────────────────────

class _WeekGrid extends StatelessWidget {
  final List<DateTime> days;
  final ScrollController scrollCtrl;

  const _WeekGrid({required this.days, required this.scrollCtrl});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventsProvider>();
    final now = DateTime.now();
    final totalH = (_kEnd - _kStart) * _kHourH;

    return SingleChildScrollView(
      controller: scrollCtrl,
      physics: const BouncingScrollPhysics(),
      child: SizedBox(
        height: totalH,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time labels
            SizedBox(
              width: _kLabelW,
              child: Stack(
                children: List.generate(_kEnd - _kStart, (i) {
                  final hour = _kStart + i;
                  final label = hour == 0
                      ? '12a'
                      : hour < 12
                          ? '${hour}a'
                          : hour == 12
                              ? '12p'
                              : '${hour - 12}p';
                  return Positioned(
                    top: i * _kHourH - 6,
                    left: 0,
                    right: 4,
                    child: Text(
                      label,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          color: Color(0xFF8899AA), fontSize: 10),
                    ),
                  );
                }),
              ),
            ),
            // Day columns
            ...days.map((day) {
              final dayEvents = provider
                  .eventsForDay(day)
                  .where((e) => e.category != EventCategory.sleep)
                  .toList();
              final isToday = day.year == now.year &&
                  day.month == now.month &&
                  day.day == now.day;

              return Expanded(
                child: Stack(
                  children: [
                    // Hour lines
                    ...List.generate(_kEnd - _kStart, (i) => Positioned(
                          top: i * _kHourH,
                          left: 0,
                          right: 0,
                          height: _kHourH,
                          child: Container(
                            decoration: const BoxDecoration(
                              border: Border(
                                  top: BorderSide(
                                      color: Color(0xFF1A2236),
                                      width: 0.5)),
                            ),
                          ),
                        )),

                    // Sleep overlay
                    Positioned(
                      top: (22 - _kStart) * _kHourH +
                          30 * (_kHourH / 60),
                      left: 1,
                      right: 1,
                      bottom: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D1117).withValues(alpha: 0.7),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4),
                            topRight: Radius.circular(4),
                          ),
                        ),
                      ),
                    ),

                    // Events
                    ...dayEvents.map((e) =>
                        _positionedBlock(context, e, day)),

                    // Today indicator
                    if (isToday)
                      Positioned(
                        top: ((now.hour - _kStart) * _kHourH +
                                now.minute * (_kHourH / 60)) -
                            1,
                        left: 0,
                        right: 0,
                        child: Container(
                            height: 1.5,
                            color: const Color(0xFFFF3B30)),
                      ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _positionedBlock(BuildContext context, Event event, DateTime day) {
    final start = event.startTime;
    final end = event.endTime;

    final effectiveStart = start.hour < _kStart
        ? DateTime(day.year, day.month, day.day, _kStart, 0)
        : start;
    final effectiveEnd = end.hour > _kEnd
        ? DateTime(day.year, day.month, day.day, _kEnd, 0)
        : end;

    final top = ((effectiveStart.hour - _kStart) * _kHourH +
        effectiveStart.minute * (_kHourH / 60));
    final height = (effectiveEnd.difference(effectiveStart).inMinutes *
            (_kHourH / 60))
        .clamp(8.0, double.infinity);

    return Positioned(
      top: top + 1,
      left: 1,
      right: 1,
      height: height - 2,
      child: GestureDetector(
        onTap: () {
          if (event.isProtected) return;
          showEventForm(context, existing: event);
        },
        child: Container(
          decoration: BoxDecoration(
            color: event.category.color.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(4),
            border: Border(
              left: BorderSide(color: event.category.color, width: 2),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          child: Text(
            event.title,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
