package dev.patty.patty

import android.content.Context
import androidx.activity.result.ActivityResultLauncher
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.aggregate.AggregateMetric
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.BodyFatRecord
import androidx.health.connect.client.records.DistanceRecord
import androidx.health.connect.client.records.ExerciseSessionRecord
import androidx.health.connect.client.records.HydrationRecord
import androidx.health.connect.client.records.MealType
import androidx.health.connect.client.records.NutritionRecord
import androidx.health.connect.client.records.Record
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.records.WeightRecord
import androidx.health.connect.client.records.metadata.DataOrigin
import androidx.health.connect.client.records.metadata.Metadata
import androidx.health.connect.client.request.AggregateRequest
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import androidx.health.connect.client.units.Energy
import androidx.health.connect.client.units.Length
import androidx.health.connect.client.units.Mass
import androidx.health.connect.client.units.Percentage
import androidx.health.connect.client.units.Volume
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import java.time.Instant
import java.time.ZoneId
import java.time.ZoneOffset
import kotlin.reflect.KClass

/**
 * The only code that talks to Health Connect. Records cross the channel as
 * plain maps (see hc_models.dart). Nothing here uses the network.
 */
class HealthConnectChannel(
    private val context: Context,
    private val requestPermissions: () -> ActivityResultLauncher<Set<String>>,
) : MethodChannel.MethodCallHandler {
    private val scope = CoroutineScope(Dispatchers.Main)
    private var pending: MethodChannel.Result? = null
    private var pendingWanted: Set<String> = emptySet()

    private val client: HealthConnectClient by lazy { HealthConnectClient.getOrCreate(context) }

    private val classes: Map<String, List<KClass<out Record>>> = mapOf(
        "weight" to listOf(WeightRecord::class, BodyFatRecord::class),
        "water" to listOf(HydrationRecord::class),
        "sleep" to listOf(SleepSessionRecord::class),
        "workout" to listOf(ExerciseSessionRecord::class, DistanceRecord::class),
        "food" to listOf(NutritionRecord::class),
    )

    /** Called by the activity when the permission dialog closes. */
    fun onPermissionResult(granted: Set<String>) {
        pending?.success(granted.containsAll(pendingWanted))
        pending = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "availability" -> result.success(
                when (HealthConnectClient.getSdkStatus(context)) {
                    HealthConnectClient.SDK_AVAILABLE -> "available"
                    HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED -> "notInstalled"
                    else -> "unsupported"
                },
            )
            "requestPermissions" -> scope.launch {
                try {
                    val wanted = permissionsFor(call)
                    val granted = client.permissionController.getGrantedPermissions()
                    if (granted.containsAll(wanted)) {
                        result.success(true)
                    } else {
                        pending = result
                        pendingWanted = wanted
                        requestPermissions().launch(wanted)
                    }
                } catch (e: Exception) {
                    result.error("health", e.message, null)
                }
            }
            "read" -> scope.launch {
                try {
                    result.success(read(call))
                } catch (e: Exception) {
                    result.error("health", e.message, null)
                }
            }
            "write" -> scope.launch {
                try {
                    write(call.argument<List<Map<String, Any?>>>("records") ?: emptyList())
                    result.success(null)
                } catch (e: Exception) {
                    result.error("health", e.message, null)
                }
            }
            "delete" -> scope.launch {
                try {
                    delete(call.argument<String>("type")!!, call.argument<List<String>>("ids")!!)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("health", e.message, null)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun permissionsFor(call: MethodCall): Set<String> {
        val out = mutableSetOf<String>()
        for (t in call.argument<List<String>>("read") ?: emptyList()) {
            classes[t]?.forEach { out += HealthPermission.getReadPermission(it) }
        }
        for (t in call.argument<List<String>>("write") ?: emptyList()) {
            classes[t]?.forEach { out += HealthPermission.getWritePermission(it) }
        }
        return out
    }

    // ---- reading ------------------------------------------------------------

    private suspend fun <T : Record> all(type: KClass<T>, from: Instant, to: Instant): List<T> {
        val out = mutableListOf<T>()
        var token: String? = null
        do {
            val r = client.readRecords(
                ReadRecordsRequest(type, TimeRangeFilter.between(from, to), pageToken = token),
            )
            out += r.records
            token = r.pageToken
        } while (token != null)
        return out
    }

    private fun label(pkg: String): String = try {
        val pm = context.packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    } catch (e: Exception) {
        pkg
    }

    private fun base(type: String, r: Record, start: Instant, end: Instant): MutableMap<String, Any?> {
        val pkg = r.metadata.dataOrigin.packageName
        return mutableMapOf(
            "type" to type,
            "id" to r.metadata.id,
            "origin" to pkg,
            "originName" to label(pkg),
            "startMs" to start.toEpochMilli(),
            "endMs" to end.toEpochMilli(),
            "version" to r.metadata.clientRecordVersion,
        )
    }

    private suspend fun read(call: MethodCall): List<Map<String, Any?>> {
        val type = call.argument<String>("type")!!
        val from = Instant.ofEpochMilli(call.argument<Number>("fromMs")!!.toLong())
        val to = Instant.ofEpochMilli(call.argument<Number>("toMs")!!.toLong())
        return when (type) {
            "weight" -> {
                val fats = all(BodyFatRecord::class, from, to)
                all(WeightRecord::class, from, to).map { w ->
                    val m = base("weight", w, w.time, w.time)
                    m["kg"] = w.weight.inKilograms
                    // A body-fat reading within ten minutes belongs to the weigh-in.
                    val fat = fats.firstOrNull {
                        it.metadata.dataOrigin == w.metadata.dataOrigin &&
                            Math.abs(it.time.toEpochMilli() - w.time.toEpochMilli()) <= 600_000
                    }
                    m["bodyFatPct"] = fat?.percentage?.value
                    m
                }
            }
            "water" -> all(HydrationRecord::class, from, to).map {
                base("water", it, it.startTime, it.endTime).also { m ->
                    m["ml"] = it.volume.inMilliliters.toInt()
                }
            }
            "sleep" -> all(SleepSessionRecord::class, from, to).map {
                base("sleep", it, it.startTime, it.endTime)
            }
            "workout" -> all(ExerciseSessionRecord::class, from, to).map {
                val m = base("workout", it, it.startTime, it.endTime)
                m["kind"] = kindOf(it.exerciseType)
                m["name"] = it.title
                val agg = client.aggregate(
                    AggregateRequest(
                        metrics = setOf<AggregateMetric<Length>>(DistanceRecord.DISTANCE_TOTAL),
                        timeRangeFilter = TimeRangeFilter.between(it.startTime, it.endTime),
                        dataOriginFilter = setOf(it.metadata.dataOrigin),
                    ),
                )
                m["distanceKm"] = agg[DistanceRecord.DISTANCE_TOTAL]?.inKilometers
                m
            }
            "food" -> all(NutritionRecord::class, from, to).map {
                val m = base("food", it, it.startTime, it.endTime)
                m["name"] = it.name
                m["meal"] = when (it.mealType) {
                    MealType.MEAL_TYPE_BREAKFAST -> "breakfast"
                    MealType.MEAL_TYPE_LUNCH -> "lunch"
                    MealType.MEAL_TYPE_DINNER -> "dinner"
                    else -> "snack"
                }
                m["nutrition"] = mapOf(
                    "kcal" to (it.energy?.inKilocalories ?: 0.0),
                    "protein" to (it.protein?.inGrams ?: 0.0),
                    "carbs" to (it.totalCarbohydrate?.inGrams ?: 0.0),
                    "fat" to (it.totalFat?.inGrams ?: 0.0),
                    "fiber" to (it.dietaryFiber?.inGrams ?: 0.0),
                )
                m
            }
            else -> emptyList()
        }
    }

    private fun kindOf(t: Int): String = when (t) {
        ExerciseSessionRecord.EXERCISE_TYPE_WALKING -> "walking"
        ExerciseSessionRecord.EXERCISE_TYPE_RUNNING,
        ExerciseSessionRecord.EXERCISE_TYPE_RUNNING_TREADMILL -> "running"
        ExerciseSessionRecord.EXERCISE_TYPE_BIKING,
        ExerciseSessionRecord.EXERCISE_TYPE_BIKING_STATIONARY -> "cycling"
        ExerciseSessionRecord.EXERCISE_TYPE_SWIMMING_OPEN_WATER,
        ExerciseSessionRecord.EXERCISE_TYPE_SWIMMING_POOL -> "swimming"
        ExerciseSessionRecord.EXERCISE_TYPE_YOGA -> "yoga"
        ExerciseSessionRecord.EXERCISE_TYPE_STRETCHING -> "stretching"
        ExerciseSessionRecord.EXERCISE_TYPE_STRENGTH_TRAINING,
        ExerciseSessionRecord.EXERCISE_TYPE_WEIGHTLIFTING -> "strength"
        else -> "other"
    }

    private fun typeOfKind(k: String?): Int = when (k) {
        "walking" -> ExerciseSessionRecord.EXERCISE_TYPE_WALKING
        "running" -> ExerciseSessionRecord.EXERCISE_TYPE_RUNNING
        "cycling" -> ExerciseSessionRecord.EXERCISE_TYPE_BIKING
        "swimming" -> ExerciseSessionRecord.EXERCISE_TYPE_SWIMMING_POOL
        "yoga" -> ExerciseSessionRecord.EXERCISE_TYPE_YOGA
        "stretching" -> ExerciseSessionRecord.EXERCISE_TYPE_STRETCHING
        "strength" -> ExerciseSessionRecord.EXERCISE_TYPE_STRENGTH_TRAINING
        else -> ExerciseSessionRecord.EXERCISE_TYPE_OTHER_WORKOUT
    }

    // ---- writing ------------------------------------------------------------

    private fun meta(id: String, version: Long) =
        Metadata.manualEntry(clientRecordId = id, clientRecordVersion = version)

    private fun offset(at: Instant): ZoneOffset = ZoneId.systemDefault().rules.getOffset(at)

    private suspend fun write(records: List<Map<String, Any?>>) {
        val out = mutableListOf<Record>()
        for (m in records) {
            val id = m["id"] as String
            val v = (m["version"] as Number).toLong()
            val start = Instant.ofEpochMilli((m["startMs"] as Number).toLong())
            val end = Instant.ofEpochMilli((m["endMs"] as Number).toLong())
            val so = offset(start)
            val eo = offset(end)
            when (m["type"]) {
                "weight" -> {
                    out += WeightRecord(
                        time = start,
                        zoneOffset = so,
                        weight = Mass.kilograms((m["kg"] as Number).toDouble()),
                        metadata = meta(id, v),
                    )
                    (m["bodyFatPct"] as? Number)?.let {
                        out += BodyFatRecord(
                            time = start,
                            zoneOffset = so,
                            percentage = Percentage(it.toDouble()),
                            metadata = meta("$id:bf", v),
                        )
                    }
                }
                "water" -> out += HydrationRecord(
                    startTime = start, startZoneOffset = so,
                    endTime = end, endZoneOffset = eo,
                    volume = Volume.milliliters((m["ml"] as Number).toDouble()),
                    metadata = meta(id, v),
                )
                "sleep" -> out += SleepSessionRecord(
                    startTime = start, startZoneOffset = so,
                    endTime = end, endZoneOffset = eo,
                    metadata = meta(id, v),
                )
                "workout" -> {
                    out += ExerciseSessionRecord(
                        startTime = start, startZoneOffset = so,
                        endTime = end, endZoneOffset = eo,
                        exerciseType = typeOfKind(m["kind"] as? String),
                        title = m["name"] as? String,
                        metadata = meta(id, v),
                    )
                    (m["distanceKm"] as? Number)?.let {
                        out += DistanceRecord(
                            startTime = start, startZoneOffset = so,
                            endTime = end, endZoneOffset = eo,
                            distance = Length.kilometers(it.toDouble()),
                            metadata = meta("$id:d", v),
                        )
                    }
                }
                "food" -> {
                    @Suppress("UNCHECKED_CAST")
                    val n = (m["nutrition"] as? Map<String, Any?>) ?: emptyMap()
                    fun g(k: String) = (n[k] as? Number)?.toDouble() ?: 0.0
                    out += NutritionRecord(
                        startTime = start, startZoneOffset = so,
                        endTime = end, endZoneOffset = eo,
                        name = m["name"] as? String,
                        mealType = when (m["meal"]) {
                            "breakfast" -> MealType.MEAL_TYPE_BREAKFAST
                            "lunch" -> MealType.MEAL_TYPE_LUNCH
                            "dinner" -> MealType.MEAL_TYPE_DINNER
                            else -> MealType.MEAL_TYPE_SNACK
                        },
                        energy = Energy.kilocalories(g("kcal")),
                        protein = Mass.grams(g("protein")),
                        totalCarbohydrate = Mass.grams(g("carbs")),
                        totalFat = Mass.grams(g("fat")),
                        dietaryFiber = Mass.grams(g("fiber")),
                        metadata = meta(id, v),
                    )
                }
            }
        }
        if (out.isNotEmpty()) client.insertRecords(out)
    }

    private suspend fun delete(type: String, ids: List<String>) {
        if (ids.isEmpty()) return
        when (type) {
            "weight" -> {
                client.deleteRecords(WeightRecord::class, emptyList(), ids)
                client.deleteRecords(BodyFatRecord::class, emptyList(), ids.map { "$it:bf" })
            }
            "water" -> client.deleteRecords(HydrationRecord::class, emptyList(), ids)
            "sleep" -> client.deleteRecords(SleepSessionRecord::class, emptyList(), ids)
            "workout" -> {
                client.deleteRecords(ExerciseSessionRecord::class, emptyList(), ids)
                client.deleteRecords(DistanceRecord::class, emptyList(), ids.map { "$it:d" })
            }
            "food" -> client.deleteRecords(NutritionRecord::class, emptyList(), ids)
        }
    }
}
