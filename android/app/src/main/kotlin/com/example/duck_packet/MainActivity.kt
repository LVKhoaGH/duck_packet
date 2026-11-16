package com.example.duck_packet

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingEis = -1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        takeEis(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (takeEis(intent)) {
            channel?.invokeMethod("openEis", pendingEis, object : MethodChannel.Result {
                override fun success(result: Any?) { pendingEis = -1 }
                override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {}
                override fun notImplemented() {}
            })
        }
    }

    /** Đọc ô Eisenhower mà widget gửi kèm (0..3). */
    private fun takeEis(i: Intent?): Boolean {
        val q = i?.getIntExtra("eis_q", -1) ?: -1
        i?.removeExtra("eis_q")
        if (q in 0..3) {
            pendingEis = q
            return true
        }
        return false
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "duckpacket/widget")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val args = call.arguments as? Map<*, *>
                    if (args != null) {
                        DuckData.save(this, args)
                        DuckData.refreshAll(this)
                    }
                    result.success(null)
                }
                "getPending" -> {
                    result.success(pendingEis)
                    pendingEis = -1
                }
                else -> result.notImplemented()
            }
        }
    }
}
