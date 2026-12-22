package com.gymmane.app

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.health.connect.AggregateRecordsGroupedByPeriodResponse
import android.health.connect.AggregateRecordsRequest
import android.health.connect.AggregateRecordsResponse
import android.health.connect.HealthConnectException
import android.health.connect.HealthConnectManager
import android.health.connect.HealthPermissions
import android.health.connect.InsertRecordsResponse
import android.health.connect.RecordIdFilter
import android.health.connect.LocalTimeRangeFilter
import android.health.connect.ReadRecordsRequestUsingFilters
import android.health.connect.ReadRecordsResponse
import android.health.connect.TimeInstantRangeFilter
import android.health.connect.changelog.ChangeLogTokenRequest
import android.health.connect.changelog.ChangeLogTokenResponse
import android.health.connect.changelog.ChangeLogsRequest
import android.health.connect.changelog.ChangeLogsResponse
import android.health.connect.datatypes.ActiveCaloriesBurnedRecord
import android.health.connect.datatypes.AggregationType
import android.health.connect.datatypes.BloodPressureRecord
import android.health.connect.datatypes.BodyTemperatureRecord
import android.health.connect.datatypes.DataOrigin
import android.health.connect.datatypes.DistanceRecord
import android.health.connect.datatypes.ElevationGainedRecord
import android.health.connect.datatypes.ExerciseSegment
import android.health.connect.datatypes.ExerciseSegmentType
import android.health.connect.datatypes.ExerciseSessionRecord
import android.health.connect.datatypes.ExerciseSessionType
import android.health.connect.datatypes.FloorsClimbedRecord
import android.health.connect.datatypes.HeartRateRecord
import android.health.connect.datatypes.HeartRateVariabilityRmssdRecord
import android.health.connect.datatypes.InstantRecord
import android.health.connect.datatypes.IntervalRecord
import android.health.connect.datatypes.MealType
import android.health.connect.datatypes.Metadata
import android.health.connect.datatypes.NutritionRecord
import android.health.connect.datatypes.OxygenSaturationRecord
import android.health.connect.datatypes.Record
import android.health.connect.datatypes.RespiratoryRateRecord
import android.health.connect.datatypes.RestingHeartRateRecord
import android.health.connect.datatypes.SleepSessionRecord
import android.health.connect.datatypes.StepsRecord
import android.health.connect.datatypes.WeightRecord
import android.health.connect.datatypes.units.Energy
import android.health.connect.datatypes.units.Mass
import android.os.Build
import android.os.OutcomeReceiver
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.MethodChannel
import java.time.Instant
import java.time.LocalDateTime
import java.time.Period
import java.time.ZoneId
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

object HealthBridge {
    const val CHANNEL = "gymmane/health"
    private const val REQUEST_CODE = 4271
    private var pending: MethodChannel.Result? = null
    var channel: MethodChannel? = null

    private val supported get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE

    private const val MAX_ROWS = 20000

    private val bandApps = listOf(
        "com.xiaomi.wearable",
        "com.mi.health",
        "nodomain.freeyourgadget.gadgetbridge",
        "nodomain.freeyourgadget.gadgetbridge.nightly",
        "com.mc.xiaomi1",
    )

    private val shared = mapOf(
        "steps" to "android.permission.health.WRITE_STEPS",
        "heartRate" to "android.permission.health.WRITE_HEART_RATE",
        "restingHr" to "android.permission.health.WRITE_RESTING_HEART_RATE",
        "hrv" to "android.permission.health.WRITE_HEART_RATE_VARIABILITY",
        "sleep" to "android.permission.health.WRITE_SLEEP",
        "spo2" to "android.permission.health.WRITE_OXYGEN_SATURATION",
        "respiration" to "android.permission.health.WRITE_RESPIRATORY_RATE",
        "activeKcal" to "android.permission.health.WRITE_ACTIVE_CALORIES_BURNED",
        "distance" to "android.permission.health.WRITE_DISTANCE",
    )

    private val metrics = mapOf(
        "restingHr" to "android.permission.health.READ_RESTING_HEART_RATE",
        "restingNow" to "android.permission.health.READ_RESTING_HEART_RATE",
        "heartRate" to "android.permission.health.READ_HEART_RATE",
        "hrv" to "android.permission.health.READ_HEART_RATE_VARIABILITY",
        "spo2" to "android.permission.health.READ_OXYGEN_SATURATION",
        "respiration" to "android.permission.health.READ_RESPIRATORY_RATE",
        "bloodPressure" to "android.permission.health.READ_BLOOD_PRESSURE",
        "temperature" to "android.permission.health.READ_BODY_TEMPERATURE",
        "sleep" to "android.permission.health.READ_SLEEP",
        "sleepStages" to "android.permission.health.READ_SLEEP",
        "distance" to "android.permission.health.READ_DISTANCE",
        "workouts" to "android.permission.health.READ_EXERCISE",
        "floors" to "android.permission.health.READ_FLOORS_CLIMBED",
        "elevation" to "android.permission.health.READ_ELEVATION_GAINED",
        "activeKcal" to "android.permission.health.READ_ACTIVE_CALORIES_BURNED",
        "workoutHr" to "android.permission.health.READ_HEART_RATE",
        "weight" to "android.permission.health.READ_WEIGHT",
        "writeWorkouts" to "android.permission.health.WRITE_EXERCISE",
        "writeNutrition" to "android.permission.health.WRITE_NUTRITION",
        "steps" to "android.permission.health.READ_STEPS",
    )

