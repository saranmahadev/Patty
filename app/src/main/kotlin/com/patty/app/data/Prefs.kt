package com.patty.app.data

import android.content.Context
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow

/** Small device-local settings. Units are stored explicitly next to the value. */
class Prefs(context: Context) {
    private val sp = context.getSharedPreferences("patty", Context.MODE_PRIVATE)

    data class Settings(val heightCm: Double, val waterTargetMl: Int, val sleepTargetMin: Int)

    private val _settings = MutableStateFlow(read())
    val settings: StateFlow<Settings> = _settings

    private fun read() = Settings(
        heightCm = sp.getFloat("heightCm", 178f).toDouble(),
        waterTargetMl = sp.getInt("waterTargetMl", 2500),
        sleepTargetMin = sp.getInt("sleepTargetMin", 480),
    )

    fun update(s: Settings) {
        sp.edit().putFloat("heightCm", s.heightCm.toFloat()).putInt("waterTargetMl", s.waterTargetMl)
            .putInt("sleepTargetMin", s.sleepTargetMin).apply()
        _settings.value = s
    }

    fun clear() { sp.edit().clear().apply(); _settings.value = read() }
}
