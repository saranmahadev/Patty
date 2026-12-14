package dev.patty.patty

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

/**
 * A widget button that logs without opening the app. It starts a short-lived
 * Flutter engine that runs `widgetBackgroundEntry`, which adds the log,
 * publishes a fresh snapshot and calls back `done`.
 */
class WidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Widgets.ACTION_LOG) return
        val action = intent.getStringExtra("action") ?: return
        val value = intent.getStringExtra("value") ?: ""
        val pending = goAsync()
        try {
            run(context.applicationContext, action, value) { pending.finish() }
        } catch (e: Exception) {
            pending.finish()
        }
    }

    private fun run(app: Context, action: String, value: String, finished: () -> Unit) {
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(app)
        loader.ensureInitializationComplete(app, null)
        val engine = FlutterEngine(app)
        val over = AtomicBoolean(false)
        val handler = Handler(Looper.getMainLooper())
        val finish = {
            if (over.compareAndSet(false, true)) {
                engine.destroy()
                Widgets.refreshAll(app)
                finished()
            }
        }
        MethodChannel(engine.dartExecutor.binaryMessenger, Widgets.CHANNEL)
            .setMethodCallHandler(WidgetChannel(app) { handler.post(finish) })
        // The receiver may run only a few seconds; never hold it longer.
        handler.postDelayed(finish, 8000)
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "package:patty/widgets/widget_background.dart",
                "widgetBackgroundEntry",
            ),
            listOf(action, value),
        )
    }
}
