import 'package:uuid/uuid.dart';
import '../models/event.dart';

const _uuid = Uuid();

List<Subtask> _tasks(List<String> titles) =>
    titles.map((t) => Subtask(id: _uuid.v4(), title: t)).toList();

String _afternoonTitle(int weekday) {
  switch (weekday) {
    case DateTime.monday:    return 'Sanaptics – Deep Work';
    case DateTime.tuesday:   return 'Siza';
    case DateTime.wednesday: return 'StockWorx';
    case DateTime.thursday:  return 'Sanaptics';
    case DateTime.friday:    return 'Flexible / Catch-up';
    default:                 return 'Free Block';
  }
}

List<Subtask> _afternoonSubtasks(int weekday) {
  switch (weekday) {
    case DateTime.monday:
    case DateTime.thursday:
      return _tasks([
        'Review open Sanaptics tickets',
        'Deep work block (no interruptions)',
        'Update task board',
        'Note blockers for standup',
      ]);
    case DateTime.tuesday:
      return _tasks([
        'Review Siza backlog',
        'Work on top priority feature',
        'Test recent changes',
        'Update progress notes',
      ]);
    case DateTime.wednesday:
      return _tasks([
        'Review StockWorx backlog',
        'Work on top priority feature',
        'Test recent changes',
        'Update progress notes',
      ]);
    case DateTime.friday:
      return _tasks([
        'Review week\'s progress',
        'Clear small outstanding tasks',
        'Plan priorities for next week',
        'Inbox zero (emails/messages)',
      ]);
    default:
      return [];
  }
}

bool _isExerciseDay(int weekday) =>
    weekday == DateTime.monday ||
    weekday == DateTime.wednesday ||
    weekday == DateTime.friday;

