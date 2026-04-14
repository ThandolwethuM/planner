import 'package:flutter/material.dart';

// ── Subtask ───────────────────────────────────────────────────────────────────

class Subtask {
  final String id;
  String title;
  bool completed;

  Subtask({required this.id, required this.title, this.completed = false});

  Subtask copyWith({String? id, String? title, bool? completed}) => Subtask(
        id: id ?? this.id,
        title: title ?? this.title,
        completed: completed ?? this.completed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'completed': completed,
      };

  factory Subtask.fromJson(Map<String, dynamic> j) => Subtask(
        id: j['id'] as String,
        title: j['title'] as String,
        completed: j['completed'] as bool? ?? false,
      );
}

// ── EventCategory ─────────────────────────────────────────────────────────────

enum EventCategory {
  deepWork,
  meetings,
  school,
  exercise,
  meals,
  chores,
  relationship,
  windDown,
  sleep,
  other,
}

extension EventCategoryX on EventCategory {
  String get label {
    switch (this) {
      case EventCategory.deepWork:    return 'Deep Work';
      case EventCategory.meetings:    return 'Meetings';
      case EventCategory.school:      return 'School';
      case EventCategory.exercise:    return 'Exercise';
      case EventCategory.meals:       return 'Meals & Reset';
      case EventCategory.chores:      return 'Life Admin';
      case EventCategory.relationship:return 'Relationship';
      case EventCategory.windDown:    return 'Wind Down';
      case EventCategory.sleep:       return 'Sleep';
      case EventCategory.other:       return 'Other';
    }
  }

  Color get color {
    switch (this) {
      case EventCategory.deepWork:    return const Color(0xFF1565C0);
      case EventCategory.meetings:    return const Color(0xFF0277BD);
      case EventCategory.school:      return const Color(0xFF6A1B9A);
      case EventCategory.exercise:    return const Color(0xFF2E7D32);
      case EventCategory.meals:       return const Color(0xFF00695C);
      case EventCategory.chores:      return const Color(0xFF5D4037);
      case EventCategory.relationship:return const Color(0xFFC62828);
      case EventCategory.windDown:    return const Color(0xFF37474F);
      case EventCategory.sleep:       return const Color(0xFF0D1117);
      case EventCategory.other:       return const Color(0xFF455A64);
    }
  }

  IconData get icon {
    switch (this) {
      case EventCategory.deepWork:    return Icons.psychology;
      case EventCategory.meetings:    return Icons.people;
      case EventCategory.school:      return Icons.school;
      case EventCategory.exercise:    return Icons.fitness_center;
      case EventCategory.meals:       return Icons.restaurant;
      case EventCategory.chores:      return Icons.cleaning_services;
      case EventCategory.relationship:return Icons.favorite;
      case EventCategory.windDown:    return Icons.nightlight;
      case EventCategory.sleep:       return Icons.bedtime;
      case EventCategory.other:       return Icons.event;
    }
  }
}

// ── Event ─────────────────────────────────────────────────────────────────────

class Event {
  final String id;
  String title;
  String? description;
  DateTime startTime;
  DateTime endTime;
  EventCategory category;
  bool isProtected;
  List<Subtask> subtasks;

  Event({
    required this.id,
    required this.title,
    this.description,
    required this.startTime,
    required this.endTime,
    required this.category,
    this.isProtected = false,
    List<Subtask>? subtasks,
  }) : subtasks = subtasks ?? [];

  Duration get duration => endTime.difference(startTime);

  int get completedSubtasks => subtasks.where((s) => s.completed).length;

  Event copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    EventCategory? category,
    bool? isProtected,
    List<Subtask>? subtasks,
  }) =>
      Event(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        category: category ?? this.category,
        isProtected: isProtected ?? this.isProtected,
        subtasks: subtasks ?? List.of(this.subtasks),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'category': category.index,
        'isProtected': isProtected,
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
      };

  factory Event.fromJson(Map<String, dynamic> j) => Event(
        id: j['id'] as String,
        title: j['title'] as String,
        description: j['description'] as String?,
        startTime: DateTime.parse(j['startTime'] as String),
        endTime: DateTime.parse(j['endTime'] as String),
        category: EventCategory.values[j['category'] as int],
        isProtected: j['isProtected'] as bool? ?? false,
        subtasks: (j['subtasks'] as List<dynamic>?)
                ?.map((e) => Subtask.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}
