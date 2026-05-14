package com.example.pause_app

import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class InterventionActivity : FlutterActivity() {

    private val CHANNEL = "pause_app/launch"
    private var blockedAppFromIntent: String? = null
    private var methodChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        updateBlockedAppFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        updateBlockedAppFromIntent(intent)

        val blocked = blockedAppFromIntent
        if (blocked != null) {
            methodChannel?.invokeMethod("onNewBlockedApp", blocked)
        }
    }

    private fun updateBlockedAppFromIntent(intent: Intent?) {
        blockedAppFromIntent = intent?.getStringExtra("blocked_app")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel!!.setMethodCallHandler { call, result ->
            when (call.method) {
                "getBlockedApp" -> {
                    val app = blockedAppFromIntent
                    blockedAppFromIntent = null // Clear to prevent persistent intent screens
                    result.success(app)
                }

                "markAppAllowed" -> {
                    val pkg = call.argument<String>("package") ?: blockedAppFromIntent
                    if (pkg != null) {
                        PauseServiceState.setAllowed(this, pkg)
                    }
                    result.success(null)
                }

                "openApp" -> {
                    val pkg = call.argument<String>("package") ?: blockedAppFromIntent
                    if (pkg != null) {
                        val launchIntent = packageManager.getLaunchIntentForPackage(pkg)
                        if (launchIntent != null) {
                            startActivity(launchIntent)
                            result.success(true)
                            finish() // Kill overlay task once target app opens
                        } else {
                            result.error("APP_NOT_FOUND", "Cannot find $pkg", null)
                        }
                    } else {
                        result.error("INVALID_ARG", "Missing package", null)
                    }
                }

                "triggerHome" -> {
                    val intent = Intent(Intent.ACTION_MAIN)
                    intent.addCategory(Intent.CATEGORY_HOME)
                    intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    startActivity(intent)
                    result.success(null)
                    finish() // Kill overlay task
                }
                
                // Fallback for settings if called from overlay
                "openAccessibilitySettings" -> {
                    val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }
}
