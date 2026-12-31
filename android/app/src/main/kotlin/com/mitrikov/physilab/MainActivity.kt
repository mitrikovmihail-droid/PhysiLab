package com.mitrikov.physilab

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val request = 9021
    private var pending: MethodChannel.Result? = null
    private var payload: ByteArray? = null
    private val maxBytes = 4 * 1024 * 1024

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
