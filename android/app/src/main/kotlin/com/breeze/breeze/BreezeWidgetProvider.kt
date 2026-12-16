package com.breeze.breeze

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class BreezeWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.breeze_widget_layout).apply {
                val todayDate = widgetData.getString("today_date", "Today") ?: "Today"
                val todayStatus =
                    widgetData.getString("today_status", "Tap to write")
                        ?: "Tap to write"

                setTextViewText(R.id.widget_date_text, todayDate)
                setTextViewText(R.id.widget_status_text, todayStatus)

                val pendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("breeze://today"),
                )
                setOnClickPendingIntent(R.id.breeze_widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
