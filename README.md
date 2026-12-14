# nexmail push for React Native

App push through nexmail, for React Native and Expo. React Native 0.81 and later
with the New Architecture, Expo SDK 54 and later, iOS 15.1 and later, Android 7
and later.

Not released yet: the package is not published, and push is not open to every
nexmail account.

## Set up

1. In nexmail, open the brand's Sending settings, add your app under App push, and
   upload your Apple push key and Firebase files. Copy the app key (`nxa_...`).
2. Install the package and add the Push Notifications capability:

   **Expo:** `npx expo install @nexmail/react-native-push`, then in `app.json`:

   ```json
   { "expo": { "plugins": ["@nexmail/react-native-push"] } }
   ```

   Make a new development build. Expo Go cannot run the package.

   **React Native without Expo:** `npm install @nexmail/react-native-push`, then run
   `pod install` if your app uses CocoaPods. In Xcode, under Signing &
   Capabilities, add Push Notifications.

3. Start it in your app's entry file, outside any component:

```ts
import { Nexmail } from '@nexmail/react-native-push';

Nexmail.onError((error) => console.warn('nexmail', error));
Nexmail.initialize('nxa_...');
```

There is nothing else to do in native code: no app delegate changes on iOS, and no
`google-services.json` or Gradle plugin on Android.

Once your app can go somewhere, say what a tap does. One that started the app waits
for this:

```tsx
useEffect(
  () =>
    Nexmail.onOpened((push) => {
      // Go to push.url, or use push.data.
    }),
  [],
);
```

Then ask for permission where it makes sense:

```ts
const allowed = await Nexmail.requestPermission();
```

## People

```ts
Nexmail.login(user.id, { signature }); // after sign-in, and at each start
Nexmail.logout(); // at sign-out
```

`signature` proves that this person really is that user. The app key is public, so
without one, anyone could log in with someone else's user ID and get their pushes.
Your server makes it when the person signs in and returns it with your own sign-in
response: the hex HMAC-SHA256 of the user ID, with the app's signing secret. Never
make it in the app.

On your server:

```js
// Node.js
const signature = crypto
  .createHmac('sha256', process.env.NEXMAIL_PUSH_SIGNING_SECRET)
  .update(userId) // or `${userId}\n${email}` when the app passes the email
  .digest('hex');
```

```python
# Python
signature = hmac.new(secret.encode(), user_id.encode(), hashlib.sha256).hexdigest()
```

Both work offline: the latest one is sent when the phone is back.

If nexmail should know their email, pass `email` too. The signature must then be of
the user ID, a newline and the email.

## What they do

```ts
Nexmail.identify({ firstName: 'Ana', lastName: 'Silva', properties: { plan: 'pro' } });
Nexmail.track('Workout Finished', { properties: { minutes: 32 } });
```

`login` says who the person is; `identify` adds what you know about them, so it takes
no user ID. Properties merge into what is there, a null removes one, and only a
change is sent, so you can call it at each start. `track` records an event, which
can start a flow.

Both are kept on the phone until they are sent, for up to 7 days and 500 events.
What is done before anyone signs in goes to whoever signs in next. Anything an app
says can be faked by someone determined, so send orders from your server; nexmail
refuses them from an app.

## Set up with a coding agent

Paste this into your agent, with your app key:

```text
Add nexmail push to this app. Read the README of @nexmail/react-native-push (github.com/nexmail-ai/nexmail-react-native) first and follow it.
My app key is nxa_...

- Install the package. In an Expo app add its config plugin; otherwise add the
  Push Notifications capability in Xcode. Change nothing else in native code.
- Start it in the app's entry file, outside any component.
- Add no google-services.json and no Firebase package.
- On the server, return a push signature with the sign-in response: the hex
  HMAC-SHA256 of the user ID, with the secret in NEXMAIL_PUSH_SIGNING_SECRET.
  Never put that secret, or an API key (nxm_...), in the app.
- Call login after sign-in and at each start while signed in, and logout at
  sign-out.
- In onOpened, send the push's url through this app's own navigation.
- Ask for permission at a moment that makes sense, not at first launch.
- Print onError, and tell me what I still have to do by hand.
```

## Icon on Android, with Expo

Android shows the icon as a white shape. Give the plugin one made for that, a PNG
of 96 by 96 pixels, white on a clear background:

```json
["@nexmail/react-native-push", { "androidIcon": "./assets/push-icon.png" }]
```

## More

The [iOS](https://github.com/nexmail-ai/nexmail-ios) and
[Android](https://github.com/nexmail-ai/nexmail-android) SDKs do the work. Their
READMEs cover images on iOS, the notification icon on Android, an app that already
uses Firebase Cloud Messaging, and what is sent to nexmail.
