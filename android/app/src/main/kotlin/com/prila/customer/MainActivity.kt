package com.prila.customer

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.util.Log
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.google.android.gms.common.api.ResolvableApiException
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.LocationSettingsRequest
import com.google.android.gms.location.Priority
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "requestLocationAccuracy") {
                    requestLocationAccuracy(result)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SHORTCUT_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pinShortcut" -> pinShortcut(call, result)
                    "syncShortcuts" -> syncShortcuts(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    /** Asks the launcher to pin a home-screen shortcut that opens `routeUri` (prila://book?...) in this activity. */
    private fun pinShortcut(call: MethodCall, result: MethodChannel.Result) {
        try {
            if (!ShortcutManagerCompat.isRequestPinShortcutSupported(this)) {
                result.success(false)
                return
            }
            val id = call.argument<String>("id")
            val shortLabel = call.argument<String>("shortLabel")
            val routeUri = call.argument<String>("routeUri")
            if (id == null || shortLabel == null || routeUri == null) {
                result.error("bad_args", "id, shortLabel and routeUri are required", null)
                return
            }
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(routeUri), this, MainActivity::class.java)
            val info = ShortcutInfoCompat.Builder(this, id)
                .setShortLabel(shortLabel)
                .setLongLabel(call.argument<String>("longLabel") ?: shortLabel)
                .setIcon(IconCompat.createWithResource(this, R.mipmap.ic_launcher))
                .setIntent(intent)
                .build()
            result.success(ShortcutManagerCompat.requestPinShortcut(this, info, null))
        } catch (t: Exception) {
            Log.d(TAG, "pinShortcut failed: ${t.message}")
            result.error("pin_failed", t.message, null)
        }
    }

    /**
     * Keeps pinned favourite shortcuts in step with the rider's saved places: favourites still saved get their
     * current label (and are re-enabled if they were disabled); managed ids with no favourite any more are disabled.
     * Only the ids in `managedIds` are touched, so other pinned shortcuts are never affected.
     */
    private fun syncShortcuts(call: MethodCall, result: MethodChannel.Result) {
        try {
            val managed = call.argument<List<String>>("managedIds") ?: emptyList()
            val active = call.argument<List<Map<String, Any?>>>("active") ?: emptyList()
            val infos = active.mapNotNull { a ->
                val id = a["id"] as? String
                val label = a["label"] as? String
                val route = a["routeUri"] as? String
                if (id == null || label == null || route == null) return@mapNotNull null
                ShortcutInfoCompat.Builder(this, id)
                    .setShortLabel(label)
                    .setLongLabel(label)
                    .setIcon(IconCompat.createWithResource(this, R.mipmap.ic_launcher))
                    .setIntent(Intent(Intent.ACTION_VIEW, Uri.parse(route), this, MainActivity::class.java))
                    .build()
            }
            val activeIds = infos.map { it.id }.toSet()
            val pinnedIds = ShortcutManagerCompat.getShortcuts(this, ShortcutManagerCompat.FLAG_MATCH_PINNED)
                .map { it.id }.toSet()
            val stale = managed.filter { it !in activeIds && it in pinnedIds }
            if (stale.isNotEmpty()) {
                ShortcutManagerCompat.disableShortcuts(this, stale, getString(R.string.shortcut_disabled_message))
            }
            val live = infos.filter { it.id in pinnedIds }
            if (live.isNotEmpty()) {
                ShortcutManagerCompat.enableShortcuts(this, live)
                ShortcutManagerCompat.updateShortcuts(this, live)
            }
            result.success(true)
        } catch (t: Exception) {
            Log.d(TAG, "syncShortcuts failed: ${t.message}")
            result.success(false)
        }
    }

    /** Google's one-tap "Turn on Location Accuracy" dialog. Replies true = on, false = declined / unavailable. */
    private fun requestLocationAccuracy(result: MethodChannel.Result) {
        // A stale pending result (dialog dismissed without a callback) is answered once, then dropped.
        pendingResult?.let {
            Log.d(TAG, "cancelling stale pending result")
            it.success(false)
            pendingResult = null
        }
        val request = LocationRequest.Builder(Priority.PRIORITY_HIGH_ACCURACY, 10000L).build()
        val settings = LocationSettingsRequest.Builder()
            .addLocationRequest(request)
            .setAlwaysShow(true)
            .build()
        LocationServices.getSettingsClient(this)
            .checkLocationSettings(settings)
            .addOnSuccessListener {
                Log.d(TAG, "location settings already satisfied")
                result.success(true)
            }
            .addOnFailureListener { e ->
                Log.d(TAG, "checkLocationSettings failed: ${e::class.java.simpleName}: ${e.message}")
                if (e is ResolvableApiException) {
                    try {
                        pendingResult = result
                        e.startResolutionForResult(this, REQUEST_CHECK_SETTINGS)
                        Log.d(TAG, "showing Google location dialog")
                    } catch (t: Exception) {
                        Log.d(TAG, "startResolutionForResult failed: ${t.message}")
                        pendingResult = null
                        result.success(false)
                    }
                } else {
                    result.success(false) // e.g. no Google Play services
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQUEST_CHECK_SETTINGS) {
            val r = pendingResult
            pendingResult = null
            Log.d(TAG, "dialog result: ${if (resultCode == Activity.RESULT_OK) "Turn on" else "No, thanks ($resultCode)"}")
            r?.success(resultCode == Activity.RESULT_OK)
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    private companion object {
        const val TAG = "PrilaLocation"
        const val CHANNEL = "com.prila/location_settings"
        const val SHORTCUT_CHANNEL = "com.prila/shortcuts"
        const val REQUEST_CHECK_SETTINGS = 9042
    }
}