    private val segmentTypes = mapOf(
        "weightlifting" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_WEIGHTLIFTING,
        "unknown" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_UNKNOWN,
        "deadlift" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_DEADLIFT,
        "hipThrust" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_HIP_THRUST,
        "legPress" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_LEG_PRESS,
        "legCurl" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_LEG_CURL,
        "legExtension" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_LEG_EXTENSION,
        "legRaise" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_LEG_RAISE,
        "lunge" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_LUNGE,
        "burpee" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_BURPEE,
        "squat" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_SQUAT,
        "benchPress" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_BENCH_PRESS,
        "latPullDown" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_LAT_PULL_DOWN,
        "pullUp" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_PULL_UP,
        "singleArmTricepsExtension" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_SINGLE_ARM_TRICEPS_EXTENSION,
        "doubleArmTricepsExtension" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_DOUBLE_ARM_TRICEPS_EXTENSION,
        "dumbbellLateralRaise" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_DUMBBELL_LATERAL_RAISE,
        "lateralRaise" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_LATERAL_RAISE,
        "dumbbellFrontRaise" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_DUMBBELL_FRONT_RAISE,
        "frontRaise" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_FRONT_RAISE,
        "armCurl" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_ARM_CURL,
        "barbellShoulderPress" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_BARBELL_SHOULDER_PRESS,
        "shoulderPress" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_SHOULDER_PRESS,
        "dumbbellRow" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_DUMBBELL_ROW,
        "plank" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_PLANK,
        "crunch" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_CRUNCH,
        "sitUp" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_SIT_UP,
        "kettlebellSwing" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_KETTLEBELL_SWING,
        "backExtension" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_BACK_EXTENSION,
        "mountainClimber" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_MOUNTAIN_CLIMBER,
        "jumpingJack" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_JUMPING_JACK,
        "jumpRope" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_JUMP_ROPE,
        "ballSlam" to ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_BALL_SLAM,
    )

    private val importKinds = listOf(
        ExerciseSessionType.EXERCISE_SESSION_TYPE_RUNNING to "outdoor-run",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_RUNNING_TREADMILL to "running",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_WALKING to "outdoor-walk",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_HIKING to "outdoor-hike",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_BIKING to "outdoor-cycling",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_BIKING_STATIONARY to "cycling",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_ROWING to "rowing",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_ROWING_MACHINE to "rowing",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_ELLIPTICAL to "elliptical",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_STAIR_CLIMBING to "stair-climber",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_STAIR_CLIMBING_MACHINE to "stair-climber",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_SWIMMING_POOL to "swim",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_SWIMMING_OPEN_WATER to "swim",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_ROCK_CLIMBING to "climbing",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_SOCCER to "football",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_BASKETBALL to "basketball",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_VOLLEYBALL to "volleyball",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_TENNIS to "tennis",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_RACQUETBALL to "padel",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_BADMINTON to "badminton",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_SQUASH to "squash",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_TABLE_TENNIS to "table-tennis",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_HANDBALL to "handball",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_RUGBY to "rugby",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_BOXING to "boxing",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_MARTIAL_ARTS to "martial-arts",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_SKIING to "skiing",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_SURFING to "surfing",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_DANCING to "dance",
        ExerciseSessionType.EXERCISE_SESSION_TYPE_GOLF to "golf",
    )

    private val sessionTypes = mapOf(
        "strength" to ExerciseSessionType.EXERCISE_SESSION_TYPE_STRENGTH_TRAINING,
        "running" to ExerciseSessionType.EXERCISE_SESSION_TYPE_RUNNING,
        "treadmill" to ExerciseSessionType.EXERCISE_SESSION_TYPE_RUNNING_TREADMILL,
        "walking" to ExerciseSessionType.EXERCISE_SESSION_TYPE_WALKING,
        "biking" to ExerciseSessionType.EXERCISE_SESSION_TYPE_BIKING,
        "stationaryBike" to ExerciseSessionType.EXERCISE_SESSION_TYPE_BIKING_STATIONARY,
        "rowing" to ExerciseSessionType.EXERCISE_SESSION_TYPE_ROWING_MACHINE,
        "elliptical" to ExerciseSessionType.EXERCISE_SESSION_TYPE_ELLIPTICAL,
        "stairs" to ExerciseSessionType.EXERCISE_SESSION_TYPE_STAIR_CLIMBING_MACHINE,
        "swimming" to ExerciseSessionType.EXERCISE_SESSION_TYPE_SWIMMING_POOL,
        "hiit" to ExerciseSessionType.EXERCISE_SESSION_TYPE_HIGH_INTENSITY_INTERVAL_TRAINING,
        "calisthenics" to ExerciseSessionType.EXERCISE_SESSION_TYPE_CALISTHENICS,
        "yoga" to ExerciseSessionType.EXERCISE_SESSION_TYPE_YOGA,
        "stretching" to ExerciseSessionType.EXERCISE_SESSION_TYPE_STRETCHING,
        "football" to ExerciseSessionType.EXERCISE_SESSION_TYPE_SOCCER,
        "basketball" to ExerciseSessionType.EXERCISE_SESSION_TYPE_BASKETBALL,
        "volleyball" to ExerciseSessionType.EXERCISE_SESSION_TYPE_VOLLEYBALL,
        "tennis" to ExerciseSessionType.EXERCISE_SESSION_TYPE_TENNIS,
        "padel" to ExerciseSessionType.EXERCISE_SESSION_TYPE_RACQUETBALL,
        "badminton" to ExerciseSessionType.EXERCISE_SESSION_TYPE_BADMINTON,
        "squash" to ExerciseSessionType.EXERCISE_SESSION_TYPE_SQUASH,
        "table-tennis" to ExerciseSessionType.EXERCISE_SESSION_TYPE_TABLE_TENNIS,
        "handball" to ExerciseSessionType.EXERCISE_SESSION_TYPE_HANDBALL,
        "rugby" to ExerciseSessionType.EXERCISE_SESSION_TYPE_RUGBY,
        "boxing" to ExerciseSessionType.EXERCISE_SESSION_TYPE_BOXING,
        "martial-arts" to ExerciseSessionType.EXERCISE_SESSION_TYPE_MARTIAL_ARTS,
        "climbing" to ExerciseSessionType.EXERCISE_SESSION_TYPE_ROCK_CLIMBING,
        "skiing" to ExerciseSessionType.EXERCISE_SESSION_TYPE_SKIING,
        "surfing" to ExerciseSessionType.EXERCISE_SESSION_TYPE_SURFING,
        "dance" to ExerciseSessionType.EXERCISE_SESSION_TYPE_DANCING,
        "golf" to ExerciseSessionType.EXERCISE_SESSION_TYPE_GOLF,
    )

