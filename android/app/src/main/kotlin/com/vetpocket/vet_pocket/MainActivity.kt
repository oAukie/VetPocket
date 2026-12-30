package com.vetpocket.vet_pocket

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingShortcut: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureShortcutFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureShortcutFromIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    val args = call.arguments as? Map<*, *>
                    val prefs = getSharedPreferences(
                        VetPocketWidgetProvider.PREFS_NAME,
                        Context.MODE_PRIVATE
                    )
                    prefs.edit()
                        .putString(
                            VetPocketWidgetProvider.KEY_TITLE,
                            (args?.get(VetPocketWidgetProvider.KEY_TITLE) as? String)
                                ?: "VetPocket Today"
                        )
                        .putString(
                            VetPocketWidgetProvider.KEY_DOSES_SUMMARY,
                            (args?.get(VetPocketWidgetProvider.KEY_DOSES_SUMMARY) as? String)
                                ?: "0/0 doses"
                        )
                        .putString(
                            VetPocketWidgetProvider.KEY_MEALS_SUMMARY,
                            (args?.get(VetPocketWidgetProvider.KEY_MEALS_SUMMARY) as? String)
                                ?: "0 meals • 0 water"
                        )
                        .putString(
                            VetPocketWidgetProvider.KEY_NEXT_ITEM,
                            (args?.get(VetPocketWidgetProvider.KEY_NEXT_ITEM) as? String)
                                ?: "All caught up!"
                        )
                        .putString(
                            VetPocketWidgetProvider.KEY_UPDATED_AT,
                            (args?.get(VetPocketWidgetProvider.KEY_UPDATED_AT) as? String)
                                ?: ""
                        )
                        .apply()

                    val appWidgetManager = AppWidgetManager.getInstance(this)
                    val widgetIds = appWidgetManager.getAppWidgetIds(
                        ComponentName(this, VetPocketWidgetProvider::class.java)
                    )
                    if (widgetIds.isNotEmpty()) {
                        val updateIntent = Intent(this, VetPocketWidgetProvider::class.java).apply {
                            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, widgetIds)
                        }
                        sendBroadcast(updateIntent)
                    }
                    result.success(true)
                }

                "consumeShortcut" -> {
                    val action = pendingShortcut
                    pendingShortcut = null
                    result.success(action)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun captureShortcutFromIntent(incomingIntent: Intent?) {
        val mapped = mapShortcutAction(incomingIntent?.action)
        if (mapped != null) {
            pendingShortcut = mapped
            incomingIntent?.action = null
        }
    }

    private fun mapShortcutAction(action: String?): String? = when (action) {
        ACTION_SHORTCUT_MEAL -> "meal"
        ACTION_SHORTCUT_MEDS -> "meds"
        ACTION_SHORTCUT_VISITS -> "visits"
        ACTION_SHORTCUT_PETS -> "pets"
        else -> null
    }

    companion object {
        private const val CHANNEL = "com.vetpocket.vet_pocket/widget"
        private const val ACTION_SHORTCUT_MEAL = "com.vetpocket.SHORTCUT_MEAL"
        private const val ACTION_SHORTCUT_MEDS = "com.vetpocket.SHORTCUT_MEDS"
        private const val ACTION_SHORTCUT_VISITS = "com.vetpocket.SHORTCUT_VISITS"
        private const val ACTION_SHORTCUT_PETS = "com.vetpocket.SHORTCUT_PETS"
    }
}

