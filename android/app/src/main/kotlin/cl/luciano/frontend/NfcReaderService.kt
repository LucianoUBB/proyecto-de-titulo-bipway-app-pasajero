package cl.luciano.frontend

import android.app.Activity
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.tech.IsoDep
import android.nfc.tech.Ndef
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/**
 * Servicio NFC nativo para el frontend BipWay.
 * Lee tags NFC usando la API nativa de Android (NfcAdapter.ReaderCallback).
 * Reemplaza la dependencia de nfc_manager.
 */
class NfcReaderService(private val activity: Activity) {

    companion object {
        private const val TAG = "NfcReaderService"
        private val BIPWAY_AID = byteArrayOf(
            0xF0.toByte(), 0x01, 0x02, 0x03, 0x04, 0x05, 0x06
        )
    }

    private var nfcAdapter: NfcAdapter? = null
    private var flutterChannel: MethodChannel? = null
    private var readerActive = false
    private val handler = Handler(Looper.getMainLooper())

    fun setChannel(channel: MethodChannel) {
        flutterChannel = channel
    }

    fun isAvailable(): Boolean {
        nfcAdapter = NfcAdapter.getDefaultAdapter(activity)
        return nfcAdapter != null
    }

    fun startReading() {
        if (readerActive) return

        nfcAdapter = NfcAdapter.getDefaultAdapter(activity)
        if (nfcAdapter == null) {
            Log.w(TAG, "NFC no disponible en este dispositivo")
            return
        }

        val readerFlags = NfcAdapter.FLAG_READER_NFC_A or
                NfcAdapter.FLAG_READER_NFC_B or
                NfcAdapter.FLAG_READER_NFC_F or
                NfcAdapter.FLAG_READER_NFC_V

        nfcAdapter!!.enableReaderMode(activity, object : NfcAdapter.ReaderCallback {
            override fun onTagDiscovered(tag: Tag) {
                Log.d(TAG, "Tag descubierto: ${tag.techList.joinToString()}")
                handleTag(tag)
            }
        }, readerFlags, null)

        readerActive = true
        Log.d(TAG, "NFC Reader activado")
    }

    fun stopReading() {
        nfcAdapter?.disableReaderMode(activity)
        readerActive = false
        Log.d(TAG, "NFC Reader desactivado")
    }

    private fun handleTag(tag: Tag) {
        try {
            // Intentar IsoDep primero (HCE / tarjetas inteligentes)
            val isoDep = IsoDep.get(tag)
            if (isoDep != null) {
                isoDep.connect()
                Log.d(TAG, "IsoDep conectado")

                // SELECT AID BipWay
                val selectAid = buildSelectAid(BIPWAY_AID)
                val selectResponse = isoDep.transceive(selectAid)

                if (selectResponse.size >= 2 && selectResponse[selectResponse.size - 2] == 0x90.toByte()) {
                    Log.d(TAG, "AID BipWay seleccionado")

                    // READ BINARY
                    val readCmd = byteArrayOf(0x00.toByte(), 0xB0.toByte(), 0x00.toByte(), 0x00.toByte(), 0x00.toByte())
                    val readResponse = isoDep.transceive(readCmd)

                    if (readResponse.size >= 2 && readResponse[readResponse.size - 2] == 0x90.toByte()) {
                        val data = readResponse.copyOf(readResponse.size - 2)
                        val text = parseNdefText(data)
                        if (text != null) {
                            sendTagToFlutter(text)
                            isoDep.close()
                            return
                        }
                    }

                    // GET DATA como fallback
                    val getDataCmd = byteArrayOf(0x80.toByte(), 0xCA.toByte(), 0x00.toByte(), 0x00.toByte(), 0x00.toByte())
                    val getDataResponse = isoDep.transceive(getDataCmd)

                    if (getDataResponse.size >= 2 && getDataResponse[getDataResponse.size - 2] == 0x90.toByte()) {
                        val data = getDataResponse.copyOf(getDataResponse.size - 2)
                        val text = parseNdefText(data)
                        if (text != null) {
                            sendTagToFlutter(text)
                            isoDep.close()
                            return
                        }
                    }
                }

                isoDep.close()
            } else {
                // Intentar Ndef directo
                val ndef = Ndef.get(tag)
                if (ndef != null) {
                    ndef.connect()
                    val message = ndef.ndefMessage
                    if (message != null) {
                        val records = message.records
                        if (records.isNotEmpty()) {
                            val record = records[0]
                            val payload = record.payload
                            if (payload.isNotEmpty() && payload[0] == 0x02.toByte()) {
                                val text = String(payload.copyOfRange(3, payload.size), Charsets.UTF_8)
                                Log.d(TAG, "NDEF: $text")
                                sendTagToFlutter(text)
                                ndef.close()
                                return
                            }
                        }
                    }
                    ndef.close()
                }
            }

            Log.d(TAG, "No se pudieron leer datos del tag")

        } catch (e: Exception) {
            Log.e(TAG, "Error leyendo tag: ${e.message}")
        }
    }

    private fun sendTagToFlutter(text: String) {
        handler.post {
            flutterChannel?.invokeMethod("onTagRead", text)
        }
    }

    private fun buildSelectAid(aid: ByteArray): ByteArray {
        val cmd = ByteArray(5 + aid.size + 1)
        cmd[0] = 0x00.toByte()
        cmd[1] = 0xA4.toByte()
        cmd[2] = 0x04.toByte()
        cmd[3] = 0x00.toByte()
        cmd[4] = aid.size.toByte()
        System.arraycopy(aid, 0, cmd, 5, aid.size)
        cmd[5 + aid.size] = 0x00.toByte()
        return cmd
    }

    private fun parseNdefText(data: ByteArray): String? {
        try {
            var offset = 0
            while (offset < data.size) {
                val header = data[offset].toInt() and 0xFF
                val tnf = header and 0x07
                val sr = (header shr 4) and 1
                offset++

                val typeLength = data[offset].toInt() and 0xFF
                offset++

                val payloadLength = if (sr == 1) {
                    data[offset].toInt() and 0xFF
                } else {
                    val len = (data[offset].toInt() and 0xFF) shl 24 or
                            (data[offset + 1].toInt() and 0xFF) shl 16 or
                            (data[offset + 2].toInt() and 0xFF) shl 8 or
                            (data[offset + 3].toInt() and 0xFF)
                    offset += 4
                    len
                }
                offset += typeLength

                if (tnf == 0x01 && offset + payloadLength <= data.size) {
                    val payload = data.copyOfRange(offset, offset + payloadLength)
                    if (payload.isNotEmpty() && payload[0] == 0x02.toByte()) {
                        val langLen = payload[0].toInt() and 0x3F
                        val text = String(payload.copyOfRange(2 + langLen, payload.size), Charsets.UTF_8)
                        return text
                    }
                }

                offset += payloadLength
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error parseando NDEF: ${e.message}")
        }
        return null
    }
}
