package com.patty.app.data

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase

@Database(
    entities = [
        WeightEntry::class, WaterEntry::class, SleepEntry::class, MoodEntry::class,
        WorkoutEntry::class, Habit::class, HabitCompletion::class, Goal::class,
    ],
    version = 1,
    exportSchema = true,
)
abstract class PattyDatabase : RoomDatabase() {
    abstract fun weight(): WeightDao
    abstract fun water(): WaterDao
    abstract fun sleep(): SleepDao
    abstract fun mood(): MoodDao
    abstract fun workout(): WorkoutDao
    abstract fun habit(): HabitDao
    abstract fun goal(): GoalDao

    companion object {
        const val SCHEMA_VERSION = 1
        fun create(context: Context): PattyDatabase =
            Room.databaseBuilder(context, PattyDatabase::class.java, "patty.db")
                // Real migrations are added here as the schema evolves. Never destructive.
                .build()
    }
}
