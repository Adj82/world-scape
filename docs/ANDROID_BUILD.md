# Building world-scape for Android (Windows, step by step)

This guide assumes you've never built an Android app before. Do sections 1–5 once per computer, section 6 every time you want to try the game on a phone, and section 8 before sending a build to Google Play.

> **Version check first.** We're on **Godot 4.4.1**. Google Play makes every new app and update target a recent Android API level. Our preset targets **API 35**, which was the requirement from 31 Aug 2025. Google usually raises the bar each August, so **by late 2026 it may be API 36**. Before every release, check *Play Console → Policy status → Target API level*. If Play wants a level our Godot version can't target, the simplest fix is to upgrade to the newest Godot 4.x stable. It updates the Android template for us, and our project should open in it with no changes. **[DECIDE]** whether to upgrade Godot before launch.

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

1. In the editor, open **AssetLib** and search **"AdMob"** by *Poing Studios* (`godot-admob-plugin`). Pick the version for Godot 4.4 and install it into `addons/`.
2. **Project → Project Settings → Plugins:** enable *AdMob*.
3. Follow the plugin's README to download its **Android** part and to set the **AdMob App ID**. Use Google's test App ID `ca-app-pub-3940256099942544~3347511713` until we have our own.
4. In `game/core/ads.gd`, `AdMobAdapter.REWARDED_UNIT_ANDROID` holds Google's **test** rewarded unit. **[DECIDE]** Create our own AdMob account, app and *rewarded* ad unit, then swap in the real ids just before release. Never tap your own live ads, because AdMob can ban the account.
5. Check that the plugin's class names match what `ads.gd` looks up (`MobileAds`, `RewardedAdLoader`, …). The adapter was written against the plugin's documented API, so check it on the first real device test: the log line `Ads: provider = ADMOB` means it was found.
6. **Consent (EU/UK):** AdMob requires a consent message (Google's UMP / a certified CMP) for users in the EEA, the UK and Switzerland. Set it up in *AdMob → Privacy & messaging*. The Poing plugin exposes UMP, and we still need to call it at startup. **This isn't built yet. It's a launch blocker if ads are on.**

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

- Bump **version/code** (an integer that must go up on every upload: 1, 2, 3…) and **version/name** (what players see: 0.1.0, 0.1.1…) in the Android preset.
- Set **gradle_build/export_format** to **AAB** (Play only accepts `.aab`). Keep APK for sideloading.
- **[DECIDE] package name.** `com.example.worldscape` is a placeholder. Pick the real one (e.g. `com.<yourstudio>.<game>`) **before the first upload**: it can never change afterwards.
- Use real AdMob ids (section 4) and check the privacy policy URL is live.

## 8. Google Play Console

1. **Developer account:** a one-time US$25 fee, plus identity verification. Choose *personal* or *organisation* **[DECIDE]**.
2. **New personal accounts must run a closed test first:** **at least 12 testers opted in for at least 14 days in a row** before you can apply for production. Plan this early. Friends and family count, but they must stay opted in for the whole 14 days.
3. **App content** (Policy → App content):
   - **Privacy policy:** a public URL (see `docs/PRIVACY_POLICY.md`; host it on GitHub Pages, a Google Site, etc.).
   - **Ads:** "Yes, my app contains ads" if AdMob is on.
   - **Data safety form:** with ads off, the game collects nothing and only saves on the device. With AdMob, declare what Google's AdMob data-disclosure guide lists, usually *Device or other IDs* (advertising ID), *Approximate location*, *App interactions* and *Diagnostics*, collected and shared for advertising/analytics. Check Google's current AdMob guide when you fill it in.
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
| `Ads: provider = STUB` on a phone | Debug build without the AdMob plugin: expected |
