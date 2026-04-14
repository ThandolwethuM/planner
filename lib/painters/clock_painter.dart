import 'dart:math';
import 'package:flutter/material.dart';
import '../models/event.dart';

class PieClockPainter extends CustomPainter {
  final DateTime time;
  final List<Event> todayEvents;
  final Event? currentEvent;

  PieClockPainter(this.time, this.todayEvents, {this.currentEvent});

  static const _bg          = Color(0xFF0A0E1A);
  static const _surface     = Color(0xFF111827);
  static const _gold        = Color(0xFFFFB830);
  static const _white       = Color(0xFFE8EDF5);
  static const _dim         = Color(0xFF8899AA);
  static const _red         = Color(0xFFFF3B30);
  static const _accent      = Color(0xFF4F8EF7);
  static const _unscheduled = Color(0xFF161E2E);

  // ── angle helpers (24 h clock, midnight at top) ───────────────────────────
  double _hAngle(int h, int m) =>
      (h * 60 + m) / 1440.0 * 2 * pi - pi / 2;

  double _hAngleF(double hours) => hours / 24.0 * 2 * pi - pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = min(size.width, size.height) / 2 - 4;

    _drawBackground(canvas, c, r);
    _drawEventSlices(canvas, c, r);
    _drawTaskElapsedArc(canvas, c, r);   // ← new: bright arc on current task
    _drawCenterVeil(canvas, c, r);
    _drawTicks(canvas, c, r);
    _drawAllHourLabels(canvas, c, r);    // ← now shows all 24
    _drawHands(canvas, c, r);
    _drawTaskTimerHand(canvas, c, r);    // ← new: amber progress hand
    _drawCenterCap(canvas, c);
  }

  // ── 1. background ─────────────────────────────────────────────────────────
  void _drawBackground(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, Paint()..color = _unscheduled);
    canvas.drawCircle(c, r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _accent.withValues(alpha: 0.3));
  }

  // ── 2. coloured pie slices ────────────────────────────────────────────────
  void _drawEventSlices(Canvas canvas, Offset c, double r) {
    final sliceR  = r - 14;
    final dayStart = DateTime(time.year, time.month, time.day);
    final dayEnd   = dayStart.add(const Duration(days: 1));

    for (final event in todayEvents) {
      final s = event.startTime.isBefore(dayStart) ? dayStart : event.startTime;
      final e = event.endTime.isAfter(dayEnd)       ? dayEnd   : event.endTime;
      if (!e.isAfter(s)) continue;

      final startAngle = _hAngle(s.hour, s.minute);
      final sweepAngle = e.difference(s).inMinutes / 1440.0 * 2 * pi;
      if (sweepAngle <= 0) continue;

      canvas.drawArc(
        Rect.fromCircle(center: c, radius: sliceR),
        startAngle, sweepAngle, true,
        Paint()
          ..color = event.category.color.withValues(alpha: 0.80)
          ..style = PaintingStyle.fill,
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: sliceR),
        startAngle, sweepAngle, true,
        Paint()
          ..color = _bg.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      final sweepDeg = sweepAngle * 180 / pi;
      if (sweepDeg >= 12) {
        _drawSliceLabel(canvas, c, sliceR,
            startAngle + sweepAngle / 2, event.title, sweepDeg);
      }
    }
  }

  void _drawSliceLabel(Canvas canvas, Offset c, double r,
      double midAngle, String title, double sweepDeg) {
    final labelR  = r * (sweepDeg > 30 ? 0.60 : 0.68);
    final maxChar = sweepDeg > 60 ? 20 : sweepDeg > 30 ? 12 : 8;
    final label   = title.length > maxChar
        ? '${title.substring(0, maxChar - 1)}…'
        : title;

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.9),
          fontSize: sweepDeg > 45 ? 10.0 : 8.5,
          fontWeight: FontWeight.w600,
          shadows: [Shadow(color: Colors.black.withValues(alpha: 0.8), blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.translate(
        c.dx + labelR * cos(midAngle), c.dy + labelR * sin(midAngle));
    var rot = midAngle + pi / 2;
    if (midAngle > 0 && midAngle < pi) rot += pi;
    canvas.rotate(rot);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  // ── 3. task elapsed arc (bright overlay on current task's slice) ──────────
  void _drawTaskElapsedArc(Canvas canvas, Offset c, double r) {
    final ev = currentEvent;
    if (ev == null) return;

    final dayStart = DateTime(time.year, time.month, time.day);
    final taskStart = ev.startTime.isBefore(dayStart) ? dayStart : ev.startTime;

    final startAngle   = _hAngle(taskStart.hour, taskStart.minute);
    final currentAngle = _hAngle(time.hour, time.minute);
    var   sweepAngle   = currentAngle - startAngle;
    if (sweepAngle < 0) sweepAngle += 2 * pi;
    if (sweepAngle <= 0) return;

    final arcR = (r - 14) * 0.82; // sits inside the pie slices

    // Glowing elapsed arc
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: arcR),
      startAngle, sweepAngle, false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..strokeWidth = arcR * 0.38
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt,
    );

    // Bright edge line on top
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: arcR),
      startAngle, sweepAngle, false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Gold dot at current time position
    canvas.drawCircle(
      Offset(c.dx + arcR * cos(currentAngle), c.dy + arcR * sin(currentAngle)),
      5,
      Paint()..color = _gold,
    );
  }

  // ── 4. central veil (hands readable over slices) ─────────────────────────
  void _drawCenterVeil(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(
      c, r,
      Paint()
        ..shader = RadialGradient(
          colors: [_bg.withValues(alpha: 0.82), _bg.withValues(alpha: 0.0)],
          stops: const [0.14, 0.52],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  // ── 5. 24-hour tick marks ─────────────────────────────────────────────────
  void _drawTicks(Canvas canvas, Offset c, double r) {
    final outer = r - 2;
    for (int i = 0; i < 48; i++) {
      final angle     = i / 48.0 * 2 * pi - pi / 2;
      final isHour    = i % 2 == 0;
      final isQuarter = i % 12 == 0;
      final inner     = isQuarter ? outer - 14 : isHour ? outer - 9 : outer - 5;

      canvas.drawLine(
        Offset(c.dx + outer * cos(angle), c.dy + outer * sin(angle)),
        Offset(c.dx + inner * cos(angle), c.dy + inner * sin(angle)),
        Paint()
          ..color = isQuarter
              ? _gold
              : isHour
                  ? _white.withValues(alpha: 0.7)
                  : _dim.withValues(alpha: 0.35)
          ..strokeWidth = isQuarter ? 2.5 : isHour ? 1.5 : 0.8
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
  }

  // ── 6. ALL 24 hour labels — radial, reading from center to outer rim ───────
  void _drawAllHourLabels(Canvas canvas, Offset c, double r) {
    // Place labels just inside the tick ring
    final labelR = r - 27.0;

    for (int h = 0; h < 24; h++) {
      final angle      = _hAngle(h, 0);
      final isCardinal = h % 6 == 0;   // 0, 6, 12, 18
      final isMajor    = h % 3 == 0;   // 3, 9, 15, 21

      final fontSize = isCardinal ? 9.5 : isMajor ? 8.0 : 7.0;
      final color    = isCardinal
          ? _gold
          : isMajor
              ? _white.withValues(alpha: 0.75)
              : _dim.withValues(alpha: 0.65);

      final tp = TextPainter(
        text: TextSpan(
          text: h.toString(),
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: isCardinal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      // Position: center of text at radius labelR along angle
      // Rotation: `angle` so text reads radially outward
      //   • at top (midnight):   text is upright, first char near center
      //   • at right (6 am):     text reads left→right = center→rim
      //   • at bottom (noon):    text reads top→bottom = center→rim
      //   • at left (18 h):      text reads right→left = center→rim
      canvas.save();
      canvas.translate(
          c.dx + labelR * cos(angle), c.dy + labelR * sin(angle));
      canvas.rotate(angle); // align text with radial direction
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  // ── 7. regular clock hands (24-hour hour, normal minute, second) ──────────
  void _drawHands(Canvas canvas, Offset c, double r) {
    final handR = r * 0.48;
    final sec   = time.second + time.millisecond / 1000.0;
    final min   = time.minute + sec / 60.0;
    final hr    = time.hour + min / 60.0;

    _hand(canvas, c,
        angle: _hAngleF(hr), length: handR * 0.55,
        width: 6, color: _white, tail: handR * 0.08);

    _hand(canvas, c,
        angle: min / 60.0 * 2 * pi - pi / 2, length: handR * 0.85,
        width: 4, color: _white.withValues(alpha: 0.9), tail: handR * 0.10);

    final secAngle = sec / 60.0 * 2 * pi - pi / 2;
    canvas.drawLine(
      Offset(c.dx - handR * 0.22 * cos(secAngle),
             c.dy - handR * 0.22 * sin(secAngle)),
      Offset(c.dx + handR * 0.90 * cos(secAngle),
             c.dy + handR * 0.90 * sin(secAngle)),
      Paint()
        ..color = _red
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      Offset(c.dx + handR * 0.60 * cos(secAngle),
             c.dy + handR * 0.60 * sin(secAngle)),
      3.5, Paint()..color = _red,
    );
  }

  // ── 8. task timer hand — amber, sweeps 0→360° across task duration ────────
  // Shows how much of the current task is used up on a per-task scale.
  // Starts pointing at 12 when the task begins; reaches 12 again when it ends.
  void _drawTaskTimerHand(Canvas canvas, Offset c, double r) {
    final ev = currentEvent;
    if (ev == null) return;

    final now          = time;
    final taskStart    = ev.startTime;
    final taskEnd      = ev.endTime;
    final totalMins    = taskEnd.difference(taskStart).inSeconds.toDouble();
    if (totalMins <= 0) return;

    final elapsed      = now.difference(taskStart).inSeconds
        .toDouble()
        .clamp(0.0, totalMins);
    final fraction     = elapsed / totalMins; // 0.0 → 1.0

    // Hand sweeps from top (12) clockwise, one full revolution per task
    final angle = fraction * 2 * pi - pi / 2;

    final handR = r * 0.38; // shorter than hour hand

    // Amber glow behind
    _hand(canvas, c,
        angle: angle,
        length: handR,
        width: 9,
        color: _gold.withValues(alpha: 0.18),
        tail: 0);

    // Amber hand
    _hand(canvas, c,
        angle: angle,
        length: handR,
        width: 5,
        color: _gold,
        tail: handR * 0.12);

    // Amber tip circle
    canvas.drawCircle(
      Offset(c.dx + handR * cos(angle), c.dy + handR * sin(angle)),
      4, Paint()..color = _gold,
    );

    // Small arc from 12 to current position (shows how much of the circle is swept)
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: handR * 0.55),
      -pi / 2, fraction * 2 * pi, false,
      Paint()
        ..color = _gold.withValues(alpha: 0.35)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  void _hand(Canvas canvas, Offset c, {
    required double angle,
    required double length,
    required double width,
    required Color color,
    double tail = 0,
  }) {
    canvas.drawLine(
      Offset(c.dx + 2, c.dy + 2),
      Offset(c.dx + length * cos(angle) + 2, c.dy + length * sin(angle) + 2),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..strokeWidth = width + 2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    final start = tail > 0
        ? Offset(c.dx - tail * cos(angle), c.dy - tail * sin(angle))
        : c;
    canvas.drawLine(
      start,
      Offset(c.dx + length * cos(angle), c.dy + length * sin(angle)),
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  // ── 9. center cap ─────────────────────────────────────────────────────────
  void _drawCenterCap(Canvas canvas, Offset c) {
    canvas.drawCircle(c, 11, Paint()..color = _surface);
    canvas.drawCircle(c, 8,  Paint()..color = _gold);
    canvas.drawCircle(c, 4,  Paint()..color = _bg);
  }

  @override
  bool shouldRepaint(PieClockPainter old) =>
      old.time.second        != time.second        ||
      old.time.minute        != time.minute        ||
      old.time.hour          != time.hour          ||
      old.todayEvents.length != todayEvents.length ||
      old.currentEvent?.id   != currentEvent?.id;
}
