# Building world-scape for Android (Windows, step by step)

This guide assumes you've never built an Android app before. Do sections 1–5 once per computer, section 6 every time you want to try the game on a phone, and section 8 before sending a build to Google Play.

> **Version check first (checked 25 Dec 2026).** Google Play only accepts new apps and updates that target **Android 16 (API 36)** ([Google's rule](https://support.google.com/googleplay/android-developer/answer/11926878), since 31 Aug 2026). From **1 Feb 2027** updates must also support [16 KB memory pages](https://developer.android.com/16kb-page-size).
>
> **Godot 4.4.1 can't meet either rule:** its Android template is built with API 34 and an older NDK. Godot 4.6 and later use API 36 and NDK 29. All our tests pass unchanged on 4.7.2 (level hashes included), and the AdMob plugin we use is tested up to 4.7.2. **[DECIDE]** upgrade to 4.7.2 before the first upload. Until then this guide and the preset (API 35) are fine for trying the game on your own phone, not for Google Play.

---

## 1. Install the tools (once per computer)

1. **Godot 4.4.1** (the standard build, not .NET), from godotengine.org. Keep the exe somewhere permanent, e.g. `C:\Tools\Godot\`.
2. **Export templates 4.4.1.** Open the Godot editor, then go to **Editor → Manage Export Templates → Download and Install**. They must match the editor version exactly.
3. **Java (JDK 17).** Install OpenJDK 17 (e.g. *Eclipse Temurin 17* from adoptium.net, Windows x64 `.msi`). Tick "Set JAVA_HOME" in the installer. It usually goes to `C:\Program Files\Eclipse Adoptium\jdk-17...`.
4. **Android SDK.** The easy way is to install **Android Studio**, open *More Actions → SDK Manager*, and tick:
   - *SDK Platforms:* Android 15 (API 35). Also tick the API level Play currently requires, if that's higher.
   - *SDK Tools:* Android SDK Build-Tools (35.x), Android SDK Platform-Tools, Android SDK Command-line Tools (latest), CMake, NDK (Side by side).

   The SDK lands in `C:\Users\<you>\AppData\Local\Android\Sdk`.
   *No-Android-Studio way:* download only the "Command line tools" zip, unzip it into `Sdk\cmdline-tools\latest\`, then run:
   ```
   sdkmanager "platform-tools" "build-tools;35.0.0" "platforms;android-35" "cmdline-tools;latest"
   ```
   Godot's docs page *Exporting for Android* (pick the 4.4 version) lists the exact package versions. Follow it if it differs from this list.

## 2. Tell Godot where the tools are

**Editor → Editor Settings → Export → Android:**
- **Java SDK Path:** the JDK 17 folder (e.g. `C:\Program Files\Eclipse Adoptium\jdk-17.0.x-hotspot`)
- **Android SDK Path:** `C:\Users\<you>\AppData\Local\Android\Sdk`
- **Debug Keystore:** Godot normally creates one for you the first time (leave the defaults: user `androiddebugkey`, password `android`). If the field stays empty, make one yourself:
  ```
  keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android -keystore debug.keystore -storepass android -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
  ```
  `keytool` is in the JDK's `bin` folder. Put `debug.keystore` outside the repo and point the setting at it.

## 3. Install the Android build template (once per checkout)

Our preset uses the **Gradle build**. We need it to set the target SDK and for the AdMob plugin.

In the editor, open **Project → Install Android Build Template…**. This creates `game/android/`. That folder is git-ignored, so every checkout installs its own. Re-install it whenever you upgrade Godot.

## 4. (Optional) The AdMob plugin: real ads

Without the plugin the game still builds and runs:
- **Debug builds** show a fake 3-second "Ad playing…" screen, so testers can try the ad buttons.
- **Release builds** hide every ad button.

`core/ads.gd` switches to real AdMob automatically once the plugin is installed.

1. In the editor, open **AssetLib** and search **"AdMob"** by *Poing Studios* (`godot-admob-plugin`). Install it into `addons/`. Our code was checked against **v5.1.0** (Godot 4.4 to 4.7.2).
2. **Project → Project Settings → Plugins:** enable *AdMob*. If the Android part doesn't download by itself, use *Project → Tools → AdMob Manager → Android → Download & Install*.
3. **AdMob App ID:** *Project Settings → AdMob → General → Android → App Id*. It starts as Google's test id, which is right until we have our own.
4. In `game/core/ads.gd`, `AdMobAdapter.REWARDED_UNIT_ANDROID` holds Google's **test** rewarded unit. **[DECIDE]** Create our own AdMob account, app and *rewarded* ad unit, then swap in the real ids just before release. Never tap your own live ads, because AdMob can ban the account.
5. **Consent (EEA, UK, Switzerland):** the game asks Google at every start whether the player needs a consent message, shows it if so, and requests no ad before the answer (`game/core/ad_consent.gd`). Settings then shows a **Privacy choices** button to change the answer. The message itself is written in *AdMob → Privacy & messaging → European regulations*: create it for our app and publish it. **Until it's published, players there get no ads.**
6. **First test on a phone** (`adb logcat -s godot`):
   - `Ads: provider = ADMOB` means the plugin was found.
   - A test ad opens from "Hint: watch ad", gives the reward when watched, and gives nothing when closed early.
   - With the phone in airplane mode the ad buttons are hidden, and they come back after about 30 seconds online.

## 5. Release keystore (once per app, keep it forever)

Google Play needs every upload signed with **your** key.

```
keytool -v -genkey -keystore world-scape-upload.keystore -alias worldscape -keyalg RSA -keysize 2048 -validity 10000
```

- Store it **outside the repo** (e.g. `D:\keys\`). `.gitignore` blocks `*.keystore`/`*.jks` as a safety net, but don't rely on that.
- **Back it up** in two places (e.g. a password manager plus an encrypted USB stick), together with its passwords and alias.
- Turn on **Play App Signing** when you create the app (it's the default). Google then keeps the real app-signing key and yours is only the *upload key*. If you lose an upload key, Google support can reset it. Without Play App Signing, a lost key means you can never update the app again.
- In **Project → Export → Android → Keystore → Release**, enter the path, alias and password. Godot saves these in `game/.godot/export_credentials.cfg`, which is git-ignored, so they never reach the repo. **Never** put them in `export_presets.cfg`.

## 6. Build and try it on your phone

1. **Phone:** *Settings → About phone →* tap **Build number** 7 times. Then *Settings → System → Developer options →* turn on **USB debugging**. Plug in the phone and accept the "Allow USB debugging?" prompt.
2. Check the phone is visible (`adb` is in `Sdk\platform-tools`):
   ```
   adb devices
   ```
3. **Fastest:** with the phone plugged in, press the small **Android icon** (Remote Deploy) at the top right of the Godot editor. It builds, installs and starts the game.
4. **Or build an APK:** go to **Project → Export… → Android → Export Project** and untick *Export With Debug* for a release build. The preset writes to `build/android/world-scape.apk`. Then:
   ```
   adb install -r build\android\world-scape.apk
   adb logcat -s godot        # see the game's print() / errors
   ```

The **Windows Desktop** preset builds `build/windows/world-scape.exe` for PC playtests. It needs no extra tools, only the export templates.

## 7. Before each upload

- Run the release check. It lists what is still a placeholder (package name, Android version, ad ids, privacy link…):
  ```
  godot --path game --headless -s res://tools/release_check.gd
  ```
- Bump **version/code** (an integer that must go up on every upload: 1, 2, 3…) and **version/name** (what players see: 0.1.0, 0.1.1…) in the Android preset.
- Set **gradle_build/export_format** to **AAB** (Play only accepts `.aab`). Keep APK for sideloading.
- **[DECIDE] package name.** `com.example.worldscape` is a placeholder. Pick the real one (e.g. `com.<yourstudio>.<game>`) **before the first upload**: it can never change afterwards.
- Use real AdMob ids (section 4). Put the privacy policy URL in `game/core/app_info.gd` (Settings links to it) and check that the page opens.

## 8. Google Play Console

1. **Developer account:** a one-time US$25 fee, plus identity verification. Choose *personal* or *organisation* **[DECIDE]**. Verification is also what [registers our package name](https://support.google.com/googleplay/android-developer/answer/16984799); Google does that part by itself for Play apps.
2. **New personal accounts must run a closed test first:** [at least 12 testers, opted in for 14 days in a row](https://support.google.com/googleplay/android-developer/answer/14151465), before you can apply for production. A tester who leaves and comes back starts again from day 1, so invite 15 to 20. When you apply, Google asks how you found testers, what they said and what you changed, so **keep notes of their feedback**. The review usually takes up to 7 days. Allow about 4 weeks from the first closed-test build to launch.
3. **App content** (Policy → App content):
   - **Privacy policy:** a public URL (see `docs/PRIVACY_POLICY.md`; host it on GitHub Pages, a Google Site, etc.).
   - **Ads:** "Yes, my app contains ads" if AdMob is on.
   - **Data safety form:** with ads off, the game collects nothing and only saves on the device. With AdMob on, answer from this table, based on [Google's own list for its ad SDK](https://developers.google.com/admob/android/privacy/play-data-disclosure). Read that page again on the day, because it follows the SDK version.

     | Data type in the form | What it is | Collected | Shared |
     |---|---|---|---|
     | Approximate location | estimated from the IP address | yes | yes |
     | App interactions | app launches, taps, video views | yes | yes |
     | Crash logs, Diagnostics | app and SDK performance | yes | yes |
     | Device or other IDs | advertising ID, app set ID | yes | yes |

     Purposes for all four: *Advertising or marketing*, *Analytics*, *Fraud prevention, security and compliance*. Encrypted in transit: **yes**. The game has no accounts.
   - **Advertising ID:** "Yes", used for advertising, if AdMob is on.
   - **Content rating:** fill in the IARC questionnaire. A cozy puzzle game with no violence should come out as *Everyone / PEGI 3*.
   - **Target audience and content:** **this is a big decision.** See *Families policy* in `docs/PRIVACY_POLICY.md`.
4. **Store listing:** text, icon (512×512), feature graphic (1024×500) and screenshots. See `docs/STORE_LISTING.md`.
5. Upload the `.aab` to **Testing → Closed testing**, add testers by email list or Google Group, and share the opt-in link.

## Troubleshooting

| Problem | Fix |
|---|---|
| "No export template found" | Editor → Manage Export Templates → install 4.4.1 |
| "A valid Java SDK path is required" | Editor Settings → Export → Android → Java SDK Path (JDK 17) |
| "Missing platform-tools / build-tools" | Install them in the SDK Manager (section 1) |
| "Android build template not installed" | Project → Install Android Build Template… |
| Gradle fails after a Godot upgrade | Delete `game/android/` and install the template again |
| App installs but shows a black screen | `adb logcat -s godot` and look for script errors |
| `ADMOB` found, but the ad buttons never show | Look for `Ads: consent:` in the log. In Europe the consent message must be published in AdMob (section 4) |
| `Ads: provider = STUB` on a phone | Debug build without the AdMob plugin: expected |
