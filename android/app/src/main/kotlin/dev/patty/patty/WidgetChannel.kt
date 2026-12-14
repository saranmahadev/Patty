package dev.patty.patty

import android.content.Context
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** The `patty/widgets` channel: Dart hands over snapshots; Kotlin hands back routes. */
class WidgetChannel(
    private val ctx: Context,
    private val onDone: (() -> Unit)? = null,
) : MethodChannel.MethodCallHandler {
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "publish" -> {
                val json = call.arguments as? String
                if (json == null) {
                    result.error("bad_args", "snapshot must be a string", null)
                } else {
                    Widgets.store(ctx, json)
                    Widgets.refreshAll(ctx)
                    result.success(null)
                }
            }
            "takeRoute" -> {
                val r = Widgets.pendingRoute
                Widgets.pendingRoute = null
                result.success(r)
            }
            "done" -> {
                onDone?.invoke()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}