List<Event> generateDefaultEvents({int daysAhead = 60}) {
  final events = <Event>[];
  final today  = DateTime.now();

  for (int d = -1; d <= daysAhead; d++) {
    final day = DateTime(today.year, today.month, today.day)
        .add(Duration(days: d));
    final y  = day.year;
    final m  = day.month;
    final dd = day.day;
    final wd = day.weekday;
    final isWeekday = wd <= 5;

    // ── SLEEP ────────────────────────────────────────────────────────────────
    events.add(Event(
      id: _uuid.v4(),
      title: 'Sleep',
      description: '8 hours of rest',
      startTime: DateTime(y, m, dd, 22, 30),
      endTime:   DateTime(y, m, dd + 1, 6, 30),
      category:   EventCategory.sleep,
      isProtected: true,
      subtasks: _tasks([
        'Wind down screens 30 min before',
        'Set tomorrow\'s alarm',
        'Prep clothes / bag for morning',
      ]),
    ));

    if (isWeekday) {
      final exercise = _isExerciseDay(wd);

      // ── MORNING SETUP ──────────────────────────────────────────────────────
      events.add(Event(
        id: _uuid.v4(),
        title: exercise ? 'Morning Setup + Exercise' : 'Morning Setup',
        description: exercise
            ? 'Light chores, 20–30 min exercise, shower, day review'
            : 'Light chores, shower, day review',
        startTime: DateTime(y, m, dd, 6, 30),
        endTime:   DateTime(y, m, dd, 8, 0),
        category:  exercise ? EventCategory.exercise : EventCategory.chores,
        subtasks: exercise
            ? _tasks([
                'Dishes + quick tidy',
                '20–30 min workout',
                'Shower + get ready',
                'Review today\'s top 3 priorities',
              ])
            : _tasks([
                'Dishes + quick tidy',
                'Shower + get ready',
                'Review today\'s top 3 priorities',
              ]),
      ));

      // ── DEEP FOCUS ────────────────────────────────────────────────────────
      events.add(Event(
        id: _uuid.v4(),
        title: 'Deep Focus Work',
        description:
            'School (if urgent) or Sanaptics deep work – quiet, interruption-free',
        startTime: DateTime(y, m, dd, 8, 0),
        endTime:   DateTime(y, m, dd, 9, 15),
        category:  EventCategory.deepWork,
        subtasks: _tasks([
          'Pick ONE top priority task',
          '45-min uninterrupted work block',
          'Note any blockers',
          'Quick review of output',
        ]),
      ));

      // ── STANDUP ───────────────────────────────────────────────────────────
      events.add(Event(
        id: _uuid.v4(),
        title: 'Sanaptics Standup',
        description: 'Daily standup – fixed anchor',
        startTime: DateTime(y, m, dd, 9, 30),
        endTime:   DateTime(y, m, dd, 10, 0),
        category:  EventCategory.meetings,
        subtasks: _tasks([
          'Share yesterday\'s progress',
          'State today\'s plan',
          'Flag any blockers',
        ]),
      ));

      // ── MEETINGS + EXECUTION ──────────────────────────────────────────────
      events.add(Event(
        id: _uuid.v4(),
        title: 'Meetings + Execution',
        description: 'Sanaptics meetings, follow-ups, light execution tasks',
        startTime: DateTime(y, m, dd, 10, 0),
        endTime:   DateTime(y, m, dd, 13, 0),
        category:  EventCategory.meetings,
        subtasks: _tasks([
          'Attend scheduled meetings',
          'Action items from meetings',
          'Reply to messages / emails',
          'Update task board',
        ]),
      ));

      // ── LUNCH & RESET ─────────────────────────────────────────────────────
      events.add(Event(
        id: _uuid.v4(),
        title: 'Lunch & Reset',
        description: 'Lunch, short rest, small chores',
        startTime: DateTime(y, m, dd, 13, 0),
        endTime:   DateTime(y, m, dd, 14, 0),
        category:  EventCategory.meals,
        subtasks: _tasks([
          'Eat a proper lunch',
          '15-min rest / walk',
          'One small quick chore',
        ]),
      ));

      // ── SECONDARY WORK BLOCK ──────────────────────────────────────────────
      events.add(Event(
        id: _uuid.v4(),
        title: _afternoonTitle(wd),
        description: 'One business per day – prevents mental overload',
        startTime: DateTime(y, m, dd, 14, 0),
        endTime:   DateTime(y, m, dd, 16, 30),
        category:  wd == DateTime.friday
            ? EventCategory.other
            : EventCategory.deepWork,
        subtasks: _afternoonSubtasks(wd),
      ));

      // ── LIFE ADMIN ────────────────────────────────────────────────────────
      events.add(Event(
        id: _uuid.v4(),
        title: 'Life Admin',
        description: 'Cleaning, cooking prep, reset your space',
        startTime: DateTime(y, m, dd, 16, 30),
        endTime:   DateTime(y, m, dd, 17, 30),
        category:  EventCategory.chores,
        subtasks: _tasks([
          'Tidy living space',
          'Prep dinner ingredients',
          'Do laundry if needed',
          'Reset desk / workspace',
        ]),
      ));
    }

    // ── RELATIONSHIP TIME ────────────────────────────────────────────────────
    final relStart = isWeekday ? 17 : 14;
    events.add(Event(
      id: _uuid.v4(),
      title: 'Relationship Time',
      description: 'Partner time – dinner, talk, be present. NON-NEGOTIABLE.',
      startTime: DateTime(y, m, dd, relStart, 30),
      endTime:   DateTime(y, m, dd, 21, 0),
      category:  EventCategory.relationship,
      subtasks: _tasks([
        'Cook / order dinner together',
        'Put phone away during dinner',
        'Check in on each other\'s day',
        'Plan something fun for the weekend',
      ]),
    ));

    // ── WIND DOWN ─────────────────────────────────────────────────────────────
    events.add(Event(
      id: _uuid.v4(),
      title: 'Wind Down',
      description: 'Light work if needed, plan next day, or rest',
      startTime: DateTime(y, m, dd, 21, 0),
      endTime:   DateTime(y, m, dd, 22, 30),
      category:  EventCategory.windDown,
      subtasks: _tasks([
        'Write tomorrow\'s top 3 priorities',
        'Review what went well today',
        'No heavy work / screens down',
      ]),
    ));
  }

  return events;
}
