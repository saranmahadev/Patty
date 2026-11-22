package com.patty.app

import com.patty.app.domain.Calc
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CalcTest {
    @Test fun bmiFromHeightAndWeight() = assertEquals(30.05, Calc.bmi(95.2, 178.0), 0.01)
    @Test fun bmiGuardsZero() = assertEquals(0.0, Calc.bmi(80.0, 0.0), 0.0)

    @Test fun movingAverageUsesAvailableWindow() {
        val r = Calc.movingAverage(listOf(10.0, 20.0, 30.0, 40.0), 3)
        assertEquals(listOf(10.0, 15.0, 20.0, 30.0), r)
    }

    @Test fun sleepDurationAcrossMidnight() {
        val bed = 23 * 60 + 10L; val wake = 24 * 60 + 6 * 60 + 30L
        assertEquals(440, Calc.sleepMinutes(bed * 60_000, wake * 60_000)) // 7h20m
    }

    @Test fun weightGoalProgressMatchesDesign() {
        // 114 kg start, 95 now, 80 target: 19 of 34 kg
        assertEquals(55, Calc.percent(Calc.targetProgress(114.0, 95.0, 80.0)))
    }
    @Test fun targetProgressClamps() {
        assertEquals(0.0, Calc.targetProgress(114.0, 120.0, 80.0), 0.0)
        assertEquals(1.0, Calc.targetProgress(114.0, 70.0, 80.0), 0.0)
        assertEquals(0.5, Calc.targetProgress(60.0, 70.0, 80.0), 0.0)
    }
    @Test fun quantityProgress() = assertEquals(72, Calc.percent(Calc.quantityProgress(1800.0, 2500.0)))

    @Test fun pace() {
        assertEquals(10.9375, Calc.paceMinPerKm(35, 3.2)!!, 1e-6)
        assertNull(Calc.paceMinPerKm(35, null))
        assertNull(Calc.paceMinPerKm(35, 0.0))
    }
    @Test fun strengthVolume() = assertEquals(60 * 10 + 65 * 8 + 70 * 8.0, Calc.volume(listOf(60.0 to 10, 65.0 to 8, 70.0 to 8)), 0.0)

    @Test fun bedtimeSpreadHandlesMidnight() {
        // 23:30 and 00:30 are one hour apart: stddev 30 min
        assertEquals(30.0, Calc.bedtimeSpreadMinutes(listOf(23 * 60 + 30, 30)), 1e-6)
    }

    @Test fun recipePerServing() {
        val a = Calc.Nutrition(kcal = 495.0, protein = 93.0)
        val b = Calc.Nutrition(kcal = 403.0, protein = 8.4, carbs = 87.0)
        val per = Calc.recipePerServing(listOf(a, b), 2)
        assertEquals(449.0, per.kcal, 1e-9)
        assertEquals(50.7, per.protein, 1e-9)
        assertEquals(43.5, per.carbs, 1e-9)
    }
    @Test fun scaleFromPer100g() = assertEquals(105.0, Calc.scaleFromPer100g(Calc.Nutrition(kcal = 89.0), 118.0).kcal, 0.5)

    @Test fun streakIgnoresSkipsAndTodayGrace() {
        val today = 100L
        val done = setOf(94L, 95L, 96L, 98L, 99L)  // 97 skipped, today not done yet
        val s = Calc.streak(done, setOf(97L), today)
        assertEquals(5, s.current)   // 94,95,96,(97 skipped),98,99: five completed days
    }
    @Test fun missedDayResetsCurrentButKeepsLongest() {
        val s = Calc.streak(setOf(1L, 2L, 3L, 4L, 5L, 6L, 10L, 11L), emptySet(), 11L)
        assertEquals(2, s.current)
        assertEquals(6, s.longest)
        assertEquals(8, s.total)
    }
    @Test fun streakEmpty() = assertEquals(Calc.Streak(0, 0, 0), Calc.streak(emptySet(), emptySet(), 50L))
    @Test fun completionRate() = assertEquals(0.5, Calc.completionRate(setOf(100L, 98L, 96L), 100L, 6), 1e-9)

    @Test fun correlation() {
        assertEquals(1.0, Calc.correlation(listOf(1.0, 2.0, 3.0), listOf(2.0, 4.0, 6.0))!!, 1e-9)
        assertNull(Calc.correlation(listOf(1.0, 2.0), listOf(1.0, 2.0)))
        assertNull(Calc.correlation(listOf(1.0, 1.0, 1.0), listOf(1.0, 2.0, 3.0)))
        assertNotNull(Calc.correlation(listOf(1.0, 2.0, 3.0), listOf(3.0, 1.0, 2.0)))
    }
    @Test fun signedFormatting() {
        assertEquals("−1.8", Calc.signed(-1.8))
        assertEquals("+0.4", Calc.signed(0.4))
        assertTrue(Calc.signed(0.0).startsWith("0"))
    }
}