    fun attach(activity: Activity, channel: MethodChannel) {
        this.channel = channel
        channel.setMethodCallHandler { call, result ->
            if (call.method == "takeUsage") {
                result.success(takeUsage(activity.intent))
                return@setMethodCallHandler
            }
            if (!supported) {
                result.success(if (call.method == "status") "unsupported" else null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "status" -> result.success(status(activity))
                "request" -> request(activity, result)
                "openSettings" -> result.success(openSettings(activity))
                "openBand" -> result.success(openBand(activity))
                "openBandBattery" -> result.success(openBandBattery(activity))
                "changes" -> changes(activity, call.argument<String>("token"), result)
                "sharing" -> result.success(sharing(activity))
                "openSharing" -> result.success(openSharing(activity))
                "sources" -> sources(activity, call.argument<List<String>>("metrics").orEmpty(), result)
                "readSteps" -> readSteps(
                    activity,
                    call.argument<List<List<Number>>>("ranges").orEmpty(),
                    call.argument<Boolean>("band") ?: false,
                    result,
                )
                "metricsGranted" -> result.success(metricsGranted(activity))
                "requestMetrics" -> requestMetrics(activity, call.argument<List<String>>("metrics").orEmpty(), result)
                "readMetric" -> readMetric(
                    activity,
                    call.argument<String>("metric").orEmpty(),
                    call.argument<Number>("from")?.toLong() ?: 0L,
                    call.argument<Number>("to")?.toLong() ?: 0L,
                    call.argument<Boolean>("band") ?: false,
                    result,
                )
                "writeWorkout" -> writeWorkout(
                    activity,
                    call.argument<String>("id").orEmpty(),
                    call.argument<Number>("start")?.toLong() ?: 0L,
                    call.argument<Number>("end")?.toLong() ?: 0L,
                    call.argument<String>("type").orEmpty(),
                    call.argument<String>("title").orEmpty(),
                    call.argument<String>("notes").orEmpty(),
                    call.argument<Boolean>("manual") ?: false,
                    call.argument<List<Map<String, Any?>>>("segments").orEmpty(),
                    result,
                )
                "deleteWorkout" -> deleteWorkout(activity, call.argument<String>("id").orEmpty(), result)
                "writeFoods" -> writeFoods(activity, call.argument<List<Map<String, Any?>>>("foods").orEmpty(), result)
                "deleteFoods" -> deleteFoods(activity, call.argument<List<String>>("ids").orEmpty(), result)
                else -> result.notImplemented()
            }
        }
    }

    private fun openBand(activity: Activity): Boolean {
        val intent = bandApps.firstNotNullOfOrNull { activity.packageManager.getLaunchIntentForPackage(it) } ?: return false
        return try {
            activity.startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun openBandBattery(activity: Activity): Boolean {
        val app = bandApps.firstOrNull { activity.packageManager.getLaunchIntentForPackage(it) != null } ?: return false
        return try {
            activity.startActivity(
                Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                    .setData(android.net.Uri.fromParts("package", app, null)),
            )
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun bandInstalled(activity: Activity): List<String> =
        bandApps.filter { activity.packageManager.getLaunchIntentForPackage(it) != null }

    private fun sharing(activity: Activity): Map<String, Any>? {
        val pm = activity.packageManager
        val apps = bandInstalled(activity)
        if (apps.isEmpty()) return null
        val asked = apps.associateWith { app ->
            try {
                pm.getPackageInfo(app, PackageManager.GET_PERMISSIONS).requestedPermissions?.toSet().orEmpty()
            } catch (e: Exception) {
                emptySet()
            }
        }
        if (asked.values.all { it.isEmpty() }) return null
        val state = shared.mapValues { (_, permission) ->
            val able = apps.filter { permission in asked.getValue(it) }
            when {
                able.isEmpty() -> "never"
                able.any { pm.checkPermission(permission, it) == PackageManager.PERMISSION_GRANTED } -> "on"
                else -> "off"
            }
        }
        return mapOf("app" to appName(activity, apps.first()), "state" to state)
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun openSharing(activity: Activity): Boolean {
        val app = bandInstalled(activity).firstOrNull()
        val tries = listOfNotNull(
            app?.let {
                Intent(HealthConnectManager.ACTION_MANAGE_HEALTH_PERMISSIONS).putExtra(Intent.EXTRA_PACKAGE_NAME, it)
            },
            Intent("android.health.connect.action.HEALTH_HOME_SETTINGS"),
        )
        for (intent in tries) {
            try {
                activity.startActivity(intent)
                return true
            } catch (e: Exception) {
            }
        }
        return openSettings(activity)
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun changes(activity: Activity, token: String?, result: MethodChannel.Result) {
        val manager = activity.getSystemService(HealthConnectManager::class.java) ?: return result.success(null)
        if (token.isNullOrEmpty()) return newToken(activity, manager, result)
        fun page(from: String, changed: Boolean) {
            try {
                manager.getChangeLogs(
                    ChangeLogsRequest.Builder(from).setPageSize(1000).build(),
                    activity.mainExecutor,
                    object : OutcomeReceiver<ChangeLogsResponse, HealthConnectException> {
                        override fun onResult(response: ChangeLogsResponse) {
                            val fresh = changed || response.upsertedRecords.isNotEmpty() ||
                                response.deletedLogs.isNotEmpty()
                            if (response.hasMorePages()) {
                                page(response.nextChangesToken, fresh)
                            } else {
                                result.success(mapOf("token" to response.nextChangesToken, "changed" to fresh))
                            }
                        }

                        override fun onError(error: HealthConnectException) = newToken(activity, manager, result)
                    },
                )
            } catch (e: Exception) {
                newToken(activity, manager, result)
            }
        }
        page(token, false)
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun newToken(activity: Activity, manager: HealthConnectManager, result: MethodChannel.Result) {
        val types = shared.keys
            .filter { activity.checkSelfPermission(metrics.getValue(it)) == PackageManager.PERMISSION_GRANTED }
            .mapNotNull { recordType(it) }
        if (types.isEmpty()) return result.success(null)
        val builder = ChangeLogTokenRequest.Builder()
        types.forEach { builder.addRecordType(it) }
        try {
            manager.getChangeLogToken(
                builder.build(),
                activity.mainExecutor,
                object : OutcomeReceiver<ChangeLogTokenResponse, HealthConnectException> {
                    override fun onResult(response: ChangeLogTokenResponse) =
                        result.success(mapOf("token" to response.token, "changed" to true))

                    override fun onError(error: HealthConnectException) = result.success(null)
                },
            )
        } catch (e: Exception) {
            result.success(null)
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun recordType(key: String): Class<out Record>? = when (key) {
        "steps" -> StepsRecord::class.java
        "heartRate" -> HeartRateRecord::class.java
        "restingHr" -> RestingHeartRateRecord::class.java
        "hrv" -> HeartRateVariabilityRmssdRecord::class.java
        "spo2" -> OxygenSaturationRecord::class.java
        "respiration" -> RespiratoryRateRecord::class.java
        "sleep" -> SleepSessionRecord::class.java
        "activeKcal" -> ActiveCaloriesBurnedRecord::class.java
        "distance" -> DistanceRecord::class.java
        else -> null
    }

    private fun appName(activity: Activity, name: String): String = try {
        val pm = activity.packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(name, 0)).toString()
    } catch (e: Exception) {
        name
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun sources(activity: Activity, keys: List<String>, result: MethodChannel.Result) {
        val manager = activity.getSystemService(HealthConnectManager::class.java) ?: return result.success(null)
        val wanted = keys.filter {
            recordType(it) != null &&
                activity.checkSelfPermission(metrics.getValue(it)) == PackageManager.PERMISSION_GRANTED
        }
        if (wanted.isEmpty()) return result.success(emptyMap<String, Any>())
        val found = mutableMapOf<String, Map<String, Any?>>()
        val left = AtomicInteger(wanted.size)
        wanted.forEach { key ->
            latest(activity, manager, recordType(key)!!, bandOrigins()) { record ->
                fun done(value: Record?, band: Boolean) {
                    found[key] = mapOf(
                        "at" to when (value) {
                            is IntervalRecord -> value.endTime.toEpochMilli()
                            is InstantRecord -> value.time.toEpochMilli()
                            else -> null
                        },
                        "app" to value?.let { appName(activity, it.metadata.dataOrigin.packageName) },
                        "band" to (value != null && band),
                    )
                    if (left.decrementAndGet() == 0) result.success(found)
                }
                if (record != null) {
                    done(record, true)
                } else {
                    latest(activity, manager, recordType(key)!!, emptyList()) { done(it, false) }
                }
            }
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun <T : Record> latest(
        activity: Activity,
        manager: HealthConnectManager,
        type: Class<T>,
        origins: List<DataOrigin>,
        done: (Record?) -> Unit,
    ) {
        val now = Instant.now()
        val builder = ReadRecordsRequestUsingFilters.Builder(type)
            .setTimeRangeFilter(
                TimeInstantRangeFilter.Builder()
                    .setStartTime(now.minusSeconds(30L * 24 * 3600))
                    .setEndTime(now.plusSeconds(24L * 3600))
                    .build(),
            )
            .setAscending(false)
            .setPageSize(1)
        origins.forEach { builder.addDataOrigins(it) }
        try {
            manager.readRecords(
                builder.build(),
                activity.mainExecutor,
                object : OutcomeReceiver<ReadRecordsResponse<T>, HealthConnectException> {
                    override fun onResult(response: ReadRecordsResponse<T>) = done(response.records.firstOrNull())

                    override fun onError(error: HealthConnectException) = done(null)
                },
            )
        } catch (e: Exception) {
            done(null)
        }
    }

    fun onPermissionResult(requestCode: Int, results: IntArray): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val result = pending ?: return true
        pending = null
        result.success(results.isNotEmpty() && results.all { it == PackageManager.PERMISSION_GRANTED })
        return true
    }

    fun takeUsage(intent: Intent?): Boolean {
        if (intent?.action != Intent.ACTION_VIEW_PERMISSION_USAGE) return false
        intent.action = Intent.ACTION_MAIN
        return true
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun status(activity: Activity): String = when {
        activity.getSystemService(HealthConnectManager::class.java) == null -> "unsupported"
        activity.checkSelfPermission(HealthPermissions.READ_STEPS) == PackageManager.PERMISSION_GRANTED -> "granted"
        else -> "denied"
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun request(activity: Activity, result: MethodChannel.Result) {
        if (status(activity) == "granted") return result.success(true)
        pending?.success(false)
        pending = result
        activity.requestPermissions(arrayOf(HealthPermissions.READ_STEPS), REQUEST_CODE)
    }

    private fun metricsGranted(activity: Activity): List<String> =
        metrics.filterValues { activity.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }.keys.toList()

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun requestMetrics(activity: Activity, keys: List<String>, result: MethodChannel.Result) {
        if (activity.getSystemService(HealthConnectManager::class.java) == null) return result.success(false)
        val wanted = keys.mapNotNull { metrics[it] }
            .filter { activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (wanted.isEmpty()) return result.success(keys.all { it in metrics })
        pending?.success(false)
        pending = result
        activity.requestPermissions(wanted.toTypedArray(), REQUEST_CODE)
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun canWrite(activity: Activity, key: String = "writeWorkouts"): HealthConnectManager? {
        val manager = activity.getSystemService(HealthConnectManager::class.java) ?: return null
        val granted = activity.checkSelfPermission(metrics.getValue(key)) == PackageManager.PERMISSION_GRANTED
        return if (granted) manager else null
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun segment(raw: Map<String, Any?>, start: Long, end: Long): ExerciseSegment? {
        val from = (raw["start"] as? Number)?.toLong() ?: return null
        val to = (raw["end"] as? Number)?.toLong() ?: return null
        if (from < start || to > end || to <= from) return null
        val type = segmentTypes[raw["type"] as? String] ?: ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_WEIGHTLIFTING
        val reps = (raw["reps"] as? Number)?.toInt() ?: 0
        return ExerciseSegment.Builder(Instant.ofEpochMilli(from), Instant.ofEpochMilli(to), type).apply {
            if (reps in 1..100_000) setRepetitionsCount(reps)
        }.build()
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun writeWorkout(
        activity: Activity,
        id: String,
        start: Long,
        end: Long,
        type: String,
        title: String,
        notes: String,
        manual: Boolean,
        segments: List<Map<String, Any?>>,
        result: MethodChannel.Result,
    ) {
        val manager = canWrite(activity)
        if (manager == null || id.isEmpty() || end <= start) return result.success(false)
        val parts = segments.mapNotNull { runCatching { segment(it, start, end) }.getOrNull() }
            .sortedBy { it.startTime }
            .fold(mutableListOf<ExerciseSegment>()) { kept, next ->
                if (kept.isEmpty() || !next.startTime.isBefore(kept.last().endTime)) kept.add(next)
                kept
            }
        fun insert(withParts: List<ExerciseSegment>) {
            val record = try {
                val metadata = Metadata.Builder()
                    .setClientRecordId(id)
                    .setClientRecordVersion(System.currentTimeMillis())
                    .setRecordingMethod(
                        if (manual) Metadata.RECORDING_METHOD_MANUAL_ENTRY else Metadata.RECORDING_METHOD_ACTIVELY_RECORDED,
                    )
                    .build()
                ExerciseSessionRecord.Builder(
                    metadata,
                    Instant.ofEpochMilli(start),
                    Instant.ofEpochMilli(end),
                    sessionTypes[type] ?: ExerciseSessionType.EXERCISE_SESSION_TYPE_OTHER_WORKOUT,
                ).apply {
                    if (title.isNotEmpty()) setTitle(title)
                    if (notes.isNotEmpty()) setNotes(notes)
                    if (withParts.isNotEmpty()) setSegments(withParts)
                }.build()
            } catch (e: Exception) {
                if (withParts.isNotEmpty()) return insert(emptyList())
                return result.success(false)
            }
            try {
                manager.insertRecords(
                    listOf(record),
                    activity.mainExecutor,
                    object : OutcomeReceiver<InsertRecordsResponse, HealthConnectException> {
                        override fun onResult(response: InsertRecordsResponse) = result.success(true)

                        override fun onError(error: HealthConnectException) {
                            if (withParts.isNotEmpty()) insert(emptyList()) else result.success(false)
                        }
                    },
                )
            } catch (e: Exception) {
                if (withParts.isNotEmpty()) insert(emptyList()) else result.success(false)
            }
        }
        insert(parts)
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun foodRecord(food: Map<String, Any?>, version: Long): NutritionRecord? {
        val id = food["id"] as? String ?: return null
        val at = (food["at"] as? Number)?.toLong() ?: return null
        fun num(key: String): Double? = (food[key] as? Number)?.toDouble()?.takeIf { it.isFinite() && it > 0 }
        fun grams(key: String, max: Double) = num(key)?.takeIf { it <= max }?.let { Mass.fromGrams(it) }
        fun milligrams(key: String, max: Double) = num(key)?.takeIf { it <= max }?.let { Mass.fromGrams(it / 1000) }
        val metadata = Metadata.Builder()
            .setClientRecordId(id)
            .setClientRecordVersion(version)
            .setRecordingMethod(Metadata.RECORDING_METHOD_MANUAL_ENTRY)
            .build()
        return NutritionRecord.Builder(metadata, Instant.ofEpochMilli(at), Instant.ofEpochMilli(at + 60_000)).apply {
            (food["name"] as? String)?.takeIf { it.isNotBlank() }?.let { setMealName(it.take(100)) }
            setMealType(
                when (food["meal"]) {
                    "breakfast" -> MealType.MEAL_TYPE_BREAKFAST
                    "lunch" -> MealType.MEAL_TYPE_LUNCH
                    "dinner" -> MealType.MEAL_TYPE_DINNER
                    "snacks" -> MealType.MEAL_TYPE_SNACK
                    else -> MealType.MEAL_TYPE_UNKNOWN
                },
            )
            num("kcal")?.takeIf { it <= 100_000 }?.let { setEnergy(Energy.fromCalories(it * 1000)) }
            grams("protein", 100_000.0)?.let { setProtein(it) }
            grams("carbs", 100_000.0)?.let { setTotalCarbohydrate(it) }
            grams("fat", 100_000.0)?.let { setTotalFat(it) }
            grams("fiber", 100_000.0)?.let { setDietaryFiber(it) }
            grams("sugar", 100_000.0)?.let { setSugar(it) }
            grams("sat", 100_000.0)?.let { setSaturatedFat(it) }
            grams("trans", 100_000.0)?.let { setTransFat(it) }
            grams("mono", 100_000.0)?.let { setMonounsaturatedFat(it) }
            grams("poly", 100_000.0)?.let { setPolyunsaturatedFat(it) }
            milligrams("sodium", 100_000_000.0)?.let { setSodium(it) }
            milligrams("chol", 100_000_000.0)?.let { setCholesterol(it) }
            milligrams("iron", 100_000_000.0)?.let { setIron(it) }
            milligrams("potassium", 100_000_000.0)?.let { setPotassium(it) }
        }.build()
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun writeFoods(activity: Activity, foods: List<Map<String, Any?>>, result: MethodChannel.Result) {
        val manager = canWrite(activity, "writeNutrition") ?: return result.success(false)
        val version = System.currentTimeMillis()
        val records = foods.mapNotNull { runCatching { foodRecord(it, version) }.getOrNull() }
        if (records.isEmpty()) return result.success(foods.isEmpty())
        try {
            manager.insertRecords(
                records,
                activity.mainExecutor,
                object : OutcomeReceiver<InsertRecordsResponse, HealthConnectException> {
                    override fun onResult(response: InsertRecordsResponse) = result.success(true)

                    override fun onError(error: HealthConnectException) = result.success(false)
                },
            )
        } catch (e: Exception) {
            result.success(false)
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun deleteFoods(activity: Activity, ids: List<String>, result: MethodChannel.Result) {
        val manager = canWrite(activity, "writeNutrition") ?: return result.success(false)
        if (ids.isEmpty()) return result.success(true)
        try {
            manager.deleteRecords(
                ids.map { RecordIdFilter.fromClientRecordId(NutritionRecord::class.java, it) },
                activity.mainExecutor,
                object : OutcomeReceiver<Void, HealthConnectException> {
                    override fun onResult(response: Void?) = result.success(true)

                    override fun onError(error: HealthConnectException) = result.success(false)
                },
            )
        } catch (e: Exception) {
            result.success(false)
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun deleteWorkout(activity: Activity, id: String, result: MethodChannel.Result) {
        val manager = canWrite(activity)
        if (manager == null || id.isEmpty()) return result.success(false)
        try {
            manager.deleteRecords(
                listOf(RecordIdFilter.fromClientRecordId(ExerciseSessionRecord::class.java, id)),
                activity.mainExecutor,
                object : OutcomeReceiver<Void, HealthConnectException> {
                    override fun onResult(response: Void?) = result.success(true)

                    override fun onError(error: HealthConnectException) = result.success(false)
                },
            )
        } catch (e: Exception) {
            result.success(false)
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun bandOrigins(): List<DataOrigin> = bandApps.map { DataOrigin.Builder().setPackageName(it).build() }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun readMetric(
        activity: Activity,
        key: String,
        from: Long,
        to: Long,
        band: Boolean,
        result: MethodChannel.Result,
    ) {
        val manager = activity.getSystemService(HealthConnectManager::class.java)
        val permission = metrics[key]
        if (manager == null || permission == null || to <= from ||
            activity.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED
        ) {
            return result.success(null)
        }
        val reader = Reader(activity, manager, from, to, if (band) bandOrigins() else emptyList(), result)
        when (key) {
            "restingHr" -> reader.daily(
                RestingHeartRateRecord.BPM_AVG,
                otherwise = {
                    reader.perDay(RestingHeartRateRecord::class.java, true) { it.time to it.beatsPerMinute.toDouble() }
                },
            ) { it.toDouble() }
            "heartRate" -> reader.daily(HeartRateRecord.BPM_AVG, HeartRateRecord.BPM_MIN, HeartRateRecord.BPM_MAX) { it.toDouble() }
            "distance" -> reader.daily(
                DistanceRecord.DISTANCE_TOTAL,
                otherwise = {
                    reader.perDay(DistanceRecord::class.java, false) { it.startTime to it.distance.inMeters }
                },
            ) { it.inMeters }
            "floors" -> reader.daily(FloorsClimbedRecord.FLOORS_CLIMBED_TOTAL) { it }
            "elevation" -> reader.daily(ElevationGainedRecord.ELEVATION_GAINED_TOTAL) { it.inMeters }
            "activeKcal" -> reader.daily(
                ActiveCaloriesBurnedRecord.ACTIVE_CALORIES_TOTAL,
                otherwise = {
                    reader.perDay(ActiveCaloriesBurnedRecord::class.java, false) {
                        it.startTime to it.energy.inCalories / 1000
                    }
                },
            ) { it.inCalories / 1000 }
            "hrv" -> reader.records(HeartRateVariabilityRmssdRecord::class.java) {
                listOf(it.time.toEpochMilli().toDouble(), it.heartRateVariabilityMillis)
            }
            "spo2" -> reader.records(OxygenSaturationRecord::class.java) {
                listOf(it.time.toEpochMilli().toDouble(), it.percentage.value)
            }
            "respiration" -> reader.records(RespiratoryRateRecord::class.java) {
                listOf(it.time.toEpochMilli().toDouble(), it.rate)
            }
            "bloodPressure" -> reader.records(BloodPressureRecord::class.java) {
                listOf(
                    it.time.toEpochMilli().toDouble(),
                    it.systolic.inMillimetersOfMercury,
                    it.diastolic.inMillimetersOfMercury,
                )
            }
            "temperature" -> reader.records(BodyTemperatureRecord::class.java) {
                listOf(it.time.toEpochMilli().toDouble(), it.temperature.inCelsius)
            }
            "workoutHr" -> reader.flat(HeartRateRecord::class.java) { record ->
                record.samples.map { listOf(it.time.toEpochMilli().toDouble(), it.beatsPerMinute.toDouble()) }
            }
            "workouts" -> reader.flat(ExerciseSessionRecord::class.java) { record ->
                val kind = importKinds.indexOfFirst { it.first == record.exerciseType }
                if (kind < 0 || record.metadata.dataOrigin.packageName == activity.packageName) {
                    emptyList()
                } else {
                    listOf(
                        listOf(
                            record.startTime.toEpochMilli().toDouble(),
                            record.endTime.toEpochMilli().toDouble(),
                            kind.toDouble(),
                        ),
                    )
                }
            }
            "restingNow" -> reader.records(RestingHeartRateRecord::class.java) {
                listOf(it.time.toEpochMilli().toDouble(), it.beatsPerMinute.toDouble())
            }
            "weight" -> reader.records(WeightRecord::class.java) {
                listOf(it.time.toEpochMilli().toDouble(), it.weight.inGrams / 1000.0)
            }
            "sleep" -> reader.records(SleepSessionRecord::class.java) {
                val start = it.startTime.toEpochMilli()
                val end = it.endTime.toEpochMilli()
                listOf(end.toDouble(), (end - start) / 60000.0)
            }
            "sleepStages" -> reader.flat(SleepSessionRecord::class.java) { record ->
                val start = record.startTime.toEpochMilli().toDouble()
                val end = record.endTime.toEpochMilli().toDouble()
                if (record.stages.isEmpty()) {
                    listOf(listOf(start, end, start, end, 0.0))
                } else {
                    record.stages.map {
                        listOf(
                            start,
                            end,
                            it.startTime.toEpochMilli().toDouble(),
                            it.endTime.toEpochMilli().toDouble(),
                            stageCode(it.type),
                        )
                    }
                }
            }
            else -> result.success(null)
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun stageCode(type: Int): Double = when (type) {
        SleepSessionRecord.StageType.STAGE_TYPE_AWAKE,
        SleepSessionRecord.StageType.STAGE_TYPE_AWAKE_IN_BED,
        SleepSessionRecord.StageType.STAGE_TYPE_AWAKE_OUT_OF_BED,
        -> 1.0
        SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_LIGHT -> 2.0
        SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_DEEP -> 3.0
        SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_REM -> 4.0
        else -> 0.0
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private class Reader(
        val activity: Activity,
        val manager: HealthConnectManager,
        val from: Long,
        val to: Long,
        val origins: List<DataOrigin>,
        val result: MethodChannel.Result,
    ) {
        fun <T : Record> perDay(type: Class<T>, average: Boolean, value: (T) -> Pair<Instant, Double>) {
            val zone = ZoneId.systemDefault()
            val filter = TimeInstantRangeFilter.Builder()
                .setStartTime(Instant.ofEpochMilli(from))
                .setEndTime(Instant.ofEpochMilli(to))
                .build()
            val days = sortedMapOf<Long, MutableMap<String, MutableList<Double>>>()
            fun finish() = result.success(
                days.map { (day, apps) ->
                    val best = if (average) apps.values.first() else apps.values.maxBy { it.sum() }
                    listOf(day.toDouble(), if (average) best.average() else best.sum())
                },
            )
            fun page(token: Long?) {
                val builder = ReadRecordsRequestUsingFilters.Builder(type).setTimeRangeFilter(filter).setPageSize(1000)
                origins.forEach { builder.addDataOrigins(it) }
                if (token != null) builder.setPageToken(token)
                try {
                    manager.readRecords(
                        builder.build(),
                        activity.mainExecutor,
                        object : OutcomeReceiver<ReadRecordsResponse<T>, HealthConnectException> {
                            override fun onResult(response: ReadRecordsResponse<T>) {
                                response.records.forEach {
                                    val (at, v) = value(it)
                                    val day = at.atZone(zone).toLocalDate().atStartOfDay(zone).toInstant().toEpochMilli()
                                    days.getOrPut(day) { mutableMapOf() }
                                        .getOrPut(it.metadata.dataOrigin.packageName) { mutableListOf() }
                                        .add(v)
                                }
                                val next = response.nextPageToken
                                if (next != -1L) page(next) else finish()
                            }

                            override fun onError(error: HealthConnectException) = finish()
                        },
                    )
                } catch (e: Exception) {
                    finish()
                }
            }
            page(null)
        }

        fun <T> daily(
            type: AggregationType<T>,
            vararg more: AggregationType<T>,
            otherwise: (() -> Unit)? = null,
            value: (T) -> Double,
        ) {
            val zone = ZoneId.systemDefault()
            val filter = LocalTimeRangeFilter.Builder()
                .setStartTime(LocalDateTime.ofInstant(Instant.ofEpochMilli(from), zone))
                .setEndTime(LocalDateTime.ofInstant(Instant.ofEpochMilli(to), zone))
                .build()
            val builder = AggregateRecordsRequest.Builder<T>(filter).addAggregationType(type)
            more.forEach { builder.addAggregationType(it) }
            origins.forEach { builder.addDataOriginsFilter(it) }
            val request = builder.build()
            try {
                manager.aggregateGroupByPeriod(
                    request,
                    Period.ofDays(1),
                    activity.mainExecutor,
                    object : OutcomeReceiver<List<AggregateRecordsGroupedByPeriodResponse<T>>, HealthConnectException> {
                        override fun onResult(groups: List<AggregateRecordsGroupedByPeriodResponse<T>>) {
                            val rows = groups.mapNotNull { g ->
                                val v: T = g.get(type) ?: return@mapNotNull null
                                val rest = more.mapNotNull { extra -> g.get(extra)?.let { value(it) } }
                                listOf(g.startTime.atZone(zone).toInstant().toEpochMilli().toDouble(), value(v)) + rest
                            }
                            if (otherwise != null && origins.isNotEmpty() && rows.none { it[1] > 0 }) {
                                otherwise()
                            } else {
                                result.success(rows)
                            }
                        }

                        override fun onError(error: HealthConnectException) {
                            result.success(null)
                        }
                    },
                )
            } catch (e: Exception) {
                result.success(null)
            }
        }

        fun <T : Record> records(type: Class<T>, row: (T) -> List<Double>) = flat(type) { listOf(row(it)) }

        fun <T : Record> flat(type: Class<T>, rowsOf: (T) -> List<List<Double>>) {
            val filter = TimeInstantRangeFilter.Builder()
                .setStartTime(Instant.ofEpochMilli(from))
                .setEndTime(Instant.ofEpochMilli(to))
                .build()
            val rows = mutableListOf<List<Double>>()
            fun page(token: Long?) {
                val builder = ReadRecordsRequestUsingFilters.Builder(type)
                    .setTimeRangeFilter(filter)
                    .setPageSize(1000)
                origins.forEach { builder.addDataOrigins(it) }
                if (token != null) builder.setPageToken(token)
                try {
                    manager.readRecords(
                        builder.build(),
                        activity.mainExecutor,
                        object : OutcomeReceiver<ReadRecordsResponse<T>, HealthConnectException> {
                            override fun onResult(response: ReadRecordsResponse<T>) {
                                response.records.forEach { rows.addAll(rowsOf(it)) }
                                if (rows.size > MAX_ROWS) rows.subList(0, rows.size - MAX_ROWS).clear()
                                val next = response.nextPageToken
                                if (next != -1L) page(next) else result.success(rows)
                            }

                            override fun onError(error: HealthConnectException) {
                                result.success(if (rows.isEmpty()) null else rows)
                            }
                        },
                    )
                } catch (e: Exception) {
                    result.success(if (rows.isEmpty()) null else rows)
                }
            }
            page(null)
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun openSettings(activity: Activity): Boolean {
        val tries = listOf(
            Intent(HealthConnectManager.ACTION_MANAGE_HEALTH_PERMISSIONS)
                .putExtra(Intent.EXTRA_PACKAGE_NAME, activity.packageName),
            Intent("android.health.connect.action.HEALTH_HOME_SETTINGS"),
            Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(android.net.Uri.fromParts("package", activity.packageName, null)),
        )
        for (intent in tries) {
            try {
                activity.startActivity(intent)
                return true
            } catch (e: Exception) {
            }
        }
        return false
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun readSteps(activity: Activity, ranges: List<List<Number>>, band: Boolean, result: MethodChannel.Result) {
        val manager = activity.getSystemService(HealthConnectManager::class.java)
        if (manager == null || ranges.isEmpty() || status(activity) != "granted") return result.success(null)
        val origins = if (band) bandOrigins() else emptyList()
        val counts = LongArray(ranges.size)
        val left = AtomicInteger(ranges.size)
        val failed = AtomicBoolean(false)
        fun finish() {
            if (left.decrementAndGet() == 0) result.success(if (failed.get()) null else counts.toList())
        }
        fun fail() {
            failed.set(true)
            finish()
        }
        ranges.forEachIndexed { i, range ->
            val filter = TimeInstantRangeFilter.Builder()
                .setStartTime(Instant.ofEpochMilli(range[0].toLong()))
                .setEndTime(Instant.ofEpochMilli(range[1].toLong()))
                .build()
            val perApp = mutableMapOf<String, Long>()
            fun addUp(token: Long?) {
                val builder = ReadRecordsRequestUsingFilters.Builder(StepsRecord::class.java)
                    .setTimeRangeFilter(filter)
                    .setPageSize(1000)
                origins.forEach { builder.addDataOrigins(it) }
                if (token != null) builder.setPageToken(token)
                try {
                    manager.readRecords(
                        builder.build(),
                        activity.mainExecutor,
                        object : OutcomeReceiver<ReadRecordsResponse<StepsRecord>, HealthConnectException> {
                            override fun onResult(response: ReadRecordsResponse<StepsRecord>) {
                                response.records.forEach {
                                    perApp.merge(it.metadata.dataOrigin.packageName, it.count, Long::plus)
                                }
                                val next = response.nextPageToken
                                if (next != -1L) return addUp(next)
                                counts[i] = perApp.values.maxOrNull() ?: 0L
                                finish()
                            }

                            override fun onError(error: HealthConnectException) = fail()
                        },
                    )
                } catch (e: Exception) {
                    fail()
                }
            }
            val builder = AggregateRecordsRequest.Builder<Long>(filter).addAggregationType(StepsRecord.STEPS_COUNT_TOTAL)
            origins.forEach { builder.addDataOriginsFilter(it) }
            try {
                manager.aggregate(
                    builder.build(),
                    activity.mainExecutor,
                    object : OutcomeReceiver<AggregateRecordsResponse<Long>, HealthConnectException> {
                        override fun onResult(response: AggregateRecordsResponse<Long>) {
                            counts[i] = response.get(StepsRecord.STEPS_COUNT_TOTAL) ?: 0L
                            if (band && counts[i] == 0L) addUp(null) else finish()
                        }

                        override fun onError(error: HealthConnectException) = fail()
                    },
                )
            } catch (e: Exception) {
                fail()
            }
        }
    }
}
