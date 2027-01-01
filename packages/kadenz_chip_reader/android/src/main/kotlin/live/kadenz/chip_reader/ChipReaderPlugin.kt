package live.kadenz.chip_reader

import android.app.Activity
import android.content.Context
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.tech.IsoDep
import android.nfc.tech.MifareUltralight
import android.nfc.tech.NfcA
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Reader mode for as long as the door is open. Everything but [onTagDiscovered]
 * runs on the main thread. Android itself ends reader mode when the activity
 * leaves the foreground and takes it up again when it comes back.
 */
class ChipReaderPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    NfcAdapter.ReaderCallback {
    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var activity: Activity? = null
    private var wanted = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "kadenz_scanner/chips").also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "radio" -> result.success(radio())
            "start" -> {
                wanted = true
                enable()
                result.success(null)
            }
            "stop" -> {
                wanted = false
                disable()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun adapter(): NfcAdapter? = context?.let { NfcAdapter.getDefaultAdapter(it) }

    private fun radio(): String {
        val adapter = adapter() ?: return "none"
        return if (adapter.isEnabled) "ready" else "off"
    }

    private fun enable() {
        val activity = activity ?: return
        if (activity.isDestroyed) return
        try {
            adapter()?.enableReaderMode(
                activity,
                this,
                NfcAdapter.FLAG_READER_NFC_A or
                    NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK or
                    NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS,
                null,
            )
        } catch (e: UnsupportedOperationException) {
            // No NFC in this phone: radio() says so as well.
        }
    }

    private fun disable() {
        val activity = activity ?: return
        if (activity.isDestroyed) return
        try {
            adapter()?.disableReaderMode(activity)
        } catch (e: UnsupportedOperationException) {
            // See enable().
        }
    }

    /** Called on a binder thread. */
    override fun onTagDiscovered(tag: Tag) {
        // The kind first: the number of anything else is not even looked at.
        val number = if (isUltralight(tag)) tag.id?.takeIf(::isNumber) else null
        main.post {
            if (wanted) channel?.invokeMethod("tap", number)
        }
    }

    /**
     * NTAG21x and MIFARE Ultralight. Bank cards, identity cards and phones have
     * ISO-DEP; other cards of the maker have another SAK or ATQA. Not every
     * phone knows the technology MifareUltralight, but every one knows NfcA.
     */
    private fun isUltralight(tag: Tag): Boolean {
        if (IsoDep.get(tag) != null) return false
        if (MifareUltralight.get(tag) != null) return true
        val nfcA = NfcA.get(tag) ?: return false
        return nfcA.sak.toInt() == 0 && nfcA.atqa.contentEquals(ATQA_ULTRALIGHT)
    }

    /** Seven bytes, the first one of the maker NXP. */
    private fun isNumber(id: ByteArray) = id.size == 7 && id[0] == 0x04.toByte()

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        if (wanted) enable()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onDetachedFromActivity() {
        disable()
        activity = null
    }

    private companion object {
        /** 0x0044, the low byte first as it comes from the chip. */
        val ATQA_ULTRALIGHT = byteArrayOf(0x44, 0x00)
    }
}
