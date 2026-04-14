# Daily Planner — Flutter App

A personal daily planner with an analogue clock, editable daily & weekly
calendar views, and an Android home-screen widget. Pre-loaded with your
optimised schedule (6:30 AM wake → 10:30 PM sleep).

---

## Features

| Feature | Details |
|---|---|
| Analogue clock | Smooth 60 fps, dark-navy + gold theme |
| Daily view | Scrollable time grid, tap-to-edit, add by tapping any slot |
| Weekly view | 7-column overview, tap event to edit |
| Default schedule | Full weekday schedule pre-loaded for 60 days |
| Protected blocks | Relationship time & sleep cannot be accidentally edited |
| Home-screen widget | Shows current time + active/next event |
| Persistence | Events saved locally (SharedPreferences) |

---

## Prerequisites

1. **Flutter SDK ≥ 3.16** — [Install Flutter](https://docs.flutter.dev/get-started/install)
2. **Android Studio** or **VS Code** with Flutter extension
3. A physical Android device *or* emulator (API 21+)
4. Java 17 (bundled with Android Studio)

---

## Quick Start

```bash
# 1. Clone / open the project
cd /home/wtc/Documents/planner

# 2. Get packages
flutter pub get

# 3. Run on a connected device
flutter run
```

---

## Building a Release APK (for side-loading or testing)

```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## Uploading to Google Play Store

### Step 1 — Create a keystore

```bash
keytool -genkey -v \
  -keystore ~/planner-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias planner
```

Keep the `.jks` file safe — losing it means you can never update the app.

### Step 2 — Create `android/key.properties`

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=planner
storeFile=/home/YOUR_USER/planner-release.jks
```

### Step 3 — Reference the keystore in `android/app/build.gradle`

Add inside `android { ... }`:

```groovy
signingConfigs {
    release {
        def keystoreProps = new Properties()
        keystoreProps.load(new FileInputStream(rootProject.file("key.properties")))
        storeFile file(keystoreProps["storeFile"])
        storePassword keystoreProps["storePassword"]
        keyAlias keystoreProps["keyAlias"]
        keyPassword keystoreProps["keyPassword"]
    }
}

buildTypes {
    release {
        signingConfig signingConfigs.release
        minifyEnabled true
        shrinkResources true
        proguardFiles getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro"
    }
}
```

### Step 4 — Build an App Bundle

```bash
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

### Step 5 — Play Console

1. Go to [play.google.com/console](https://play.google.com/console)
2. Create a new app → **Daily Planner**
3. Upload `app-release.aab` under **Production** (or Internal testing first)
4. Fill in store listing, screenshots, content rating
5. Submit for review

---

## Adding the Home-Screen Widget (Android)

1. Long-press your home screen
2. Tap **Widgets**
3. Find **Daily Planner** → drag the widget to your home screen

The widget refreshes every 30 minutes automatically, and also updates
whenever you open the app.

---

## App Icon

Replace the default Flutter icon with your own:

```bash
# Option A: flutter_launcher_icons package
# Add to pubspec.yaml:
#   flutter_icons:
#     android: true
#     image_path: "assets/icon.png"
# Then run:
flutter pub add flutter_launcher_icons
flutter pub run flutter_launcher_icons
```

Recommended icon size: **1024 × 1024 px**, no rounded corners
(Play Store applies the mask).

---

## Schedule Overview (pre-loaded defaults)

| Time | Block |
|---|---|
| 6:30 – 8:00 | Morning Setup (+ Exercise Mon/Wed/Fri) |
| 8:00 – 9:15 | Deep Focus Work |
| 9:30 – 10:00 | Sanaptics Standup |
| 10:00 – 13:00 | Meetings + Execution |
| 13:00 – 14:00 | Lunch & Reset |
| 14:00 – 16:30 | Secondary Block (rotates by day) |
| 16:30 – 17:30 | Life Admin |
| **17:30 – 21:00** | **🔒 Relationship Time (protected)** |
| 21:00 – 22:30 | Wind Down |
| **22:30 – 6:30** | **🔒 Sleep (protected)** |

Secondary block rotation:
- Mon → Sanaptics Deep Work
- Tue → SaaS 1
- Wed → SaaS 2
- Thu → Sanaptics
- Fri → Flexible / Catch-up

---

## Project Structure

```
lib/
  main.dart                   App entry point
  models/event.dart           Event data model
  providers/events_provider.dart  State management + persistence
  data/default_events.dart    Pre-loaded schedule generator
  painters/clock_painter.dart Analogue clock CustomPainter
  screens/
    home_screen.dart          Bottom-nav shell
    clock_screen.dart         Analogue clock tab
    daily_screen.dart         Day view tab
    weekly_screen.dart        Week view tab
  widgets/event_form_sheet.dart  Add/edit event bottom sheet
  services/widget_service.dart   Home-screen widget bridge
android/
  app/src/main/
    AndroidManifest.xml
    kotlin/.../PlannerWidgetProvider.kt
    res/layout/planner_widget.xml
    res/xml/planner_widget_info.xml
```
