package com.example.pause_app

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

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

        // Detect manual launch (tapping icon)
        if (intent.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_LAUNCHER)) {
            methodChannel?.invokeMethod("navigateToDashboard", null)
            return
        }

        // Push new blocked app to Flutter immediately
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
                    blockedAppFromIntent = null // Clear it after retrieval to prevent persistent intent screens
                    result.success(app)
                }

                "markAppAllowed" -> {
                    val pkg = call.argument<String>("package")
                    if (pkg != null) {
                        PauseServiceState.setAllowed(this, pkg)
                        result.success(null)
                    } else {
                        // Fallback: use the intent's blocked app
                        blockedAppFromIntent?.let {
                            PauseServiceState.setAllowed(this, it)
                        }
                        result.success(null)
                    }
                }

                "openApp" -> {
                    val pkg = call.argument<String>("package")
                    if (pkg != null) {
                        val launchIntent = packageManager.getLaunchIntentForPackage(pkg)
                        if (launchIntent != null) {
                            startActivity(launchIntent)
                            result.success(true)
                        } else {
                            result.error("APP_NOT_FOUND", "Cannot find $pkg", null)
                        }
                    } else {
                        result.error("INVALID_ARG", "Missing package argument", null)
                    }
                }

                "isAccessibilityServiceEnabled" -> {
                    result.success(isAccessibilityServiceEnabled())
                }

                "syncProtectedApps" -> {
                    val packages = call.argument<List<String>>("packages")
                    if (packages != null) {
                        PauseServiceState.setProtectedPackages(this, packages)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARG", "Missing packages argument", null)
                    }
                }

                "syncCooldownPeriod" -> {
                    val seconds = call.argument<Int>("seconds")
                    if (seconds != null) {
                        PauseServiceState.setCooldownPeriodMs(this, seconds * 1000L)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARG", "Missing seconds argument", null)
                    }
                }

                "openAccessibilitySettings" -> {
                    val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(null)
                }

                "getInstalledApps" -> {
                    try {
                        val pm = packageManager
                        val intent = Intent(Intent.ACTION_MAIN, null).apply {
                            addCategory(Intent.CATEGORY_LAUNCHER)
                        }
                        val apps = pm.queryIntentActivities(intent, 0)
                            .filter { it.activityInfo.packageName != packageName } // Exclude self
                            .map { resolveInfo ->
                                mapOf(
                                    "name" to resolveInfo.loadLabel(pm).toString(),
                                    "packageName" to resolveInfo.activityInfo.packageName
                                )
                            }
                            .distinctBy { it["packageName"] }
                            .sortedBy { it["name"]?.lowercase() }
                        result.success(apps)
                    } catch (e: Exception) {
                        result.error("QUERY_FAILED", e.message, null)
                    }
                }

                "triggerHome" -> {
                    val intent = Intent(Intent.ACTION_MAIN)
                    intent.addCategory(Intent.CATEGORY_HOME)
                    intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    startActivity(intent)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    /**
     * Checks if our AccessibilityService is currently enabled.
     */
    private fun isAccessibilityServiceEnabled(): Boolean {
        val am = getSystemService(ACCESSIBILITY_SERVICE) as AccessibilityManager
        val enabledServices = am.getEnabledAccessibilityServiceList(
            AccessibilityServiceInfo.FEEDBACK_GENERIC
        )
        return enabledServices.any {
            it.resolveInfo.serviceInfo.packageName == packageName &&
                it.resolveInfo.serviceInfo.name == PauseAccessibilityService::class.java.name
        }
    }
}
