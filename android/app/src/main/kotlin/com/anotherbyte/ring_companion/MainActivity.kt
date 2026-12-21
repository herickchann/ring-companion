package com.anotherbyte.ring_companion

import android.content.Intent
import android.util.Log
import androidx.core.content.ContextCompat
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.records.ExerciseSessionRecord
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import androidx.lifecycle.lifecycleScope
import java.time.Instant
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.launch
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Health Connect drives its permission sheet through
// `registerForActivityResult`, which needs a ComponentActivity. FlutterActivity
// is not one; FlutterFragmentActivity is.
class MainActivity : FlutterFragmentActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> result.success(startRingLink())
                    "stop" -> {
                        stopService(Intent(this, RingLinkService::class.java))
                        result.success(null)
                    }
                    "update" -> {
                        RingLinkService.updateStatus(call.arguments as? Map<*, *>)
                        result.success(null)
                    }
                    "notificationSettings" -> {
                        try {
                            RingLinkService.createChannel(this)
                            startActivity(RingLinkService.notificationSettingsIntent(this))
                            result.success(true)
                        } catch (error: Exception) {
                            Log.w(TAG, "Could not open notification settings", error)
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WORKOUT_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "read") {
                    result.notImplemented()
                } else {
                    val start = call.argument<Number>("start")?.toLong()
                    val end = call.argument<Number>("end")?.toLong()
                    if (start == null || end == null || start >= end) {
                        result.error("bad_dates", "Invalid workout import dates.", null)
                    } else {
                        lifecycleScope.launch {
                            try {
                                result.success(readExerciseSessions(start, end))
                            } catch (error: CancellationException) {
                                throw error
                            } catch (error: Exception) {
                                result.error("workout_read_failed", "Could not read exercises.", null)
                            }
                        }
                    }
                }
            }
    }

    // The health plugin's Android workout query also reads distance, steps and
    // total calories. Query exercises directly to request only READ_EXERCISE.
    private suspend fun readExerciseSessions(start: Long, end: Long): List<Map<String, Any>> {
        val client = HealthConnectClient.getOrCreate(this)
        val window = TimeRangeFilter.between(Instant.ofEpochMilli(start), Instant.ofEpochMilli(end))
        val sessions = mutableListOf<Map<String, Any>>()
        var pageToken: String? = null
        do {
            val page = client.readRecords(ReadRecordsRequest(
                recordType = ExerciseSessionRecord::class,
                timeRangeFilter = window,
                pageToken = pageToken,
            ))
            for (record in page.records) {
                val source = record.metadata.dataOrigin.packageName
                if (source == packageName) continue
                sessions.add(mapOf(
                    "uuid" to record.metadata.id,
                    "source" to source,
                    "start" to record.startTime.toEpochMilli(),
                    "end" to record.endTime.toEpochMilli(),
                    "kind" to workoutKind(record.exerciseType),
                ))
            }
            pageToken = page.pageToken
        } while (!pageToken.isNullOrEmpty())
        return sessions
    }

    private fun workoutKind(type: Int): String = when (type) {
        ExerciseSessionRecord.EXERCISE_TYPE_RUNNING,
        ExerciseSessionRecord.EXERCISE_TYPE_RUNNING_TREADMILL -> "run"
        ExerciseSessionRecord.EXERCISE_TYPE_WALKING -> "walk"
        ExerciseSessionRecord.EXERCISE_TYPE_BIKING,
        ExerciseSessionRecord.EXERCISE_TYPE_BIKING_STATIONARY -> "cycle"
        ExerciseSessionRecord.EXERCISE_TYPE_STRENGTH_TRAINING,
        ExerciseSessionRecord.EXERCISE_TYPE_WEIGHTLIFTING -> "strength"
        ExerciseSessionRecord.EXERCISE_TYPE_BADMINTON -> "badminton"
        ExerciseSessionRecord.EXERCISE_TYPE_TENNIS -> "tennis"
        ExerciseSessionRecord.EXERCISE_TYPE_HIGH_INTENSITY_INTERVAL_TRAINING -> "hiit"
        ExerciseSessionRecord.EXERCISE_TYPE_BASKETBALL,
        ExerciseSessionRecord.EXERCISE_TYPE_SOCCER,
        ExerciseSessionRecord.EXERCISE_TYPE_VOLLEYBALL -> "teamSport"
        else -> "other"
    }

    // False when Android refuses, which it does for any start made while the
    // app is not on screen. Not an error to the caller: the next attempt from
    // the foreground is the one that counts.
    private fun startRingLink(): Boolean = try {
        ContextCompat.startForegroundService(
            this,
            Intent(this, RingLinkService::class.java),
        )
        true
    } catch (error: Exception) {
        Log.w(TAG, "Could not start the ring link service", error)
        false
    }

    private companion object {
        const val TAG = "MainActivity"
        const val WORKOUT_CHANNEL = "com.anotherbyte.ring_companion/workout_import"
        const val CHANNEL = "com.anotherbyte.ring_companion/background_link"
    }
}
