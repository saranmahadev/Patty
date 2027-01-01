package dev.patty.patty

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.time.LocalDate

/**
 * Draws the four home screen widgets from the snapshot the app publishes.
 * Every string and number is made in Dart; nothing here computes health data.
 */
object Widgets {
    const val CHANNEL = "patty/widgets"
    const val ACTION_LOG = "in.saranmahadev.patty.WIDGET_LOG"
    const val EXTRA_ROUTE = "patty_route"
    private const val PREFS = "patty_widgets"
    private const val KEY = "snapshot"

    /** A route from a widget tap that started the app, taken once by Dart. */
    @Volatile
    var pendingRoute: String? = null

    private val providers = listOf(
        QuickLogWidget::class.java,
        WaterWidget::class.java,
        MoodWidget::class.java,
        TodayWidget::class.java,
    )

    fun store(ctx: Context, json: String) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY, json).apply()
    }

    /** The snapshot, or null when none was published or it is from another day. */
    private fun fresh(ctx: Context): JSONObject? {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
            ?: return null
        return try {
            JSONObject(raw).takeIf { it.optString("day") == LocalDate.now().toString() }
        } catch (e: Exception) {
            null
        }
    }

    /** Whether numbers may be shown right now. */
    private fun values(s: JSONObject?): Boolean = s != null && s.optBoolean("show", false)

    fun refreshAll(ctx: Context) {
        val mgr = AppWidgetManager.getInstance(ctx)
        for (p in providers) {
            val ids = mgr.getAppWidgetIds(ComponentName(ctx, p))
            if (ids.isNotEmpty()) update(ctx, mgr, p, ids)
        }
    }

    fun update(ctx: Context, mgr: AppWidgetManager, provider: Class<*>, ids: IntArray) {
        val s = fresh(ctx)
        for (id in ids) {
            val views = when (provider) {
                QuickLogWidget::class.java -> quick(ctx)
                WaterWidget::class.java -> water(ctx, s)
                MoodWidget::class.java -> mood(ctx, s)
                else -> today(ctx, s)
            }
            mgr.updateAppWidget(id, views)
        }
    }

    // ---- taps ------------------------------------------------------------

    private fun open(ctx: Context, route: String, code: Int): PendingIntent {
        val i = Intent(ctx, MainActivity::class.java)
            .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra(EXTRA_ROUTE, route)
        return PendingIntent.getActivity(ctx, code, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    private fun log(ctx: Context, action: String, value: String, code: Int): PendingIntent {
        val i = Intent(ctx, WidgetActionReceiver::class.java)
            .setAction(ACTION_LOG)
            .putExtra("action", action)
            .putExtra("value", value)
        return PendingIntent.getBroadcast(ctx, code, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    // ---- the four widgets ----------------------------------------------------

    private fun quick(ctx: Context): RemoteViews {
        val v = RemoteViews(ctx.packageName, R.layout.widget_quick)
        v.setOnClickPendingIntent(R.id.q_water, log(ctx, "water", "", 11))
        v.setOnClickPendingIntent(R.id.q_mood, open(ctx, "capture:mood", 12))
        v.setOnClickPendingIntent(R.id.q_walk, open(ctx, "capture:workout", 13))
        v.setOnClickPendingIntent(R.id.q_weigh, open(ctx, "capture:weight", 14))
        v.setOnClickPendingIntent(R.id.root, open(ctx, "today", 10))
        return v
    }

    private fun water(ctx: Context, s: JSONObject?): RemoteViews {
        val v = RemoteViews(ctx.packageName, R.layout.widget_water)
        val show = values(s)
        val w = if (show) s!!.optJSONObject("water") else null
        v.setTextViewText(R.id.value, w?.optString("value") ?: "–")
        v.setTextViewText(R.id.unit, w?.optString("unit") ?: "")
        v.setTextViewText(R.id.of, w?.optString("of") ?: if (show) "" else "Tap to log")
        v.setProgressBar(R.id.bar, 100, w?.optInt("progress", 0) ?: 0, false)
        v.setTextViewText(R.id.add, s?.optString("serving")?.takeIf { it.isNotEmpty() } ?: "+ water")
        v.setOnClickPendingIntent(R.id.add, log(ctx, "water", "", 21))
        v.setOnClickPendingIntent(R.id.root, open(ctx, "today", 20))
        return v
    }

    private fun mood(ctx: Context, s: JSONObject?): RemoteViews {
        val v = RemoteViews(ctx.packageName, R.layout.widget_mood)
        val m = if (values(s)) s!!.optJSONObject("mood") else null
        val level = m?.optInt("level", 0) ?: 0
        val dots = intArrayOf(R.id.m1, R.id.m2, R.id.m3, R.id.m4, R.id.m5)
        for ((i, id) in dots.withIndex()) {
            val on = level == i + 1
            v.setInt(id, "setBackgroundResource", if (on) R.drawable.widget_dot_on else R.drawable.widget_dot)
            v.setTextColor(id, ctx.getColor(if (on) R.color.widget_on_primary else R.color.widget_ink2))
            v.setOnClickPendingIntent(id, log(ctx, "mood", (i + 1).toString(), 31 + i))
        }
        v.setTextViewText(R.id.last, m?.optString("last") ?: "1 low, 5 great")
        v.setOnClickPendingIntent(R.id.root, open(ctx, "today", 30))
        return v
    }

    private fun today(ctx: Context, s: JSONObject?): RemoteViews {
        val v = RemoteViews(ctx.packageName, R.layout.widget_today)
        val show = values(s)
        v.setTextViewText(R.id.updated, if (show) s!!.optString("updated") else "")
        fun col(vid: Int, bid: Int, key: String, unit: Boolean) {
            val o = if (show) s!!.optJSONObject(key) else null
            val text = o?.optString("value") ?: "–"
            val u = o?.optString("unit").orEmpty()
            v.setTextViewText(vid, if (unit && u.isNotEmpty()) "$text $u" else text)
            if (o != null && o.has("progress")) {
                v.setViewVisibility(bid, View.VISIBLE)
                v.setProgressBar(bid, 100, o.optInt("progress", 0), false)
            } else {
                v.setViewVisibility(bid, View.INVISIBLE)
            }
        }
        col(R.id.w_v, R.id.w_b, "water", false)
        col(R.id.e_v, R.id.e_b, "energy", false)
        col(R.id.s_v, R.id.s_b, "sleep", false)
        col(R.id.a_v, R.id.a_b, "active", false)
        v.setTextViewText(R.id.w_l, if (show) "Water " + (s!!.optJSONObject("water")?.optString("unit") ?: "") else "Water")
        v.setTextViewText(R.id.e_l, if (show) "Energy kcal" else "Energy")
        v.setTextViewText(R.id.a_l, if (show) "Active min" else "Active")
        v.setTextViewText(R.id.foot, if (show) "" else "Numbers are off · tap to open")
        v.setOnClickPendingIntent(R.id.root, open(ctx, "today", 40))
        return v
    }
}

class QuickLogWidget : android.appwidget.AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) =
        Widgets.update(c, m, QuickLogWidget::class.java, ids)
}

class WaterWidget : android.appwidget.AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) =
        Widgets.update(c, m, WaterWidget::class.java, ids)
}

class MoodWidget : android.appwidget.AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) =
        Widgets.update(c, m, MoodWidget::class.java, ids)
}

class TodayWidget : android.appwidget.AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) =
        Widgets.update(c, m, TodayWidget::class.java, ids)
}
