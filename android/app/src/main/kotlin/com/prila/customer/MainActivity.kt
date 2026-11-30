package com.prila.customer

import android.app.Activity
import android.content.Intent
import android.util.Log
import com.google.android.gms.common.api.ResolvableApiException
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.LocationSettingsRequest
import com.google.android.gms.location.Priority
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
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
        const val REQUEST_CHECK_SETTINGS = 9042
    }
}
