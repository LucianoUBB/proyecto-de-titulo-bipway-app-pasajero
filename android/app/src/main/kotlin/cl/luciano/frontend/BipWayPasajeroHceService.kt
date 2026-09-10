package cl.luciano.frontend

import android.nfc.cardemulation.HostApduService
import android.os.Bundle
import android.util.Log
import java.util.Arrays

/**
 * Servicio HCE para el pasajero BipWay.
 * Emite datos por NFC para que el validador lo lea.
 */
class BipWayPasajeroHceService : HostApduService() {

    companion object {
        private const val TAG = "BipWayPasajeroHCE"

        private val AID = byteArrayOf(
            0xF0.toByte(), 0x01, 0x02, 0x03, 0x04, 0x05, 0x06
        )

        private val SW_SUCCESS = byteArrayOf(0x90.toByte(), 0x00)
        private val SW_NOT_FOUND = byteArrayOf(0x6A.toByte(), 0x82.toByte())
        private val SW_WRONG_LENGTH = byteArrayOf(0x67.toByte(), 0x00.toByte())

        var payload: String = "BipWay|00.000.000-0|T0"
            private set
        var isEmulating: Boolean = false
            private set

        fun setPayload(rutUsuario: String) {
            val timestamp = System.currentTimeMillis() / 1000
            payload = "BipWay|$rutUsuario|T$timestamp"
            Log.d(TAG, "Payload configurado: $payload")
        }

        fun setRawPayload(data: String) {
            payload = data
            Log.d(TAG, "Payload raw configurado: $payload")
        }

        fun clearPayload() {
            payload = "BipWay|00.000.000-0|T0"
            Log.d(TAG, "Payload reiniciado a valor por defecto")
        }
    }

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "HCE Pasajero creado. Payload: $payload")
    }

    override fun onDestroy() {
        isEmulating = false
        Log.d(TAG, "HCE Pasajero destruido")
        super.onDestroy()
    }

    override fun processCommandApdu(commandApdu: ByteArray?, extras: Bundle?): ByteArray? {
        if (commandApdu == null || commandApdu.size < 4) {
            return SW_WRONG_LENGTH
        }

        val cla = commandApdu[0].toInt() and 0xFF
        val ins = commandApdu[1].toInt() and 0xFF
        val p1 = commandApdu[2].toInt() and 0xFF
        val p2 = commandApdu[3].toInt() and 0xFF

        Log.d(TAG, "APDU: CLA=${String.format("%02X", cla)} INS=${String.format("%02X", ins)}")

        if (cla == 0x00 && ins == 0xA4 && p1 == 0x04 && p2 == 0x00) {
            return handleSelectAid(commandApdu)
        }

        if (cla == 0x00 && ins == 0xB0) {
            return handleReadBinary(commandApdu)
        }

        if (cla == 0x80 && ins == 0xCA) {
            return handleGetData()
        }

        return SW_NOT_FOUND
    }

    private fun handleSelectAid(commandApdu: ByteArray): ByteArray {
        if (commandApdu.size < 7) return SW_WRONG_LENGTH
        val aidLength = commandApdu[4].toInt() and 0xFF
        if (5 + aidLength > commandApdu.size) return SW_WRONG_LENGTH
        val receivedAid = Arrays.copyOfRange(commandApdu, 5, 5 + aidLength)

        return if (receivedAid.contentEquals(AID)) {
            isEmulating = true
            Log.d(TAG, "AID BipWay Pasajero seleccionado. Payload: $payload")
            SW_SUCCESS
        } else {
            SW_NOT_FOUND
        }
    }

    private fun handleReadBinary(commandApdu: ByteArray): ByteArray {
        val p1 = commandApdu[2].toInt() and 0xFF
        val p2 = commandApdu[3].toInt() and 0xFF
        val offset = (p1 shl 8) or p2

        val ndefMessage = buildNdefMessage()

        if (offset >= ndefMessage.size) return SW_SUCCESS

        var le = if (commandApdu.size > 4) {
            val lastByte = commandApdu[commandApdu.size - 1].toInt() and 0xFF
            if (lastByte == 0) 256 else lastByte
        } else {
            256
        }

        val available = ndefMessage.size - offset
        val toRead = minOf(le, available)

        val response = ByteArray(toRead + 2)
        System.arraycopy(ndefMessage, offset, response, 0, toRead)
        System.arraycopy(SW_SUCCESS, 0, response, toRead, 2)
        return response
    }

    private fun handleGetData(): ByteArray {
        val ndefMessage = buildNdefMessage()
        val response = ByteArray(ndefMessage.size + 2)
        System.arraycopy(ndefMessage, 0, response, 0, ndefMessage.size)
        System.arraycopy(SW_SUCCESS, 0, response, ndefMessage.size, 2)
        return response
    }

    private fun buildNdefMessage(): ByteArray {
        val payloadBytes = payload.toByteArray(Charsets.UTF_8)
        val languageCode = "en"
        val languageBytes = languageCode.toByteArray(Charsets.US_ASCII)
        val textPayloadSize = 1 + languageBytes.size + payloadBytes.size

        val record = ByteArray(4 + 1 + textPayloadSize)
        record[0] = (0x80 or 0x40 or 0x10 or 0x01).toByte()
        record[1] = 0x01
        record[2] = textPayloadSize.toByte()
        record[3] = 0x54
        record[4] = languageBytes.size.toByte()
        System.arraycopy(languageBytes, 0, record, 5, languageBytes.size)
        System.arraycopy(payloadBytes, 0, record, 5 + languageBytes.size, payloadBytes.size)

        return record
    }

    override fun onDeactivated(reason: Int) {
        isEmulating = false
        Log.d(TAG, "HCE Pasajero desactivado")
    }
}
