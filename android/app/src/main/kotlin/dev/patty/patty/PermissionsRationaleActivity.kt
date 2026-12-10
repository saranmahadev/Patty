package dev.patty.patty

import android.app.Activity
import android.os.Bundle
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** Health Connect shows this before its permission dialog and from its own settings. */
class PermissionsRationaleActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val pad = (24 * resources.displayMetrics.density).toInt()
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad, pad, pad, pad)
        }
        column.addView(TextView(this).apply {
            text = "How Patty uses Health Connect"
            textSize = 22f
        })
        column.addView(TextView(this).apply {
            text = "Patty keeps your health records on this phone. It has no account, " +
                "no server and no internet permission.\n\n" +
                "If you switch it on, Patty can send your weight, body fat, water, sleep, " +
                "workouts and food to Health Connect, and bring the same kinds of records " +
                "from other apps in. Records from other apps wait for you to accept or " +
                "skip them, and you choose what happens when two records look alike.\n\n" +
                "Each type is off until you switch it on, and you can disconnect at any time. " +
                "Patty does not share this data with anyone, and mood is never sent."
            textSize = 16f
            setPadding(0, pad / 2, 0, pad)
        })
        column.addView(Button(this).apply {
            text = "Close"
            gravity = Gravity.CENTER
            setOnClickListener { finish() }
        })
        setContentView(ScrollView(this).apply { addView(column) })
    }
}
