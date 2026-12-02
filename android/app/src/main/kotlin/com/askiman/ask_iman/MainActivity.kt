package com.askiman.ask_iman

import android.hardware.GeomagneticField
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val QIBLA_CHANNEL = "com.askiman.ask_iman/qibla"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            QIBLA_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getMagneticDeclination" -> {
                    val latitude = call.argument<Double>("latitude")
                    val longitude = call.argument<Double>("longitude")
                    if (latitude == null || longitude == null) {
                        result.error(
                            "INVALID_ARGUMENTS",
                            "latitude and longitude are required",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    val altitude = call.argument<Double>("altitude") ?: 0.0
                    val timeMillis = call.argument<Long>("timeMillis")
                        ?: System.currentTimeMillis()
                    val field = GeomagneticField(
                        latitude.toFloat(),
                        longitude.toFloat(),
                        altitude.toFloat(),
                        timeMillis
                    )
                    result.success(field.declination.toDouble())
                }
                else -> result.notImplemented()
            }
        }
    }
}
