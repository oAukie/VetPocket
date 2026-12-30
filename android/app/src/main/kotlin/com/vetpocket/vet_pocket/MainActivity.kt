package com.vetpocket.vet_pocket

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.hardware.fingerprint.FingerprintManager
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BIOMETRIC_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canAuthenticate" -> result.success(canAuthenticateBiometric())
                "authenticate" -> {
                    val args = call.arguments as? Map<*, *>
                    val title = (args?.get("title") as? String)?.takeIf { it.isNotBlank() }
                        ?: "Unlock VetPocket"
                    val subtitle = (args?.get("subtitle") as? String) ?: ""
                    authenticateBiometric(title, subtitle, result)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun canAuthenticateBiometric(): Boolean {
        return try {
            when {
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.R -> {
                    val manager = getSystemService(BiometricManager::class.java) ?: return false
                    manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK) ==
                        BiometricManager.BIOMETRIC_SUCCESS
                }
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q -> {
                    val manager = getSystemService(BiometricManager::class.java) ?: return false
                    @Suppress("DEPRECATION")
                    manager.canAuthenticate() == BiometricManager.BIOMETRIC_SUCCESS
                }
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.P -> {
                    if (!packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)) {
                        return false
                    }
                    @Suppress("DEPRECATION")
                    val fingerprintManager = getSystemService(FingerprintManager::class.java)
                        ?: return false
                    @Suppress("DEPRECATION")
                    fingerprintManager.isHardwareDetected &&
                        fingerprintManager.hasEnrolledFingerprints()
                }
                else -> false
            }
        } catch (_: Throwable) {
            false
        }
    }

    private fun authenticateBiometric(
        title: String,
        subtitle: String,
        result: MethodChannel.Result
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            result.success(false)
            return
        }

        val replied = AtomicBoolean(false)
        fun finish(success: Boolean) {
            if (replied.compareAndSet(false, true)) {
                runOnUiThread {
                    result.success(success)
                }
            }
        }

        try {
            val builder = BiometricPrompt.Builder(this)
                .setTitle(title)
                .setNegativeButton("Use PIN", mainExecutor) { _, _ ->
                    finish(false)
                }
            if (subtitle.isNotBlank()) {
                builder.setSubtitle(subtitle)
            }

            val prompt = builder.build()
            val cancellationSignal = CancellationSignal()
            prompt.authenticate(
                cancellationSignal,
                mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        authResult: BiometricPrompt.AuthenticationResult?
                    ) {
                        finish(true)
                    }

                    override fun onAuthenticationError(
                        errorCode: Int,
                        errString: CharSequence?
                    ) {
                        finish(false)
                    }
                }
            )
        } catch (_: Throwable) {
            finish(false)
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
        ACTION_WIDGET_DOSE -> "widget_dose"
        ACTION_WIDGET_MEAL -> "widget_meal"
        ACTION_WIDGET_WATER -> "widget_water"
        else -> null
    }

    companion object {
        private const val CHANNEL = "com.vetpocket.vet_pocket/widget"
        private const val BIOMETRIC_CHANNEL = "com.vetpocket.vet_pocket/biometric"
        private const val ACTION_SHORTCUT_MEAL = "com.vetpocket.SHORTCUT_MEAL"
        private const val ACTION_SHORTCUT_MEDS = "com.vetpocket.SHORTCUT_MEDS"
        private const val ACTION_SHORTCUT_VISITS = "com.vetpocket.SHORTCUT_VISITS"
        private const val ACTION_SHORTCUT_PETS = "com.vetpocket.SHORTCUT_PETS"
        const val ACTION_WIDGET_DOSE = "com.vetpocket.WIDGET_DOSE"
        const val ACTION_WIDGET_MEAL = "com.vetpocket.WIDGET_MEAL"
        const val ACTION_WIDGET_WATER = "com.vetpocket.WIDGET_WATER"
    }
}
