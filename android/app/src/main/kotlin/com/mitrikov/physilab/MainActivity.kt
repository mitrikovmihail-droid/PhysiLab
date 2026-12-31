package com.mitrikov.physilab

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val request = 9021
    private var pending: MethodChannel.Result? = null
    private var payload: ByteArray? = null
    private val maxBytes = 4 * 1024 * 1024

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        configureSensors(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mitrikov.physilab/archive")
            .setMethodCallHandler { call, result ->
                if (pending != null) {
                    result.error("busy", null, null)
                    return@setMethodCallHandler
                }
                val document = call.method == "save"
                val save = document || call.method == "export"
                if (!save && call.method != "import") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val bytes = when {
                    document -> call.argument<ByteArray>("bytes")
                    save -> (call.arguments as? String)?.toByteArray()
                    else -> null
                }
                if (save && (bytes == null || bytes.size > maxBytes)) {
                    result.error("size", null, null)
                    return@setMethodCallHandler
                }
                val intent = Intent(if (save) Intent.ACTION_CREATE_DOCUMENT else Intent.ACTION_OPEN_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .putExtra(Intent.EXTRA_LOCAL_ONLY, true)
                intent.type = if (document) call.argument<String>("mime") ?: "application/octet-stream" else "application/json"
                if (save) {
                    val name = if (document) call.argument<String>("name") ?: "PhysiLab" else "PhysiLab.json"
                    intent.putExtra(Intent.EXTRA_TITLE, name)
                }
                payload = bytes
                pending = result
                try {
                    startActivityForResult(intent, request)
                } catch (_: Exception) {
                    pending = null
                    payload = null
                    result.error("picker", null, null)
                }
            }
    }

    /** Сензори без разрешения: слушат се само докато екранът им е отворен. */
    private fun configureSensors(engine: FlutterEngine) {
        val manager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val types = mapOf(
            "accelerometer" to (Sensor.TYPE_ACCELEROMETER to 3),
            "gyroscope" to (Sensor.TYPE_GYROSCOPE to 3),
            "magnetometer" to (Sensor.TYPE_MAGNETIC_FIELD to 3),
            "light" to (Sensor.TYPE_LIGHT to 1),
            "pressure" to (Sensor.TYPE_PRESSURE to 1),
        )
        val messenger = engine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "com.mitrikov.physilab/sensors").setMethodCallHandler { call, result ->
            if (call.method == "list") {
                result.success(types.filterValues { manager?.getDefaultSensor(it.first) != null }.keys.toList())
            } else {
                result.notImplemented()
            }
        }
        for ((name, kind) in types) {
            EventChannel(messenger, "com.mitrikov.physilab/sensor/$name").setStreamHandler(object : EventChannel.StreamHandler {
                private var listener: SensorEventListener? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    val sensor = manager?.getDefaultSensor(kind.first)
                    if (sensor == null) {
                        events.error("missing", null, null)
                        return
                    }
                    val active = object : SensorEventListener {
                        override fun onSensorChanged(event: SensorEvent) {
                            val row = ArrayList<Double>(kind.second + 1)
                            row.add(event.timestamp * 1e-9)
                            for (i in 0 until kind.second) row.add(event.values[i].toDouble())
                            events.success(row)
                        }

                        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
                    }
                    // 50 ms: под ограничението, над което се иска разрешение.
                    if (manager.registerListener(active, sensor, 50_000)) listener = active else events.error("register", null, null)
                }

                override fun onCancel(arguments: Any?) {
                    listener?.let { manager?.unregisterListener(it) }
                    listener = null
                }
            })
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != request) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending ?: return
        val bytes = payload
        payload = null
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        Thread {
            try {
                require(uri.scheme == "content")
                val value = if (bytes != null) {
                    requireNotNull(contentResolver.openOutputStream(uri, "wt")).use { it.write(bytes) }
                    "ok"
                } else {
                    val out = ByteArrayOutputStream()
                    requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                        val buffer = ByteArray(8192)
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            require(out.size() + count <= maxBytes)
                            out.write(buffer, 0, count)
                        }
                    }
                    out.toString("UTF-8")
                }
                runOnUiThread { result.success(value) }
            } catch (_: Exception) {
                runOnUiThread { result.error("file", null, null) }
            }
        }.start()
    }
}
