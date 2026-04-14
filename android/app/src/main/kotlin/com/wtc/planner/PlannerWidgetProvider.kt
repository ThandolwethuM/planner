package com.wtc.planner

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class PlannerWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, widgetId)
        }
    }

    companion object {
        fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            widgetId: Int
        ) {
            val prefs: SharedPreferences = HomeWidgetPlugin.getData(context)

            val currentEvent = prefs.getString("widget_current_event", null)
            val nextEvent = prefs.getString("widget_next_event", null)
            val nextTime = prefs.getString("widget_next_time", null)
            val currentCategory = prefs.getString("widget_current_category", null)

            val timeFmt = SimpleDateFormat("h:mm a", Locale.getDefault())
            val currentTime = timeFmt.format(Date())

            val views = RemoteViews(context.packageName, R.layout.planner_widget)

            // Current time
            views.setTextViewText(R.id.widget_time, currentTime)

            // Current event
            if (currentEvent != null) {
                views.setTextViewText(R.id.widget_current_label, "NOW")
                views.setTextViewText(R.id.widget_current_event, currentEvent)
            } else {
                views.setTextViewText(R.id.widget_current_label, "FREE")
                views.setTextViewText(R.id.widget_current_event, "No active event")
            }

            // Next event
            if (nextEvent != null) {
                views.setTextViewText(R.id.widget_next_label, "NEXT • $nextTime")
                views.setTextViewText(R.id.widget_next_event, nextEvent)
            } else {
                views.setTextViewText(R.id.widget_next_label, "")
                views.setTextViewText(R.id.widget_next_event, "All done for today!")
            }

            // Tap to open app
            val intent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context, 0, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
