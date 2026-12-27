package com.thanhbk.presence_location

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The Dart side of [PresenceLocationService]. Every Flutter engine has its own instance (the push
 * messages' background engine too); the service belongs to the one that started it.
 */
class PresenceLocationPlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {
    private lateinit var context: Context
    private lateinit var methods: MethodChannel
    private lateinit var events: EventChannel
    private var sink: EventChannel.EventSink? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        methods = MethodChannel(binding.binaryMessenger, "presence_location")
        methods.setMethodCallHandler(this)
        events = EventChannel(binding.binaryMessenger, "presence_location/events")
        events.setStreamHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
        sink = null
        // Nobody listens any more: no service may outlive its engine.
        PresenceLocationService.stop(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start", "setMode" -> {
                val config = configOf(call)
                if (config == null) {
                    result.error("bad_args", "${call.method}: missing or wrong arguments", null)
                    return
                }
                if (call.method == "start") {
                    PresenceLocationService.start(context, this, config)
                } else {
                    PresenceLocationService.setConfig(this, config)
                }
                result.success(null)
            }
            "stop" -> {
                PresenceLocationService.stop(this)
                result.success(null)
            }
            "prompt" -> {
                val title = call.argument<String>("title")
                val body = call.argument<String>("body")
                if (title == null || body == null) {
                    result.error("bad_args", "prompt: missing title or body", null)
                    return
                }
                PresenceNotifications.prompt(context, title, body)
                result.success(null)
            }
            "done" -> {
                FixWakeLock.done()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    /** Sends [event] to Dart; false when nobody listens. Main thread only. */
    internal fun emit(event: Map<String, Any?>): Boolean {
        val to = sink ?: return false
        to.success(event)
        return true
    }

    private fun configOf(call: MethodCall): PresenceConfig? {
        val interval = call.argument<Number>("intervalMs")?.toLong() ?: return null
        val priority = priorityOf(call.argument<String>("priority")) ?: return null
        if (interval <= 0) return null
        return PresenceConfig(
            intervalMs = interval,
            minDistanceM = call.argument<Number>("minDistanceM")?.toFloat() ?: 0f,
            priority = priority,
            title = call.argument<String>("title") ?: return null,
            body = call.argument<String>("body") ?: return null,
            stopLabel = call.argument<String>("stopLabel") ?: return null,
            channelName = call.argument<String>("channelName") ?: return null,
        )
    }
}
