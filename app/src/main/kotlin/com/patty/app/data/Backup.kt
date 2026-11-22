package com.patty.app.data

import androidx.room.withTransaction
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.security.MessageDigest

@Serializable
data class BackupData(
    val weight: List<WeightEntry> = emptyList(),
    val water: List<WaterEntry> = emptyList(),
    val sleep: List<SleepEntry> = emptyList(),
    val mood: List<MoodEntry> = emptyList(),
    val workout: List<WorkoutEntry> = emptyList(),
    val habits: List<Habit> = emptyList(),
    val habitCompletions: List<HabitCompletion> = emptyList(),
    val goals: List<Goal> = emptyList(),
)

@Serializable
data class BackupFile(
    val app: String = "patty",
    val schemaVersion: Int,
    val createdAtMillis: Long,
    /** SHA-256 of the canonical JSON of [data]. */
    val checksum: String,
    val data: BackupData,
)

sealed interface ImportResult {
    data class Ok(val records: Int) : ImportResult
    data class Failed(val reason: String) : ImportResult
}

object Backup {
    private val json = Json { prettyPrint = true; ignoreUnknownKeys = true; encodeDefaults = true }
    private val canonical = Json { encodeDefaults = true }

    fun sha256(data: BackupData): String =
        MessageDigest.getInstance("SHA-256")
            .digest(canonical.encodeToString(data).toByteArray())
            .joinToString("") { "%02x".format(it) }

    suspend fun export(db: PattyDatabase, now: Long): String {
        val data = BackupData(
            db.weight().raw(), db.water().raw(), db.sleep().raw(), db.mood().raw(), db.workout().raw(),
            db.habit().rawHabits(), db.habit().rawCompletions(), db.goal().raw(),
        )
        return json.encodeToString(BackupFile(schemaVersion = PattyDatabase.SCHEMA_VERSION, createdAtMillis = now, checksum = sha256(data), data = data))
    }

    /** Verifies schema and checksum before touching the database, then replaces data atomically. */
    suspend fun import(db: PattyDatabase, text: String): ImportResult {
        val file = try { json.decodeFromString<BackupFile>(text) } catch (e: Exception) {
            return ImportResult.Failed("This file is not a Patty backup.")
        }
        if (file.app != "patty") return ImportResult.Failed("This file is not a Patty backup.")
        if (file.schemaVersion > PattyDatabase.SCHEMA_VERSION)
            return ImportResult.Failed("This backup was made by a newer version of Patty. Update the app and try again.")
        if (sha256(file.data) != file.checksum)
            return ImportResult.Failed("The backup is damaged. Its checksum does not match, so nothing was imported.")
        val d = file.data
        db.withTransaction {
            db.clearAllTables()
            db.weight().restore(d.weight); db.water().restore(d.water); db.sleep().restore(d.sleep)
            db.mood().restore(d.mood); db.workout().restore(d.workout)
            db.habit().restoreHabits(d.habits); db.habit().restoreCompletions(d.habitCompletions)
            db.goal().restore(d.goals)
        }
        return ImportResult.Ok(d.weight.size + d.water.size + d.sleep.size + d.mood.size + d.workout.size + d.habits.size + d.goals.size)
    }
}
