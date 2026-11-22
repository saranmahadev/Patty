package com.patty.app.data

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import kotlinx.coroutines.flow.Flow

@Dao
interface WeightDao {
    @Query("SELECT * FROM weight WHERE deletedAt IS NULL ORDER BY timeMillis")
    fun all(): Flow<List<WeightEntry>>
    @Insert suspend fun insert(e: WeightEntry): Long
    @Query("UPDATE weight SET deletedAt = :now WHERE id = :id") suspend fun softDelete(id: Long, now: Long)
    @Query("SELECT * FROM weight") suspend fun raw(): List<WeightEntry>
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun restore(list: List<WeightEntry>)
}

@Dao
interface WaterDao {
    @Query("SELECT * FROM water WHERE deletedAt IS NULL ORDER BY timeMillis")
    fun all(): Flow<List<WaterEntry>>
    @Insert suspend fun insert(e: WaterEntry): Long
    @Query("UPDATE water SET deletedAt = :now WHERE id = :id") suspend fun softDelete(id: Long, now: Long)
    @Query("SELECT * FROM water") suspend fun raw(): List<WaterEntry>
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun restore(list: List<WaterEntry>)
}

@Dao
interface SleepDao {
    @Query("SELECT * FROM sleep WHERE deletedAt IS NULL ORDER BY wakeMillis")
    fun all(): Flow<List<SleepEntry>>
    @Insert suspend fun insert(e: SleepEntry): Long
    @Query("UPDATE sleep SET deletedAt = :now WHERE id = :id") suspend fun softDelete(id: Long, now: Long)
    @Query("SELECT * FROM sleep") suspend fun raw(): List<SleepEntry>
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun restore(list: List<SleepEntry>)
}

@Dao
interface MoodDao {
    @Query("SELECT * FROM mood WHERE deletedAt IS NULL ORDER BY timeMillis")
    fun all(): Flow<List<MoodEntry>>
    @Insert suspend fun insert(e: MoodEntry): Long
    @Query("UPDATE mood SET deletedAt = :now WHERE id = :id") suspend fun softDelete(id: Long, now: Long)
    @Query("SELECT * FROM mood") suspend fun raw(): List<MoodEntry>
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun restore(list: List<MoodEntry>)
}

@Dao
interface WorkoutDao {
    @Query("SELECT * FROM workout WHERE deletedAt IS NULL ORDER BY timeMillis")
    fun all(): Flow<List<WorkoutEntry>>
    @Insert suspend fun insert(e: WorkoutEntry): Long
    @Query("UPDATE workout SET deletedAt = :now WHERE id = :id") suspend fun softDelete(id: Long, now: Long)
    @Query("SELECT * FROM workout") suspend fun raw(): List<WorkoutEntry>
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun restore(list: List<WorkoutEntry>)
}

@Dao
interface HabitDao {
    @Query("SELECT * FROM habit ORDER BY id") fun habits(): Flow<List<Habit>>
    @Query("SELECT * FROM habit_completion") fun completions(): Flow<List<HabitCompletion>>
    @Insert suspend fun insert(h: Habit): Long
    @Update suspend fun update(h: Habit)
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun setCompletion(c: HabitCompletion)
    @Query("DELETE FROM habit_completion WHERE habitId = :habitId AND epochDay = :day")
    suspend fun clearCompletion(habitId: Long, day: Long)
    @Query("SELECT * FROM habit") suspend fun rawHabits(): List<Habit>
    @Query("SELECT * FROM habit_completion") suspend fun rawCompletions(): List<HabitCompletion>
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun restoreHabits(list: List<Habit>)
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun restoreCompletions(list: List<HabitCompletion>)
}

@Dao
interface GoalDao {
    @Query("SELECT * FROM goal ORDER BY id") fun all(): Flow<List<Goal>>
    @Insert suspend fun insert(g: Goal): Long
    @Update suspend fun update(g: Goal)
    @Query("SELECT * FROM goal") suspend fun raw(): List<Goal>
    @Insert(onConflict = OnConflictStrategy.REPLACE) suspend fun restore(list: List<Goal>)
}
