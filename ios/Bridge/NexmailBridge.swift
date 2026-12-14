import Foundation
import NexmailPush

/// The iOS SDK in types Objective-C knows. React Native calls from its own thread;
/// everything here moves to the main one, in order.
@objc(NexmailBridge)
public final class NexmailBridge: NSObject {
    /// Before JavaScript runs, so the tap that started the app waits for it.
    @objc public static func launched() {
        MainActor.assumeIsolated { Nexmail.attach(picksUpToken: true) }
    }

    @objc public static func initialize(
        appKey: String, clearsBadge: Bool, onError: @escaping ([String: Any]) -> Void
    ) {
        main {
            Nexmail.onError = { onError(describe($0)) }
            Nexmail.initialize(appKey: appKey, clearsBadge: clearsBadge)
        }
    }

    @objc public static func login(userId: String, signature: String?, email: String?) {
        main { Nexmail.login(userId: userId, signature: signature, email: email) }
    }

    @objc public static func logout() {
        main { Nexmail.logout() }
    }

    @objc public static func identify(firstName: String?, lastName: String?, properties: String) {
        main { Nexmail.identify(firstName: firstName, lastName: lastName, properties: object(properties)) }
    }

    @objc public static func track(name: String, properties: String, value: NSNumber?) {
        main { Nexmail.track(name, properties: object(properties), value: value?.doubleValue) }
    }

    @objc public static func requestPermission(_ done: @escaping (Bool) -> Void) {
        Task { @MainActor in done(await Nexmail.requestPermission()) }
    }

    @objc public static func listen(_ onOpened: (([String: Any]) -> Void)?) {
        main {
            guard let onOpened else { return Nexmail.onOpened(nil) }
            Nexmail.onOpened { notification in
                let data = (try? JSONSerialization.data(withJSONObject: notification.data)) ?? Data("{}".utf8)
                onOpened([
                    "messageId": notification.messageId ?? NSNull(),
                    "url": notification.url ?? NSNull(),
                    "data": String(decoding: data, as: UTF8.self),
                ])
            }
        }
    }

    private static func main(_ run: @escaping @MainActor () -> Void) {
        DispatchQueue.main.async { MainActor.assumeIsolated(run) }
    }

    private static func object(_ json: String) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any] ?? [:]
    }

    private static func describe(_ error: NexmailError) -> [String: Any] {
        func body(_ code: String, event: String? = nil, reason: String? = nil) -> [String: Any] {
            ["code": code, "event": event ?? NSNull(), "reason": reason ?? NSNull()]
        }
        switch error {
        case .invalidAppKey: return body("invalid_app_key")
        case .secretKeyInApp: return body("secret_key_in_app")
        case .invalidUserId: return body("invalid_user_id")
        case .invalidSignature: return body("invalid_signature")
        case .invalidProperties: return body("invalid_properties")
        case .eventRefused(let name, let code): return body("event_refused", event: name, reason: code)
        case .refused(let code): return body("refused", reason: code)
        case .noPushToken: return body("no_push_token")
        }
    }
}
