package dev.patty.patty

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.activity.result.ActivityResultLauncher
import androidx.health.connect.client.PermissionController
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var health: HealthConnectChannel? = null
    private var widgets: MethodChannel? = null

    // Registered before the activity starts, as the result API requires.
    private val healthPermissions: ActivityResultLauncher<Set<String>> =
        registerForActivityResult(PermissionController.createRequestPermissionResultContract()) {
            health?.onPermissionResult(it)
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        health = HealthConnectChannel(this) { healthPermissions }.also {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "patty/health")
                .setMethodCallHandler(it)
        }
        widgets = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, Widgets.CHANNEL).also {
            it.setMethodCallHandler(WidgetChannel(applicationContext))
        }
        // A widget tap that started the app leaves its route for Dart to take.
        intent?.getStringExtra(Widgets.EXTRA_ROUTE)?.let { Widgets.pendingRoute = it }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "patty/battery")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isExempt" -> result.success(isExempt())
                    "requestExemption" -> {
                        // Opens the system dialog straight away; the user decides.
                        if (!isExempt() && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                                .setData(Uri.parse("package:$packageName"))
                            startActivity(intent)
                        }
                        result.success(null)
                    }
                    "openAppSettings" -> {
                        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                            .setData(Uri.parse("package:$packageName"))
                        startActivity(intent)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // The app was already open when a widget was tapped.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra(Widgets.EXTRA_ROUTE)?.let { widgets?.invokeMethod("route", it) }
    }

    private fun isExempt(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }
}
