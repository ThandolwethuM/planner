import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../painters/clock_painter.dart';
import '../providers/events_provider.dart';
import '../models/event.dart';

class ClockScreen extends StatefulWidget {
  const ClockScreen({super.key});

  @override
  State<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends State<ClockScreen> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider    = context.watch<EventsProvider>();
    final todayEvents = provider.eventsForDay(_now);
    final current     = provider.currentEvent;
    final next        = provider.nextEvent;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),

            // Date
            Text(
              _formatDate(_now),
              style: const TextStyle(
                color: Color(0xFF8899AA),
                fontSize: 12,
                letterSpacing: 2,
                fontWeight: FontWeight.w300,
              ),
            ),
            const SizedBox(height: 4),

            // Pie clock
            Expanded(
              flex: 6,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: PieClockPainter(_now, todayEvents, currentEvent: current),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Digital time
            Text(
              _formatTime(_now),
              style: const TextStyle(
                color: Color(0xFFE8EDF5),
                fontSize: 42,
                fontWeight: FontWeight.w200,
                letterSpacing: 4,
              ),
            ),
            Text(
              _formatAmPm(_now),
              style: const TextStyle(
                color: Color(0xFF4F8EF7),
                fontSize: 12,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 12),

            // Current / Next event banners
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  if (current != null)
                    _EventBanner(event: current, isCurrent: true),
                  if (current != null &&
                      next != null &&
                      next.id != current.id)
                    const SizedBox(height: 8),
                  if (next != null &&
                      (current == null || next.id != current.id))
                    _EventBanner(event: next, isCurrent: false),
                  if (current == null && next == null)
                    const _EmptyBanner(),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Colour legend — scrollable row
            if (todayEvents.isNotEmpty) _Legend(events: todayEvents),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    const days = [
      'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY',
      'FRIDAY', 'SATURDAY', 'SUNDAY'
    ];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${days[d.weekday - 1]} • ${months[d.month - 1]} ${d.day}';
  }

  String _formatTime(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatAmPm(DateTime d) => d.hour < 12 ? 'AM' : 'PM';
}

// ── Event banner (NOW / NEXT) ─────────────────────────────────────────────────

class _EventBanner extends StatelessWidget {
  final Event event;
  final bool isCurrent;

  const _EventBanner({required this.event, required this.isCurrent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: event.category.color.withValues(alpha: isCurrent ? 0.22 : 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: event.category.color.withValues(alpha: isCurrent ? 0.55 : 0.25),
          width: isCurrent ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: event.category.color.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: Icon(event.category.icon,
                size: 16, color: event.category.color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCurrent ? 'NOW' : 'NEXT',
                  style: TextStyle(
                    color: event.category.color,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  event.title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Text(
            '${_fmt(event.startTime)}–${_fmt(event.endTime)}',
            style: const TextStyle(color: Color(0xFF8899AA), fontSize: 11),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final p = d.hour < 12 ? 'a' : 'p';
    return '$h:$m$p';
  }
}

class _EmptyBanner extends StatelessWidget {
  const _EmptyBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline,
              color: Color(0xFF4F8EF7), size: 16),
          SizedBox(width: 8),
          Text('All clear – enjoy your free time!',
              style: TextStyle(color: Color(0xFF8899AA), fontSize: 13)),
        ],
      ),
    );
  }
}

// ── Colour legend ─────────────────────────────────────────────────────────────

class _Legend extends StatelessWidget {
  final List<Event> events;

  const _Legend({required this.events});

  @override
  Widget build(BuildContext context) {
    // Deduplicate by category, keep order of first appearance
    final seen = <EventCategory>{};
    final unique = events
        .where((e) => e.category != EventCategory.sleep && seen.add(e.category))
        .toList();

    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: unique.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = unique[i].category;
          return Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: cat.color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: cat.color.withValues(alpha: 0.5), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: cat.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Text(
                  cat.label,
                  style: TextStyle(
                      color: cat.color,
                      fontSize: 10,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
