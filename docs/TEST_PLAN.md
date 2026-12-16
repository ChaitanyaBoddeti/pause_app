# Pause — Redesign Test Plan

## Goal
Validate that the premium redesign is usable, accessible, visually consistent, and does not regress the Android app-interception flow.

## Test environments
- Primary: physical Android device, API 26 or later.
- Secondary: Android emulator, API 26 or later.
- Flutter/Dart: use a Flutter SDK whose bundled Dart satisfies `environment.sdk: ^3.10.8`.
- Android build: Java 17; Android SDK and platform tools installed.
- Layout checks: compact phone (~360dp wide), common phone (~393–412dp), and larger phone; test system font scaling at 1.0x and 1.3x.

## Test layers

### 1. Static checks and build
- `flutter pub get`
- `dart format --output=none --set-exit-if-changed lib test` (if test directory exists; otherwise format lib)
- `flutter analyze`
- `flutter test`
- `flutter build apk --debug`

Acceptance: no analyzer errors, no failing tests, and debug APK builds successfully. Existing warnings should be triaged; new warnings from redesign should be fixed.

### 2. Widget and state tests
Add/maintain tests for:
- Today dashboard renders empty state when there are no interception events.
- Today dashboard renders correct intentional-pause count, proceed count, streak and weekly data.
- Permission setup banner appears only when Accessibility Service is disabled.
- Navigation destinations switch to Today, Insights, Apps and Settings.
- Intention choices render from `AppState.allReasons`, including custom reasons.
- Tapping a reason records exactly one proceeded event and requests cooldown before opening the selected app.
- Returning home from the intention screen records exactly one resisted event.
- Duplicate taps cannot record duplicate events or launch the target app more than once.

Use fake or mocked state/platform bridge dependencies; widget tests must not require Android Accessibility APIs.

### 3. Android functional regression tests
Use a physical device for final acceptance. Enable Pause in Android Accessibility settings and select at least two apps as protected.

| ID | Scenario | Expected result | Priority |
|---|---|---|---|
| AND-01 | Launch Pause for the first time | Onboarding appears; no crash | P0 |
| AND-02 | Complete onboarding and grant Accessibility permission | Permission status is reflected in the app | P0 |
| AND-03 | Open an unprotected app | App opens normally; no Pause intervention | P0 |
| AND-04 | Open a protected app | Pause intervention appears | P0 |
| AND-05 | Let breathing countdown finish | Intention selection appears once | P0 |
| AND-06 | Select an intention | Event is recorded, cooldown is set, target app opens | P0 |
| AND-07 | Press Back/Home during pause | User returns home; resisted event is recorded once | P0 |
| AND-08 | Reopen the same app during cooldown | App opens without a second intervention | P0 |
| AND-09 | Disable Accessibility permission in Android settings | Dashboard shows setup guidance; no false enabled state | P0 |
| AND-10 | Remove protection from an app | That app opens normally thereafter | P0 |
| AND-11 | Force-stop/relaunch Pause | Settings, protected apps and history persist | P1 |
| AND-12 | Reboot device | Service/permission state is accurately detected; setup guidance is clear if Android disabled it | P1 |
| AND-13 | Rapidly switch between protected apps | No duplicate overlays, stuck screen or wrong target app | P1 |
| AND-14 | Change pause and cooldown durations | New values are respected by the next interception | P1 |

### 4. Visual and usability checks
- Compare Today, Insights, Apps, Settings, Pause and intention screens against the approved design direction.
- Check safe areas, keyboard/scroll behavior, text wrapping, clipping and overflow on compact and large devices.
- Confirm touch targets are comfortable (aim for 48dp minimum).
- Confirm contrast and selected/unselected states are clear.
- Check long custom intention labels and large system font sizes.
- Ensure empty, loading, disabled-permission and populated states are all understandable.
- Verify that no screen uses guilt, shame or punitive language.

### 5. Accessibility and motion
- TalkBack: screen names, buttons, navigation destinations and choice cards have meaningful semantics and logical reading order.
- Text scaling: content remains readable and scrollable at 1.3x (and inspect 2.0x for critical screens).
- Contrast: text and controls remain distinguishable in light theme.
- Reduced motion: breathing animation should have a reduced-motion/static fallback; do not rely on animation alone to communicate the countdown or next action.

### 6. Privacy and data
- Confirm no network/account requirement is introduced by the redesign.
- Confirm only expected app package identifiers and user-selected intent labels are stored locally.
- Confirm no screen contents, keystrokes or notification contents are read.
- Verify clearing app data resets local preferences/history as expected.

## Release acceptance gates
A redesign slice is ready to merge only when:
1. Static analysis and debug build pass.
2. P0 Android functional scenarios pass on a physical device.
3. No P0/P1 visual overflow or navigation defects remain.
4. Event counts are correct (no duplicate resisted/proceeded records).
5. Accessibility permission messaging and privacy explanation are accurate.
6. Known limitations and any skipped tests are recorded in the PR.

## Bug report template
- Device / Android version:
- Flutter version:
- Build / commit:
- Test ID:
- Steps to reproduce:
- Expected:
- Actual:
- Screenshot or screen recording:
- Severity: P0 blocker / P1 major / P2 normal / P3 polish
