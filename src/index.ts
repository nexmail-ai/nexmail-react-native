import { Platform } from 'react-native';
import native from './NativeNexmailPush';
import { toJson, toText } from './values';

/** A push that was tapped. */
export interface NexmailNotification {
  /** Null for a push sent without one, such as a test. */
  messageId: string | null;
  /** Where a tap should go, exactly as it was sent. */
  url: string | null;
  /** The `data` it was sent with. */
  data: Record<string, unknown>;
}

export type NexmailErrorCode =
  | 'invalid_app_key'
  | 'secret_key_in_app'
  | 'invalid_user_id'
  | 'invalid_signature'
  | 'invalid_properties'
  | 'event_refused'
  | 'firebase_not_set_up'
  | 'no_push_token'
  | 'refused';

/**
 * Something to fix in the app or its setup. Being offline is not one: the SDK
 * tries again by itself.
 */
export interface NexmailError {
  code: NexmailErrorCode;
  /** The event that was refused. */
  event: string | null;
  /** Why nexmail refused it. */
  reason: string | null;
}

/** An object. A null removes the property; an undefined one is left out. */
export type NexmailProperties = Record<string, unknown>;

let errorHandler: ((error: NexmailError) => void) | null = null;
let hearsErrors = false;
let stopOpened: (() => void) | null = null;

function report(code: NexmailErrorCode): void {
  errorHandler?.({ code, event: null, reason: null });
}

/** App push through nexmail. Call `initialize` once, where your app starts. */
export const Nexmail = {
  /**
   * @param appKey The app key from your push settings (nxa_...). It is public.
   * @param options.clearsBadge Whether opening the app clears the number on its
   *   icon (iOS). On unless you say otherwise.
   */
  initialize(appKey: string, options: { clearsBadge?: boolean } = {}): void {
    if (!native) {
      if (Platform.OS !== 'web') {
        console.warn(
          'nexmail push is not in this build. Rebuild the app; Expo Go cannot run it, so use a development build.',
        );
      }
      return;
    }
    if (!hearsErrors) {
      hearsErrors = true;
      native.onError((error) => errorHandler?.(error as NexmailError));
    }
    native.initialize(toText(appKey) ?? '', options.clearsBadge ?? true);
  },

  /**
   * Says who uses the app, by your own user ID. Call it after sign-in and at each
   * start while someone is signed in.
   *
   * @param options.signature Hex HMAC-SHA256 of the user ID, made on your server
   *   with the app's signing secret. Never make it in the app.
   * @param options.email Their address, if nexmail should know it. The signature
   *   must then be of the user ID, a newline and the email.
   */
  login(userId: string, options: { signature?: string | null; email?: string | null } = {}): void {
    native?.login(toText(userId) ?? '', toText(options.signature), toText(options.email));
  },

  /** Call it when they sign out: their pushes stop coming to this phone. */
  logout(): void {
    native?.logout();
  },

  /**
   * What you know about whoever uses the app. Properties merge into what is
   * already there, and a null removes one. Call it as often as you like: only a
   * change is sent.
   */
  identify(person: {
    firstName?: string | null;
    lastName?: string | null;
    properties?: NexmailProperties;
  }): void {
    const properties = toJson(person.properties ?? {});
    if (properties === null) return report('invalid_properties');
    native?.identify(toText(person.firstName), toText(person.lastName), properties);
  },

  /**
   * Records something the person did, which can start a flow. It is kept until it
   * has been sent, and what is done before anyone signs in goes to whoever signs
   * in next. Send orders from your server, where they cannot be made up.
   */
  track(name: string, options: { properties?: NexmailProperties; value?: number } = {}): void {
    const properties = toJson(options.properties ?? {});
    const value = options.value ?? null;
    if (properties === null || (value !== null && !Number.isFinite(value))) {
      return report('invalid_properties');
    }
    native?.track(toText(name) ?? '', properties, value);
  },

  /**
   * Asks to show notifications, and says whether they are allowed. The phone shows
   * its question once; after that this is what the person chose.
   */
  async requestPermission(): Promise<boolean> {
    return (await native?.requestPermission()) ?? false;
  },

  /**
   * Runs when a push is tapped. A tap that started the app waits until this is
   * set, so set it once your app can go somewhere. There is one handler at a time.
   *
   * @returns Stops it, so it can be what an effect returns.
   */
  onOpened(handler: (notification: NexmailNotification) => void): () => void {
    if (!native) return () => {};
    stopOpened?.();
    const module = native;
    const subscription = module.onOpened(({ messageId, url, data }) =>
      handler({ messageId, url, data: JSON.parse(data) as Record<string, unknown> }),
    );
    const stop = () => {
      if (stopOpened !== stop) return;
      stopOpened = null;
      module.listen(false);
      subscription.remove();
    };
    stopOpened = stop;
    module.listen(true);
    return stop;
  },

  /** Runs when something needs fixing. Set it before `initialize`. */
  onError(handler: ((error: NexmailError) => void) | null): void {
    errorHandler = handler;
  },
};
