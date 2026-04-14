import 'package:home_widget/home_widget.dart';
import '../models/event.dart';

const _appGroupId = 'com.wtc.planner';
const _providerName = 'com.wtc.planner.PlannerWidgetProvider';

class WidgetService {
  static Future<void> update({
    required Event? current,
    required Event? next,
  }) async {
    await HomeWidget.setAppGroupId(_appGroupId);

    if (current != null) {
      await HomeWidget.saveWidgetData<String>(
          'widget_current_event', current.title);
      await HomeWidget.saveWidgetData<String>(
          'widget_current_category', current.category.label);
    } else {
      await HomeWidget.saveWidgetData<String?>('widget_current_event', null);
      await HomeWidget.saveWidgetData<String?>('widget_current_category', null);
    }

    if (next != null) {
      await HomeWidget.saveWidgetData<String>('widget_next_event', next.title);
      await HomeWidget.saveWidgetData<String>(
          'widget_next_time', _fmt(next.startTime));
    } else {
      await HomeWidget.saveWidgetData<String?>('widget_next_event', null);
      await HomeWidget.saveWidgetData<String?>('widget_next_time', null);
    }

    await HomeWidget.updateWidget(
      androidName: 'PlannerWidgetProvider',
      qualifiedAndroidName: _providerName,
    );
  }

  static String _fmt(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final p = d.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $p';
  }
}
