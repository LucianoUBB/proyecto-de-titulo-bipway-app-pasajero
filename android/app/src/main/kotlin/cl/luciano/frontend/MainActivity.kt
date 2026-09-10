package cl.luciano.frontend

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "cl.luciano.frontend/nfc_hce_pasajero"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startHce" -> {
                    val rutUsuario = call.argument<String>("rutUsuario") ?: ""
                    BipWayPasajeroHceService.setPayload(rutUsuario)
                    result.success(true)
                }
                "startHceRaw" -> {
                    val data = call.argument<String>("data") ?: ""
                    BipWayPasajeroHceService.setRawPayload(data)
                    result.success(true)
                }
                "stopHce" -> {
                    BipWayPasajeroHceService.clearPayload()
                    result.success(true)
                }
                "isEmulating" -> {
                    result.success(BipWayPasajeroHceService.isEmulating)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
