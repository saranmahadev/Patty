package com.patty.app.domain

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/** Pure, deterministic calculations. No Android, no clock, no I/O. */
object Calc {

    fun bmi(kg: Double, heightCm: Double): Double {
        if (kg <= 0 || heightCm <= 0) return 0.0
        val m = heightCm / 100.0
        return kg / (m * m)
    }

    /** Trailing moving average. Early points average what is available. */
    fun movingAverage(values: List<Double>, window: Int): List<Double> {
        require(window >= 1)
        return values.indices.map { i ->
            val from = max(0, i - window + 1)
            values.subList(from, i + 1).average()
        }
    }

    fun sleepMinutes(bedMillis: Long, wakeMillis: Long): Int =
        max(0L, (wakeMillis - bedMillis) / 60_000L).toInt()

    /** Progress 0..1 for a target that may be below or above the start value. */
    fun targetProgress(start: Double, current: Double, target: Double): Double {
        val span = target - start
        if (span == 0.0) return if (current == target) 1.0 else 0.0
        return ((current - start) / span).coerceIn(0.0, 1.0)
    }

    /** Progress 0..1 of a quantity against a per-period target. */
    fun quantityProgress(value: Double, target: Double): Double =
        if (target <= 0) 0.0 else (value / target).coerceIn(0.0, 1.0)

    /** Minutes per km, or null when not computable. */
    fun paceMinPerKm(minutes: Int, km: Double?): Double? =
        if (km == null || km <= 0.0 || minutes <= 0) null else minutes / km

    /** Weight x reps summed over sets. */
    fun volume(sets: List<Pair<Double, Int>>): Double = sets.sumOf { (kg, reps) -> kg * reps }

    /** Population standard deviation, in the units of the input. */
    fun stdDev(values: List<Double>): Double {
        if (values.size < 2) return 0.0
        val mean = values.average()
        return sqrt(values.sumOf { (it - mean) * (it - mean) } / values.size)
    }

    /**
     * Bedtime spread in minutes. Times are minutes since midnight, shifted so that
     * 23:30 and 00:30 are one hour apart rather than 23 hours.
     */
    fun bedtimeSpreadMinutes(bedMinutesOfDay: List<Int>): Double =
        stdDev(bedMinutesOfDay.map { if (it < 12 * 60) (it + 24 * 60).toDouble() else it.toDouble() })

    data class Nutrition(
        val kcal: Double = 0.0, val protein: Double = 0.0, val carbs: Double = 0.0,
        val fat: Double = 0.0, val fiber: Double = 0.0,
    ) {
        operator fun plus(o: Nutrition) = Nutrition(kcal + o.kcal, protein + o.protein, carbs + o.carbs, fat + o.fat, fiber + o.fiber)
        fun times(f: Double) = Nutrition(kcal * f, protein * f, carbs * f, fat * f, fiber * f)
    }

    /** Nutrition of [grams] of a food described per 100 g. */
    fun scaleFromPer100g(per100: Nutrition, grams: Double) = per100.times(grams / 100.0)

    fun recipePerServing(ingredients: List<Nutrition>, servings: Int): Nutrition {
        require(servings >= 1)
        return ingredients.fold(Nutrition()) { a, b -> a + b }.times(1.0 / servings)
    }

    data class Streak(val current: Int, val longest: Int, val total: Int)

    /**
     * Streaks over a set of completed days. A skipped day neither extends nor breaks a
     * streak. Today does not break the current streak until the day has passed.
     */
    fun streak(done: Set<Long>, skipped: Set<Long>, today: Long): Streak {
        if (done.isEmpty()) return Streak(0, 0, 0)
        var longest = 0
        var run = 0
        var day = done.min()
        while (day <= today) {
            when {
                day in done -> { run++; longest = max(longest, run) }
                day in skipped -> Unit
                day == today -> Unit
                else -> run = 0
            }
            day++
        }
        var current = 0
        day = if (today in done || today in skipped) today else today - 1
        while (true) {
            when {
                day in done -> current++
                day in skipped -> Unit
                else -> break
            }
            day--
            if (current + (today - day) > 100_000) break
        }
        return Streak(current, longest, done.size)
    }

    /** Share of the last [days] days (ending today) that are in [done]. */
    fun completionRate(done: Set<Long>, today: Long, days: Int): Double =
        (0 until days).count { (today - it) in done } / days.toDouble()

    /** Pearson correlation, null if fewer than 3 pairs or no variance. */
    fun correlation(xs: List<Double>, ys: List<Double>): Double? {
        require(xs.size == ys.size)
        if (xs.size < 3) return null
        val mx = xs.average(); val my = ys.average()
        var sxy = 0.0; var sxx = 0.0; var syy = 0.0
        for (i in xs.indices) {
            sxy += (xs[i] - mx) * (ys[i] - my); sxx += (xs[i] - mx) * (xs[i] - mx); syy += (ys[i] - my) * (ys[i] - my)
        }
        if (sxx == 0.0 || syy == 0.0) return null
        return sxy / sqrt(sxx * syy)
    }

    /** Whole-number percent for display. */
    fun percent(fraction: Double): Int = (min(1.0, max(0.0, fraction)) * 100).toInt()

    fun signed(v: Double, decimals: Int = 1): String {
        val s = "%.${decimals}f".format(abs(v))
        return when { v > 0.0 && abs(v) >= 0.05 -> "+$s"; v < 0.0 && abs(v) >= 0.05 -> "−$s"; else -> s }
    }
}
