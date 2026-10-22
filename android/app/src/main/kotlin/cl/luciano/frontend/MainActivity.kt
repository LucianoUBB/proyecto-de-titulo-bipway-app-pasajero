package cl.luciano.frontend

import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL_HCE = "cl.luciano.frontend/nfc_hce_pasajero"
    private val CHANNEL_READER = "cl.luciano.frontend/nfc_reader"

    private var nfcReaderService: NfcReaderService? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    override fun onNewIntent(intent: Intent) {
        // Deep link bipway:// (retorno Fintoc): con launchMode=singleTop
        // esto trae la activity existente al frente.
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Inicializar NFC Reader aquí porque configureFlutterEngine puede llamarse antes que onCreate
        if (nfcReaderService == null) {
            nfcReaderService = NfcReaderService(this)
        }

        // Canal HCE (emisión NFC del pasajero)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_HCE).setMethodCallHandler { call, result ->
            when (call.method) {
                "startHce" -> {
                    val userId = call.argument<Int>("userId") ?: 0
                    BipWayPasajeroHceService.setPayload(userId)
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

        // Canal NFC Reader (lectura de tags)
        val readerChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_READER)
        nfcReaderService?.setChannel(readerChannel)

        readerChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "checkNfcAvailable" -> {
                    result.success(nfcReaderService?.isAvailable() ?: false)
                }
                "startReading" -> {
                    nfcReaderService?.startReading()
                    result.success(true)
                }
                "stopReading" -> {
                    nfcReaderService?.stopReading()
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onDestroy() {
        nfcReaderService?.stopReading()
        super.onDestroy()
    }
}
