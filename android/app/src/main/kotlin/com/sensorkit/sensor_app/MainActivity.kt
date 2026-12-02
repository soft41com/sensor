package com.sensorkit.sensor_app

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorManager
import android.location.Location
import android.location.altitude.AltitudeConverter
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread
import kotlin.math.log10
import kotlin.math.sqrt

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.sensorkit.sensor_app/decibel_control"
    private val eventChannelName = "com.sensorkit.sensor_app/decibel_stream"
    private val altimeterChannelName = "com.sensorkit.sensor_app/altimeter"
    private val permissionRequestCode = 1001

    private var pendingPermissionResult: MethodChannel.Result? = null
    @Volatile
    private var isRecording = false
    private var audioRecord: AudioRecord? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, altimeterChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getHardwareInfo" -> {
                        val sensorManager =
                            getSystemService(Context.SENSOR_SERVICE) as? SensorManager
                        val pressureSensor =
                            sensorManager?.getDefaultSensor(Sensor.TYPE_PRESSURE)
                        val info = hashMapOf<String, Any?>(
                            "hasBarometer" to (pressureSensor != null),
                            "sensorName" to (pressureSensor?.name ?: ""),
                            "sensorVendor" to (pressureSensor?.vendor ?: ""),
                            "supportsMslConverter" to
                                (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE),
                        )
                        result.success(info)
                    }
                    "convertToMsl" -> {
                        val lat = call.argument<Double>("latitude")
                        val lon = call.argument<Double>("longitude")
                        val alt = call.argument<Double>("altitude")
                        if (lat == null || lon == null || alt == null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        val mainHandler = Handler(Looper.getMainLooper())
                        thread(start = true, isDaemon = true) {
                            val mslAltitude: Double? = try {
                                val location = Location("gps").apply {
                                    latitude = lat
                                    longitude = lon
                                    altitude = alt
                                }
                                val converter = AltitudeConverter()
                                converter.addMslAltitudeToLocation(applicationContext, location)
                                if (location.hasMslAltitude()) {
                                    location.mslAltitudeMeters
                                } else {
                                    null
                                }
                            } catch (_: Exception) {
                                null
                            }
                            mainHandler.post {
                                result.success(mslAltitude)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.RECORD_AUDIO
                        ) == PackageManager.PERMISSION_GRANTED
                        result.success(granted)
                    }
                    "requestPermission" -> {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.RECORD_AUDIO
                        ) == PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.RECORD_AUDIO),
                                permissionRequestCode
                            )
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    startListening(events)
                }

                override fun onCancel(arguments: Any?) {
                    stopListening()
                }
            })
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequestCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun startListening(events: EventChannel.EventSink?) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted || events == null) {
            events?.error("PERMISSION_DENIED", "Mikrofon izni verilmedi", null)
            return
        }

        val sampleRate = 44100
        val minBuf = AudioRecord.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        if (minBuf <= 0) {
            events.error("UNAVAILABLE", "Mikrofon arabelleği başlatılamadı", null)
            return
        }

        val bufferSize = maxOf(minBuf, 2048)
        val recorder = try {
            AudioRecord(
                MediaRecorder.AudioSource.MIC,
                sampleRate,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                bufferSize
            )
        } catch (e: Exception) {
            events.error("INIT_FAILED", e.message, null)
            return
        }

        if (recorder.state != AudioRecord.STATE_INITIALIZED) {
            recorder.release()
            events.error("UNINITIALIZED", "Mikrofon başlatılamadı", null)
            return
        }

        audioRecord = recorder
        isRecording = true
        val mainHandler = Handler(Looper.getMainLooper())

        try {
            recorder.startRecording()
        } catch (e: Exception) {
            stopListening()
            events.error("START_FAILED", e.message, null)
            return
        }

        thread(start = true, isDaemon = true) {
            val buffer = ShortArray(bufferSize / 2)
            while (isRecording) {
                val read = recorder.read(buffer, 0, buffer.size)
                if (read > 0) {
                    var sumSquares = 0.0
                    for (i in 0 until read) {
                        val sample = buffer[i].toDouble()
                        sumSquares += sample * sample
                    }
                    val rms = sqrt(sumSquares / read)
                    val db = if (rms > 1.0) {
                        (20.0 * log10(rms / 32767.0) + 96.0).coerceIn(0.0, 120.0)
                    } else {
                        0.0
                    }
                    mainHandler.post {
                        if (isRecording) {
                            events.success(db)
                        }
                    }
                }
                try {
                    Thread.sleep(60)
                } catch (_: InterruptedException) {
                    break
                }
            }
        }
    }

    private fun stopListening() {
        isRecording = false
        try {
            audioRecord?.stop()
        } catch (_: Exception) {
        }
        try {
            audioRecord?.release()
        } catch (_: Exception) {
        }
        audioRecord = null
    }

    override fun onDestroy() {
        stopListening()
        super.onDestroy()
    }
}
