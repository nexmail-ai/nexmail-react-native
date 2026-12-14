package ai.nexmail.reactnative

import ai.nexmail.push.Nexmail
import ai.nexmail.push.NexmailError
import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.ReadableMap
import org.json.JSONArray
import org.json.JSONObject

/** Passes calls between JavaScript and the Android SDK. */
class NexmailPushModule(context: ReactApplicationContext) : NativeNexmailPushSpec(context) {
    private var listens = false

    override fun getName() = NAME

    override fun initialize(appKey: String, clearsBadge: Boolean) {
        Nexmail.onError { emitOnError(describe(it)) }
        Nexmail.initialize(reactApplicationContext, appKey)
    }

    override fun login(userId: String, signature: String?, email: String?) = Nexmail.login(userId, signature, email)

    override fun logout() = Nexmail.logout()

    override fun identify(firstName: String?, lastName: String?, properties: String) =
        Nexmail.identify(firstName, lastName, map(JSONObject(properties)))

    override fun track(name: String, properties: String, value: Double?) =
        Nexmail.track(name, map(JSONObject(properties)), value)

    override fun requestPermission(promise: Promise) =
        Nexmail.requestPermission(reactApplicationContext.currentActivity ?: reactApplicationContext) {
            promise.resolve(it)
        }

    override fun listen(on: Boolean) {
        listens = on
        if (!on) return Nexmail.onOpened(null)
        Nexmail.onOpened { notification ->
            emitOnOpened(
                body(
                    "messageId" to notification.messageId,
                    "url" to notification.url,
                    "data" to notification.data.toString(),
                ),
            )
        }
    }

    /** JavaScript reloads: a tap from here on waits for the next one. */
    override fun invalidate() {
        Nexmail.onError(null)
        if (listens) listen(false)
        super.invalidate()
    }

    private fun describe(error: NexmailError): ReadableMap = when (error) {
        is NexmailError.EventRefused -> error("event_refused", error.name, error.code)
        is NexmailError.Refused -> error("refused", reason = error.code)
        NexmailError.InvalidAppKey -> error("invalid_app_key")
        NexmailError.SecretKeyInApp -> error("secret_key_in_app")
        NexmailError.InvalidUserId -> error("invalid_user_id")
        NexmailError.InvalidSignature -> error("invalid_signature")
        NexmailError.InvalidProperties -> error("invalid_properties")
        NexmailError.FirebaseNotSetUp -> error("firebase_not_set_up")
        NexmailError.NoPushToken -> error("no_push_token")
    }

    private fun error(code: String, event: String? = null, reason: String? = null) =
        body("code" to code, "event" to event, "reason" to reason)

    private fun body(vararg values: Pair<String, String?>): ReadableMap =
        Arguments.createMap().apply { values.forEach { (key, value) -> putString(key, value) } }

    private fun map(json: JSONObject): Map<String, Any?> = json.keys().asSequence().associateWith { plain(json.get(it)) }

    private fun plain(value: Any): Any? = when (value) {
        JSONObject.NULL -> null
        is JSONObject -> map(value)
        is JSONArray -> List(value.length()) { plain(value.get(it)) }
        else -> value
    }

    companion object {
        const val NAME = "NexmailPush"
    }
}
