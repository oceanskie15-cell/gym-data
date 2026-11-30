# Gym Data – security setup (do these in order)

## What was wrong, and what is already fixed in the code

| Problem | Fix |
|---|---|
| **No Firestore rules in the repo.** The "admin only" check lived only in the app's JavaScript, so anyone with a Firebase login could read/edit every customer, grant themselves a paid plan, or un-block themselves. | `firestore.rules` – enforced on Google's servers: admin = verified admin e-mail; users only touch their own data; users can't edit `paidUntil` / `blocked`; trial members capped at 10; blocked/expired users can't write. |
| APK was a **debug build** (debuggable) signed with a **public key** (`debug.keystore`, password `android`). Anyone could build an APK that Android accepts as an update to your app. | Release build, signed by `apksigner` with **v2 + v3 signatures**; the build fails if v3 is missing. Use your own private key (step 4). |
| Self-updater accepted any `https://` URL. | Only your GitHub releases URL; redirect target must be GitHub. |
| E-mail/password sign-up needed no verification, and a 6-character password was allowed. | Must verify e-mail (Google users are already verified); password ≥ 8 characters. |
| `.gitignore` didn't protect `.env`, keystores, etc. | Added. |

## About "hide my API keys"
There are **no server secrets** in this repo (no `.env`, no `process.env`, no private keys). The values in
`www/index.html` and `google-services.json` (`AIza…`, project id, app id) are Firebase *client identifiers*:
Google designs them to ship inside every app, and they can't be hidden from anyone who unzips the APK.
What protects you is (1) the Firestore rules above, (2) restricting the keys, (3) App Check. Never put a
*service-account* key, Admin SDK key, or payment-gateway secret in this app.

## About "hide my admin route"
The admin screen isn't a URL; it's a panel inside the same page, and it is already hidden for everyone but the admin.
Hiding UI never secures anything – the rules in `firestore.rules` do. A non-admin who forces the panel open
sees nothing, because the server refuses to return customer data.

## Steps you must do (I can't do these for you)

1. **Publish the rules.** Firebase console → Firestore Database → Rules → paste `firestore.rules` → *Publish*.
   Test in the *Rules Playground* (e.g. simulate a normal user reading `subscriptions/<someone else's uid>` → should be denied).
   These rules were written without being able to run the Firebase emulator, so please test before relying on them.
2. **Restrict your API keys.** Google Cloud console → APIs & Services → Credentials:
   - key `AIzaSyD0…` (Android): *Application restrictions → Android apps* → add `com.gymdata.app` + SHA-1.
   - key `AIzaSyDK…` (web, in `index.html`): *API restrictions → Restrict key* → only Identity Toolkit API, Token Service API, Cloud Firestore API. (Don't use HTTP-referrer restriction – the app's WebView doesn't send a normal website referrer and it can break sign-in.)
3. **Firebase console settings.** Authentication → Settings: turn on *Email enumeration protection*; set a *Password policy* (min 8, require mixed). Authentication → Settings → Authorized domains: remove anything you don't use. Consider **App Check** (enforce for Firestore + Auth) once everything works.
4. **Use your own signing key (this is what makes v3 meaningful).**
   `bash scripts/setup-signing.sh` (needs Java + Android build-tools). It creates a private key and a v3 *rotation lineage* so people who already installed the app can still update. Add the 5 GitHub secrets it names, add the new SHA-1 in Firebase (Project settings → your Android app) and download the new `google-services.json` into the repo. Then delete `signing-secrets/`, keep an offline backup of the `.jks`, and later remove `debug.keystore` from the repo. Until the secrets exist the build still works, but signs with the public debug key and prints a warning.
5. **If this repo is public**, rotate nothing for Firebase keys (they're public by design) but don't add anything secret. Consider making the repo private; the in-app updater then needs a different download source.

## Behaviour changes users will notice
- Existing e-mail/password users who never verified their e-mail get a verification link the next time they sign in and must verify once. (Switch off with `REQUIRE_VERIFIED=false` in `www/index.html` – and remove `verified()` checks in the rules.)
- The 10-member trial limit and the 7-day trial are now enforced server-side. If you change `TRIAL_DAYS` or the admin e-mail in `index.html`, change them in `firestore.rules` too.
- The first build with the new signing key must be installed by existing users through the in-app updater (works on Android 9+, which is your minSdk).
