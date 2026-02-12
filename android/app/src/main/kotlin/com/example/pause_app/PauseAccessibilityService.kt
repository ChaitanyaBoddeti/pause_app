package com.example.pause_app

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.util.Log
import android.view.accessibility.AccessibilityEvent

/**
 * AccessibilityService that detects when a protected app is opened
 * and launches the Flutter pause flow.
 *
 * Key improvements over the original:
 * - Reads protected apps from SharedPreferences (dynamic, not hardcoded)
 * - Per-app cooldown via SharedPreferences (survives process death)
 * - Deduplicates consecutive events for the same package
 * - Excludes own package from interception
 * - Uses FLAG_ACTIVITY_CLEAR_TOP to prevent duplicate activities
 */
class PauseAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "PauseService"
        private const val OWN_PACKAGE = "com.example.pause_app"
    }

    // Deduplication: skip if same package fires consecutively
    private var lastSeenPackage: String? = null

    override fun onServiceConnected() {
        Log.d(TAG, "Accessibility service connected")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val packageName = event.packageName?.toString() ?: return

        // Skip our own package
        if (packageName == OWN_PACKAGE) return

        // Skip system UI packages (notification shade, launcher, etc.)
        if (packageName.startsWith("com.android.systemui") ||
            packageName.startsWith("com.android.launcher") ||
            packageName == "android"
        ) return

        // Deduplicate: skip if same package as last seen
        if (packageName == lastSeenPackage) return
        lastSeenPackage = packageName

        Log.d(TAG, "Foreground package: $packageName")

        // Check if this package is protected
        val protectedPackages = PauseServiceState.getProtectedPackages(this)
        if (packageName !in protectedPackages) return

        // Check per-app cooldown
        if (PauseServiceState.isWithinCooldown(this, packageName)) {
            Log.d(TAG, "Within cooldown for $packageName, skipping")
            return
        }

        Log.d(TAG, "Intercepting $packageName — launching pause flow")

        // Launch MainActivity with blocked_app extra
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("blocked_app", packageName)
        }
        startActivity(intent)
    }

    override fun onInterrupt() {
        Log.d(TAG, "Accessibility service interrupted")
    }
}
