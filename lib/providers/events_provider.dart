import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event.dart';
import '../data/default_events.dart';
import '../services/widget_service.dart';

class EventsProvider extends ChangeNotifier {
  List<Event> _events = [];
  bool _loaded = false;

  List<Event> get events => _events;
  bool get loaded => _loaded;

  /// All events that overlap the given calendar day.
  List<Event> eventsForDay(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return _events
        .where((e) => e.startTime.isBefore(end) && e.endTime.isAfter(start))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  /// Events for the 7-day week that contains [day] (Mon–Sun).
  List<Event> eventsForWeek(DateTime day) {
    final mon =
        day.subtract(Duration(days: day.weekday - 1));
    final sun = mon.add(const Duration(days: 7));
    final monMidnight = DateTime(mon.year, mon.month, mon.day);
    final sunMidnight = DateTime(sun.year, sun.month, sun.day);
    return _events
        .where((e) =>
            e.startTime.isBefore(sunMidnight) &&
            e.endTime.isAfter(monMidnight))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  /// Next event that starts after now (or is currently running).
  Event? get nextEvent {
    final now = DateTime.now();
    final upcoming = _events
        .where((e) => e.endTime.isAfter(now) && e.category != EventCategory.sleep)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  /// Currently running event.
  Event? get currentEvent {
    final now = DateTime.now();
    return _events
        .where((e) =>
            e.startTime.isBefore(now) &&
            e.endTime.isAfter(now) &&
            e.category != EventCategory.sleep)
        .fold<Event?>(null, (prev, e) {
      if (prev == null) return e;
      return e.startTime.isAfter(prev.startTime) ? e : prev;
    });
  }

  Future<void> loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('events_v3');
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List;
        _events = list.map((e) => Event.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {
        _events = generateDefaultEvents();
        await _persist(prefs);
      }
    } else {
      _events = generateDefaultEvents();
      await _persist(prefs);
    }
    _loaded = true;
    notifyListeners();
    await _refreshWidget();
  }

  Future<void> addEvent(Event event) async {
    _events.add(event);
    notifyListeners();
    await _save();
  }

  Future<void> updateEvent(Event event) async {
    final i = _events.indexWhere((e) => e.id == event.id);
    if (i != -1) {
      _events[i] = event;
      notifyListeners();
      await _save();
    }
  }

  Future<void> deleteEvent(String id) async {
    _events.removeWhere((e) => e.id == id);
    notifyListeners();
    await _save();
  }

  Future<void> _refreshWidget() async {
    try {
      await WidgetService.update(current: currentEvent, next: nextEvent);
    } catch (_) {
      // Widget update is best-effort; ignore errors (e.g. on non-Android)
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await _persist(prefs);
    await _refreshWidget();
  }

  Future<void> _persist(SharedPreferences prefs) async {
    final json =
        jsonEncode(_events.map((e) => e.toJson()).toList());
    await prefs.setString('events_v3', json);
  }
}
