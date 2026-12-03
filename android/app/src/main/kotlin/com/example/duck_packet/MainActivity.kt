package com.example.duck_packet

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var updateChannel: MethodChannel? = null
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

    private fun apkFile(): File = File(File(cacheDir, "updates"), "duckpacket.apk")

    /** Tải APK về cache, báo tiến độ 0..1 (-1 nếu không biết dung lượng). */
    private fun downloadApk(url: String, result: MethodChannel.Result) {
        Thread {
            try {
                val f = apkFile()
                f.parentFile?.mkdirs()
                if (f.exists()) f.delete()
                val conn = URL(url).openConnection() as HttpURLConnection
                conn.connectTimeout = 20000
                conn.readTimeout = 30000
                conn.instanceFollowRedirects = true
                val code = conn.responseCode
                if (code != 200) throw IOException("HTTP " + code)
                val total = conn.contentLengthLong
                var done = 0L
                var lastPct = -1
                conn.inputStream.use { ins ->
                    f.outputStream().use { out ->
                        val buf = ByteArray(32 * 1024)
                        while (true) {
                            val n = ins.read(buf)
                            if (n < 0) break
                            out.write(buf, 0, n)
                            done += n
                            val pct = if (total > 0) (done * 100 / total).toInt() else -1
                            if (pct != lastPct) {
                                lastPct = pct
                                val v: Double = if (pct >= 0) pct / 100.0 else -1.0
                                runOnUiThread { updateChannel?.invokeMethod("progress", v) }
                            }
                        }
                    }
                }
                runOnUiThread { result.success(f.absolutePath) }
            } catch (e: Exception) {
                runOnUiThread { result.error("download", e.message, null) }
            }
        }.start()
    }

    /** Mở trình cài đặt. Trả "ok", "needPermission" hoặc "missing". */
    private fun installApk(): String {
        val f = apkFile()
        if (!f.exists()) return "missing"
        if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
            val i = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + packageName))
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(i)
            return "needPermission"
        }
        val uri = FileProvider.getUriForFile(this, packageName + ".updateprovider", f)
        val i = Intent(Intent.ACTION_VIEW)
        i.setDataAndType(uri, "application/vnd.android.package-archive")
        i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(i)
        return "ok"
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

        val uc = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "duckpacket/update")
        updateChannel = uc
        uc.setMethodCallHandler { call, result ->
            when (call.method) {
                "download" -> {
                    val url = call.argument<String>("url")
                    if (url == null) result.error("args", "missing url", null) else downloadApk(url, result)
                }
                "install" -> {
                    try {
                        result.success(installApk())
                    } catch (e: Exception) {
                        result.error("install", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
