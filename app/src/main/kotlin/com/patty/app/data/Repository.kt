package com.patty.app.data

import androidx.room.withTransaction
import kotlinx.coroutines.flow.Flow

class HealthRepository(val db: PattyDatabase) {
    val weights: Flow<List<WeightEntry>> = db.weight().all()
    val water: Flow<List<WaterEntry>> = db.water().all()
    val sleeps: Flow<List<SleepEntry>> = db.sleep().all()
    val moods: Flow<List<MoodEntry>> = db.mood().all()
    val workouts: Flow<List<WorkoutEntry>> = db.workout().all()
    val habits: Flow<List<Habit>> = db.habit().habits()
    val completions: Flow<List<HabitCompletion>> = db.habit().completions()
    val goals: Flow<List<Goal>> = db.goal().all()

    suspend fun add(e: WeightEntry) = db.weight().insert(e)
    suspend fun add(e: WaterEntry) = db.water().insert(e)
    suspend fun add(e: SleepEntry) = db.sleep().insert(e)
    suspend fun add(e: MoodEntry) = db.mood().insert(e)
    suspend fun add(e: WorkoutEntry) = db.workout().insert(e)
    suspend fun add(h: Habit) = db.habit().insert(h)
    suspend fun add(g: Goal) = db.goal().insert(g)

    suspend fun deleteWeight(id: Long, now: Long) = db.weight().softDelete(id, now)
    suspend fun deleteWater(id: Long, now: Long) = db.water().softDelete(id, now)
    suspend fun deleteSleep(id: Long, now: Long) = db.sleep().softDelete(id, now)
    suspend fun deleteMood(id: Long, now: Long) = db.mood().softDelete(id, now)
    suspend fun deleteWorkout(id: Long, now: Long) = db.workout().softDelete(id, now)

    suspend fun update(h: Habit) = db.habit().update(h)
    suspend fun update(g: Goal) = db.goal().update(g)
    suspend fun setHabitDay(habitId: Long, day: Long, state: HabitState) {
        when (state) {
            HabitState.NONE -> db.habit().clearCompletion(habitId, day)
            HabitState.DONE -> db.habit().setCompletion(HabitCompletion(habitId = habitId, epochDay = day))
            HabitState.SKIPPED -> db.habit().setCompletion(HabitCompletion(habitId = habitId, epochDay = day, skipped = true))
        }
    }

    suspend fun deleteEverything() = db.withTransaction { db.clearAllTables() }
}

enum class HabitState { NONE, DONE, SKIPPED }
