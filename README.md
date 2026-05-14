# 🧘 Pause — Mindful Screen Time App

**Pause** is an Android digital wellbeing app built with Flutter. It intercepts the opening of distracting apps using Android's Accessibility API, shows a calming breathing exercise, then asks you to state your intention before letting you in.

---

## 📱 App Flow

```
User opens protected app (e.g. Instagram)
        ↓
Android AccessibilityService detects launch
        ↓
  Is app in protected list?  ──No──→  Opens normally
        ↓ Yes
  Within cooldown period?    ──Yes──→  Opens normally
        ↓ No
  Pause screen launches (breathing animation + countdown)
        ↓
  Intent Selection: "Why are you opening this app?"
        ↓                         ↓
  User selects reason        User presses Back
  → Proceeds to app          → Counted as "Resisted"
  → Cooldown starts          → Returns to Home
```

---

## 🏗️ Tech Stack

### Framework
| Layer | Technology |
|---|---|
| UI Framework | [Flutter](https://flutter.dev) (Dart) — v3.x |
| Material Design | Material 3 (`useMaterial3: true`) |
| Target Platform | Android (primary), iOS (planned) |

### State Management
| Layer | Technology |
|---|---|
| State | [`provider`](https://pub.dev/packages/provider) `^6.1.2` — `ChangeNotifier` pattern |
| Central Store | `AppState` (single source of truth for all UI state) |

### Persistence
| Layer | Technology |
|---|---|
| Preferences & Settings | [`shared_preferences`](https://pub.dev/packages/shared_preferences) `^2.3.4` |
| Event History / Stats | [`sqflite`](https://pub.dev/packages/sqflite) `^2.4.1` (SQLite) |
| Path utilities | [`path`](https://pub.dev/packages/path) `^1.9.0` |
| Date formatting | [`intl`](https://pub.dev/packages/intl) `^0.19.0` |

### Typography
| Layer | Technology |
|---|---|
| Font library | [`google_fonts`](https://pub.dev/packages/google_fonts) `^6.1.0` |
| UI Font | **Inter** (clean, modern sans-serif) |
| Quote Font | **Lora** (serif italic — pause screen) |

### Native Android (Kotlin)
| Layer | Technology |
|---|---|
| App interception | `AccessibilityService` — `TYPE_WINDOW_STATE_CHANGED` events |
| Flutter ↔ Native bridge | `MethodChannel('pause_app/launch')` |
| Shared state (survives process death) | `SharedPreferences` via `PauseServiceState.kt` |
| App launcher | `PackageManager` (list installed apps, open by package name) |

### Dev / Build Tools
| Tool | Package |
|---|---|
| Launcher icon | [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) `^0.13.1` |
| Native splash screen | [`flutter_native_splash`](https://pub.dev/packages/flutter_native_splash) `^2.4.0` |
| Linting | [`flutter_lints`](https://pub.dev/packages/flutter_lints) `^6.0.0` |

---

## 🗂️ Project Structure

```
lib/
├── main.dart                    # App entry point, provider setup
├── app_theme.dart               # Design tokens, ThemeData (Soft Minimalism)
├── constants/
│   └── quotes.dart              # Curated mindfulness quotes (30+)
├── models/
│   ├── protected_app.dart       # Model: protected app entry
│   ├── interception_event.dart  # Model: a single pause/resist event
│   └── daily_stats.dart         # Model: aggregated daily stats
├── data/
│   ├── database_helper.dart     # SQLite CRUD + stats queries
│   └── preferences_helper.dart  # SharedPreferences wrapper
├── state/
│   └── app_state.dart           # ChangeNotifier: central app state
├── services/
│   └── platform_bridge.dart     # MethodChannel wrapper (Flutter → Android)
├── navigation/
│   └── app_router.dart          # Route logic (manual vs. service launch)
└── screens/
    ├── launch_decider_screen.dart    # Entry: routes to onboarding / dashboard / pause
    ├── onboarding_screen.dart        # 3-step intro + accessibility permission
    ├── pause_screen.dart             # Breathing animation + countdown + quote
    ├── intent_selection_screen.dart  # "Why are you opening this?" + today's stats
    ├── home_dashboard_screen.dart    # Dashboard: stats, streak, weekly chart
    ├── protected_apps_screen.dart    # Manage protected apps list
    └── settings_screen.dart          # Pause duration, cooldown, custom reasons

android/app/src/main/kotlin/com/example/pause_app/
├── MainActivity.kt                  # Flutter entry + MethodChannel handler
├── PauseAccessibilityService.kt     # Detects app launches, triggers pause flow
└── PauseServiceState.kt             # SharedPreferences state shared with service
```

---

## 🎨 Design System

**Theme**: *Soft Minimalism* — calm, distraction-free UI that mirrors the app's purpose.

| Token | Value |
|---|---|
| Background | `#FAFAFA` (off-white) |
| Foreground / Primary | `#1A1A1A` (soft black) |
| Surface | `#FFFFFF` |
| Subtle gray | `#F2F2F2` |
| Text gray | `#555555` |
| Pause screen bg | Dark gradient `#0F172A → #1E293B → #000000` |

- **Border radius**: 20–32px (rounded, friendly)
- **Shadows**: Diffuse, low-opacity (`4%` black)
- **Buttons**: Full-width, 56px height, flat elevation

---

## 📊 Analytics Tracked

| Metric | Description |
|---|---|
| Resisted | User pressed Back/Home during pause — didn't open the app |
| Proceeded | User selected an intent and opened the app |
| Success Rate | `resisted / total × 100%` |
| Mindful Days Streak | Consecutive days with at least one resist |
| Intent Breakdown | Per-reason count (e.g. "Work", "Bored", "Quick check") |
| Peak Hour | Most active interception hour of the day |
| Weekly Chart | 7-day bar chart (resisted vs. proceeded per day) |

---

## ⚙️ Configurable Settings

| Setting | Default | Description |
|---|---|---|
| Pause Duration | 10 seconds | Breathing countdown before intent screen |
| Cooldown Period | 60 seconds | Grace window after proceeding — no re-intercept |
| Custom Intent Reasons | — | User-defined reasons added to the intent screen |

---

## 🔐 Permissions

| Permission | Why |
|---|---|
| `BIND_ACCESSIBILITY_SERVICE` | Detect when protected apps are launched |

> **Privacy**: The Accessibility Service only reads foreground app package names. No content, keystrokes, or personal data is accessed. Everything stays on-device.

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK `^3.10.8`
- Android Studio / VS Code with Flutter plugin
- Android device or emulator (API 21+)

### Run the app
```bash
flutter pub get
flutter run
```

### Generate launcher icons & splash
```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

---

## 📦 Dependencies Summary

```yaml
dependencies:
  provider: ^6.1.2          # State management
  google_fonts: ^6.1.0      # Inter + Lora typography
  shared_preferences: ^2.3.4 # Settings persistence
  sqflite: ^2.4.1           # Event history (SQLite)
  path: ^1.9.0              # File path utilities
  intl: ^0.19.0             # Date formatting

dev_dependencies:
  flutter_lints: ^6.0.0
  flutter_launcher_icons: ^0.13.1
  flutter_native_splash: ^2.4.0
```
