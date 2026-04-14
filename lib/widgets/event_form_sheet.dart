import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/event.dart';
import '../providers/events_provider.dart';

const _uuid = Uuid();

Future<void> showEventForm(
  BuildContext context, {
  Event? existing,
  DateTime? initialDate,
  TimeOfDay? initialStart,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF111827),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _EventFormSheet(
      existing: existing,
      initialDate: initialDate ?? DateTime.now(),
      initialStart: initialStart,
    ),
  );
}

class _EventFormSheet extends StatefulWidget {
  final Event? existing;
  final DateTime initialDate;
  final TimeOfDay? initialStart;

  const _EventFormSheet({
    this.existing,
    required this.initialDate,
    this.initialStart,
  });

  @override
  State<_EventFormSheet> createState() => _EventFormSheetState();
}

class _EventFormSheetState extends State<_EventFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _newTaskCtrl;
  late EventCategory _category;
  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late List<Subtask> _subtasks;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl   = TextEditingController(text: e?.title ?? '');
    _descCtrl    = TextEditingController(text: e?.description ?? '');
    _newTaskCtrl = TextEditingController();
    _category    = e?.category ?? EventCategory.other;
    _date        = e != null
        ? DateTime(e.startTime.year, e.startTime.month, e.startTime.day)
        : widget.initialDate;
    _start       = e != null
        ? TimeOfDay(hour: e.startTime.hour, minute: e.startTime.minute)
        : widget.initialStart ?? const TimeOfDay(hour: 9, minute: 0);
    _end         = e != null
        ? TimeOfDay(hour: e.endTime.hour, minute: e.endTime.minute)
        : TimeOfDay(
            hour: (_start.hour + 1).clamp(0, 23), minute: _start.minute);
    // Deep-copy subtasks so edits don't mutate the original
    _subtasks = e?.subtasks.map((s) => s.copyWith()).toList() ?? [];
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _newTaskCtrl.dispose();
    super.dispose();
  }

  // ── subtask helpers ────────────────────────────────────────────────────────
  void _addSubtask() {
    final title = _newTaskCtrl.text.trim();
    if (title.isEmpty) return;
    setState(() {
      _subtasks.add(Subtask(id: _uuid.v4(), title: title));
      _newTaskCtrl.clear();
    });
  }

  void _toggleSubtask(String id) {
    setState(() {
      final i = _subtasks.indexWhere((s) => s.id == id);
      if (i != -1) _subtasks[i].completed = !_subtasks[i].completed;
    });
  }

  void _deleteSubtask(String id) {
    setState(() => _subtasks.removeWhere((s) => s.id == id));
  }

  void _renameSubtask(String id, String newTitle) {
    final i = _subtasks.indexWhere((s) => s.id == id);
    if (i != -1) setState(() => _subtasks[i].title = newTitle);
  }

  // ── date / time pickers ───────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => _darkPickerTheme(ctx, child!),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (ctx, child) => _darkPickerTheme(ctx, child!),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        final sm = picked.hour * 60 + picked.minute;
        final em = _end.hour * 60 + _end.minute;
        if (em <= sm) {
          final ne = sm + 60;
          _end = TimeOfDay(
              hour: (ne ~/ 60).clamp(0, 23), minute: ne % 60);
        }
      } else {
        _end = picked;
      }
    });
  }

  Widget _darkPickerTheme(BuildContext ctx, Widget child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF4F8EF7),
            surface: Color(0xFF1A2236),
          ),
        ),
        child: child,
      );

  // ── save / delete ─────────────────────────────────────────────────────────
  void _save() {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title')),
      );
      return;
    }
    final start = DateTime(
        _date.year, _date.month, _date.day, _start.hour, _start.minute);
    var end = DateTime(
        _date.year, _date.month, _date.day, _end.hour, _end.minute);
    if (end.isBefore(start)) end = end.add(const Duration(days: 1));

    final provider = context.read<EventsProvider>();
    if (widget.existing != null) {
      provider.updateEvent(widget.existing!.copyWith(
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        startTime: start,
        endTime: end,
        category: _category,
        subtasks: _subtasks,
      ));
    } else {
      provider.addEvent(Event(
        id: _uuid.v4(),
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        startTime: start,
        endTime: end,
        category: _category,
        subtasks: _subtasks,
      ));
    }
    Navigator.pop(context);
  }

  void _delete() {
    context.read<EventsProvider>().deleteEvent(widget.existing!.id);
    Navigator.pop(context);
  }

  // ── build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isEdit  = widget.existing != null;
    final done    = _subtasks.where((s) => s.completed).length;
    final total   = _subtasks.length;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (_, scrollCtrl) => SingleChildScrollView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Header row
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit ? 'Edit Event' : 'New Event',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (isEdit && widget.existing!.isProtected)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock, size: 12, color: Colors.white38),
                          SizedBox(width: 4),
                          Text('Protected',
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 11)),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Title
              _field(controller: _titleCtrl, label: 'Title', icon: Icons.title),
              const SizedBox(height: 10),

              // Description
              _field(
                  controller: _descCtrl,
                  label: 'Description (optional)',
                  icon: Icons.notes,
                  maxLines: 2),
              const SizedBox(height: 14),

              // Date + times
              Row(children: [
                Expanded(
                    child: _tileBtn(
                        icon: Icons.calendar_today,
                        label: _fmtDate(_date),
                        onTap: _pickDate)),
                const SizedBox(width: 8),
                Expanded(
                    child: _tileBtn(
                        icon: Icons.access_time,
                        label: _fmtTime(_start),
                        onTap: () => _pickTime(true))),
                const SizedBox(width: 8),
                Expanded(
                    child: _tileBtn(
                        icon: Icons.access_time_filled,
                        label: _fmtTime(_end),
                        onTap: () => _pickTime(false))),
              ]),
              const SizedBox(height: 14),

              // Category chips
              const Text('Category',
                  style: TextStyle(color: Color(0xFF8899AA), fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: EventCategory.values.map((cat) {
                  final sel = _category == cat;
                  return GestureDetector(
                    onTap: () => setState(() => _category = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: sel
                            ? cat.color
                            : cat.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: sel
                              ? cat.color
                              : cat.color.withValues(alpha: 0.4),
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(cat.icon,
                              size: 14,
                              color: sel ? Colors.white : cat.color),
                          const SizedBox(width: 4),
                          Text(cat.label,
                              style: TextStyle(
                                  color: sel ? Colors.white : cat.color,
                                  fontSize: 12,
                                  fontWeight: sel
                                      ? FontWeight.bold
                                      : FontWeight.normal)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),
              const Divider(color: Color(0xFF1A2236)),
              const SizedBox(height: 12),

              // ── Checklist ───────────────────────────────────────────────
              Row(
                children: [
                  const Icon(Icons.checklist,
                      color: Color(0xFF4F8EF7), size: 18),
                  const SizedBox(width: 8),
                  const Text('Checklist',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (total > 0)
                    Text(
                      '$done / $total done',
                      style: TextStyle(
                        color: done == total && total > 0
                            ? const Color(0xFF4CAF50)
                            : const Color(0xFF8899AA),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),

              // Progress bar
              if (total > 0) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: done / total,
                    minHeight: 5,
                    backgroundColor: const Color(0xFF1A2236),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      done == total
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFF4F8EF7),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 10),

              // Subtask list
              ..._subtasks.map((s) => _SubtaskTile(
                    subtask: s,
                    onToggle: () => _toggleSubtask(s.id),
                    onDelete: () => _deleteSubtask(s.id),
                    onRename: (v) => _renameSubtask(s.id, v),
                  )),

              // Add subtask row
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newTaskCtrl,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 14),
                      onSubmitted: (_) => _addSubtask(),
                      decoration: InputDecoration(
                        hintText: 'Add checklist item…',
                        hintStyle: const TextStyle(
                            color: Color(0xFF8899AA), fontSize: 14),
                        prefixIcon: const Icon(Icons.add,
                            color: Color(0xFF4F8EF7), size: 18),
                        filled: true,
                        fillColor: const Color(0xFF1A2236),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                              color: Color(0xFF4F8EF7), width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _addSubtask,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4F8EF7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.add,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Action buttons
              Row(children: [
                if (isEdit) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.delete_outline,
                          color: Color(0xFFFF3B30)),
                      label: const Text('Delete',
                          style: TextStyle(color: Color(0xFFFF3B30))),
                      onPressed: _delete,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFFF3B30)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F8EF7),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      isEdit ? 'Save Changes' : 'Add Event',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  // ── shared form widgets ───────────────────────────────────────────────────
  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) =>
      TextField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF8899AA)),
          prefixIcon:
              Icon(icon, color: const Color(0xFF4F8EF7), size: 20),
          filled: true,
          fillColor: const Color(0xFF1A2236),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: Color(0xFF4F8EF7), width: 1.5),
          ),
        ),
      );

  Widget _tileBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF1A2236),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: [
            Icon(icon, color: const Color(0xFF4F8EF7), size: 16),
            const SizedBox(height: 4),
            Text(label,
                style:
                    const TextStyle(color: Colors.white, fontSize: 11)),
          ]),
        ),
      );

  String _fmtDate(DateTime d) {
    const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${wd[d.weekday - 1]} ${d.day}/${d.month}';
  }

  String _fmtTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }
}

