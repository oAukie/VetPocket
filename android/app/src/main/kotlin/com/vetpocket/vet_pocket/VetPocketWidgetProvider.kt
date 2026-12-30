package com.vetpocket.vet_pocket

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

class VetPocketWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "vetpocket_widget_prefs"
        const val KEY_TITLE = "title"
        const val KEY_DOSES_SUMMARY = "doses_summary"
        const val KEY_MEALS_SUMMARY = "meals_summary"
        const val KEY_NEXT_ITEM = "next_item"
        const val KEY_UPDATED_AT = "updated_at"

        private const val DEFAULT_TITLE = "VetPocket Today"
        private const val DEFAULT_DOSES_SUMMARY = "0/0 doses"
        private const val DEFAULT_MEALS_SUMMARY = "0 meals • 0 water"
        private const val DEFAULT_NEXT_ITEM = "All caught up!"
        private const val DEFAULT_UPDATED_AT = ""

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val title = prefs.getString(KEY_TITLE, DEFAULT_TITLE) ?: DEFAULT_TITLE
            val dosesSummary =
                prefs.getString(KEY_DOSES_SUMMARY, DEFAULT_DOSES_SUMMARY) ?: DEFAULT_DOSES_SUMMARY
            val mealsSummary =
                prefs.getString(KEY_MEALS_SUMMARY, DEFAULT_MEALS_SUMMARY) ?: DEFAULT_MEALS_SUMMARY
            val nextItem = prefs.getString(KEY_NEXT_ITEM, DEFAULT_NEXT_ITEM) ?: DEFAULT_NEXT_ITEM
            val updatedAt =
                prefs.getString(KEY_UPDATED_AT, DEFAULT_UPDATED_AT) ?: DEFAULT_UPDATED_AT

            val views = RemoteViews(context.packageName, R.layout.vetpocket_widget)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_doses_summary, dosesSummary)
            views.setTextViewText(R.id.widget_meals_summary, mealsSummary)
            views.setTextViewText(R.id.widget_next_item, nextItem)

            if (updatedAt.isBlank()) {
                views.setTextViewText(R.id.widget_updated_at, "")
                views.setViewVisibility(R.id.widget_updated_at, View.GONE)
            } else {
                views.setTextViewText(R.id.widget_updated_at, updatedAt)
                views.setViewVisibility(R.id.widget_updated_at, View.VISIBLE)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
