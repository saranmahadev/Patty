package com.patty.app.data

import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey
import kotlinx.serialization.Serializable

/**
 * Every record keeps its original measurement, the local calendar day it belongs to
 * (epochDay) and the exact instant. Derived values are never stored.
 * deletedAt != null means soft-deleted (recoverable until purged).
 */
@Serializable
@Entity(tableName = "weight", indices = [Index("epochDay")])
data class WeightEntry(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val epochDay: Long,
    val timeMillis: Long,
    val kg: Double,
    val note: String? = null,
    val deletedAt: Long? = null,
)

@Serializable
@Entity(tableName = "water", indices = [Index("epochDay")])
data class WaterEntry(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val epochDay: Long,
    val timeMillis: Long,
    val ml: Int,
    val deletedAt: Long? = null,
)

/** epochDay is the day the person woke up. */
@Serializable
@Entity(tableName = "sleep", indices = [Index("epochDay")])
data class SleepEntry(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val epochDay: Long,
    val bedMillis: Long,
    val wakeMillis: Long,
    val quality: Int,
    val note: String? = null,
    val deletedAt: Long? = null,
)

@Serializable
@Entity(tableName = "mood", indices = [Index("epochDay")])
data class MoodEntry(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val epochDay: Long,
    val timeMillis: Long,
    val mood: Int,
    val energy: Int? = null,
    val stress: Int? = null,
    val note: String? = null,
    val deletedAt: Long? = null,
)

@Serializable
@Entity(tableName = "workout", indices = [Index("epochDay")])
data class WorkoutEntry(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val epochDay: Long,
    val timeMillis: Long,
    val type: String,
    val minutes: Int,
    val distanceKm: Double? = null,
    val note: String? = null,
    val deletedAt: Long? = null,
)

@Serializable
@Entity(tableName = "habit")
data class Habit(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val name: String,
    val category: String,
    /** 7 means every day, otherwise the number of days per week. */
    val perWeek: Int = 7,
    val startEpochDay: Long,
    val archived: Boolean = false,
)

@Serializable
@Entity(tableName = "habit_completion", indices = [Index(value = ["habitId", "epochDay"], unique = true)])
data class HabitCompletion(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val habitId: Long,
    val epochDay: Long,
    val skipped: Boolean = false,
)

@Serializable
@Entity(tableName = "goal")
data class Goal(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val name: String,
    val category: String,   // WEIGHT, WATER, SLEEP, WORKOUT, MOOD
    val type: String,       // TARGET, DAILY, WEEKLY, CONSISTENCY
    val target: Double,
    val unit: String,
    val startEpochDay: Long,
    val targetEpochDay: Long? = null,
    /** Baseline captured when the goal was created, so progress survives later edits. */
    val startValue: Double? = null,
    val status: String = "ACTIVE", // ACTIVE, PAUSED, COMPLETED
)
