package com.example.pause_app

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * SharedPreferences-backed state that survives process death.
 *
 * Used by both AccessibilityService and MainActivity.
 */
object PauseServiceState {
    private const val PREFS_NAME = "pause_service_state"
    private const val KEY_COOLDOWN_MAP = "cooldown_map"
    private const val KEY_PROTECTED_PACKAGES = "protected_packages"
    private const val KEY_COOLDOWN_PERIOD_MS = "cooldown_period_ms"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    // -------------------------------------------------------------------------
    // Per-app Cooldown
    // -------------------------------------------------------------------------

    /**
     * Marks an app as allowed (starts cooldown window).
     */
    fun setAllowed(context: Context, packageName: String) {
        val map = getCooldownMap(context)
        map[packageName] = System.currentTimeMillis()
        saveCooldownMap(context, map)
    }

    /**
     * Checks if a package is within its cooldown grace period.
     */
    fun isWithinCooldown(context: Context, packageName: String): Boolean {
        val map = getCooldownMap(context)
        val lastAllowed = map[packageName] ?: return false
        val cooldownMs = getCooldownPeriodMs(context)
        return System.currentTimeMillis() - lastAllowed < cooldownMs
    }

    private fun getCooldownMap(context: Context): MutableMap<String, Long> {
        val json = prefs(context).getString(KEY_COOLDOWN_MAP, null) ?: return mutableMapOf()
        val obj = JSONObject(json)
        val map = mutableMapOf<String, Long>()
        obj.keys().forEach { key ->
            map[key] = obj.getLong(key)
        }
        return map
    }

    private fun saveCooldownMap(context: Context, map: Map<String, Long>) {
        val obj = JSONObject()
        map.forEach { (k, v) -> obj.put(k, v) }
        prefs(context).edit()
            .putString(KEY_COOLDOWN_MAP, obj.toString())
            .apply()
    }

    // -------------------------------------------------------------------------
    // Protected Packages
    // -------------------------------------------------------------------------

    /**
     * Returns the set of currently protected package names.
     * Called by AccessibilityService on every event.
     */
    fun getProtectedPackages(context: Context): Set<String> {
        val json = prefs(context).getString(KEY_PROTECTED_PACKAGES, null)
            ?: return emptySet()
        val arr = JSONArray(json)
        val set = mutableSetOf<String>()
        for (i in 0 until arr.length()) {
            set.add(arr.getString(i))
        }
        return set
    }

    /**
     * Saves the protected packages list (called from Flutter via MethodChannel).
     */
    fun setProtectedPackages(context: Context, packages: List<String>) {
        val arr = JSONArray()
        packages.forEach { arr.put(it) }
        prefs(context).edit()
            .putString(KEY_PROTECTED_PACKAGES, arr.toString())
            .apply()
    }

    // -------------------------------------------------------------------------
    // Cooldown Period
    // -------------------------------------------------------------------------

    fun getCooldownPeriodMs(context: Context): Long {
        return prefs(context).getLong(KEY_COOLDOWN_PERIOD_MS, 60_000L)
    }

    fun setCooldownPeriodMs(context: Context, ms: Long) {
        prefs(context).edit()
            .putLong(KEY_COOLDOWN_PERIOD_MS, ms)
            .apply()
    }
}
