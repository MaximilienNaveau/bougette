package com.magamajo.bougette

import android.content.Context
import android.net.wifi.WifiManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// The app's only Android code: what Dart can't ask Android itself.
class MainActivity : FlutterActivity() {
    // Held while the app runs: without it, Android drops the multicast
    // packets the member's devices nearby announce themselves with.
    private var multicast: WifiManager.MulticastLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        multicast = wifi.createMulticastLock("bougette").apply { acquire() }
        // The app's folders: where the database lives, where exports go.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bougette")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "filesDir" -> result.success(filesDir.path)
                    // Shared storage, readable over USB; the private folder
                    // if there is none.
                    "exportDir" -> result.success((getExternalFilesDir(null) ?: filesDir).path)
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        multicast?.release()
        super.onDestroy()
    }
}
