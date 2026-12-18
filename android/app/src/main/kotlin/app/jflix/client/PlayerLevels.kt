package app.jflix.client

import android.app.Activity
import android.content.Context
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

/** Brightness belongs to this window only. Never write global device settings. */
class PlayerLevels(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val audio by lazy { activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager }
    private var gesture: Int? = null
    private var baseline = 0f
    private var original: Float? = null

    fun restore() {
        gesture = null
        original?.let { previous ->
            val window = activity.window
            window.attributes = window.attributes.apply { screenBrightness = previous }
        }
        original = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "restore") {
            restore()
            return result.success(null)
        }
        if (call.method != "adjust") return result.notImplemented()
        try {
            val id = requireNotNull(call.argument<Int>("id"))
            val delta = requireNotNull(call.argument<Double>("delta")).toFloat().coerceIn(-1f, 1f)
            val first = gesture != id
            gesture = id
            if (call.argument<Boolean>("brightness") == true) {
                val window = activity.window
                val params = window.attributes
                if (first) {
                    if (original == null) original = params.screenBrightness
                    baseline = if (params.screenBrightness >= 0f) params.screenBrightness else
                        Settings.System.getInt(activity.contentResolver, Settings.System.SCREEN_BRIGHTNESS, 128) / 255f
                }
                params.screenBrightness = (baseline + delta).coerceIn(.02f, 1f)
                window.attributes = params
                result.success((params.screenBrightness * 100).roundToInt())
            } else {
                val stream = AudioManager.STREAM_MUSIC
                val low = if (Build.VERSION.SDK_INT >= 28) audio.getStreamMinVolume(stream) else 0
                val high = audio.getStreamMaxVolume(stream)
                check(high > low && !audio.isVolumeFixed)
                val current = audio.getStreamVolume(stream)
                if (first) baseline = (current - low).toFloat() / (high - low)
                val target = low + ((baseline + delta).coerceIn(0f, 1f) * (high - low)).roundToInt()
                if (target != current) audio.setStreamVolume(stream, target, 0)
                result.success(((audio.getStreamVolume(stream) - low) * 100f / (high - low)).roundToInt())
            }
        } catch (e: RuntimeException) {
            gesture = null
            result.error("UNAVAILABLE", "Playback level cannot be adjusted on this device.", null)
        }
    }
}