// ── Subtask tile ──────────────────────────────────────────────────────────────

class _SubtaskTile extends StatefulWidget {
  final Subtask subtask;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final ValueChanged<String> onRename;

  const _SubtaskTile({
    required this.subtask,
    required this.onToggle,
    required this.onDelete,
    required this.onRename,
  });

  @override
  State<_SubtaskTile> createState() => _SubtaskTileState();
}

class _SubtaskTileState extends State<_SubtaskTile> {
  bool _editing = false;
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.subtask.title);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _commitRename() {
    final t = _ctrl.text.trim();
    if (t.isNotEmpty) widget.onRename(t);
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.subtask.completed;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          // Checkbox
          GestureDetector(
            onTap: widget.onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? const Color(0xFF4F8EF7)
                    : Colors.transparent,
                border: Border.all(
                  color: done
                      ? const Color(0xFF4F8EF7)
                      : const Color(0xFF8899AA),
                  width: 1.5,
                ),
              ),
              child: done
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 10),

          // Title or edit field
          Expanded(
            child: _editing
                ? TextField(
                    controller: _ctrl,
                    autofocus: true,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 14),
                    onSubmitted: (_) => _commitRename(),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      filled: true,
                      fillColor: const Color(0xFF1A2236),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                            color: Color(0xFF4F8EF7), width: 1),
                      ),
                    ),
                  )
                : GestureDetector(
                    onLongPress: () => setState(() => _editing = true),
                    child: Text(
                      widget.subtask.title,
                      style: TextStyle(
                        color: done
                            ? const Color(0xFF8899AA)
                            : Colors.white,
                        fontSize: 14,
                        decoration: done
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        decorationColor: const Color(0xFF8899AA),
                      ),
                    ),
                  ),
          ),

          // Delete
          GestureDetector(
            onTap: widget.onDelete,
            child: const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.close, size: 16, color: Color(0xFF8899AA)),
            ),
          ),
        ],
      ),
    );
  }
}
