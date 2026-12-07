# NexRep 🏋️

NexRep is a Flutter fitness-tracking app for logging workouts, tracking progress, and reviewing training analytics. Workout data is stored locally on the device; no account or backend is required.

![Platform](https://img.shields.io/badge/platform-Android-green)
![Flutter](https://img.shields.io/badge/flutter-3.x-blue)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

## Features

- **Workout logging** — Browse exercises by muscle group and record reps, weight, and set type (Warm Up, Normal, Failure, or Drop).
- **Active workout tracking** — Keep the current workout visible while navigating, track elapsed time, and add or edit exercises and sets.
- **Workout history** — Browse completed workouts by date, review session summaries, and edit past entries.
- **Training analytics** — Review workout, set, rep, and volume totals; explore volume trends and per-exercise charts for estimated 1RM, max weight, max reps, volume, and total reps.
- **Body-weight tracking** — Record weigh-ins and review changes over time.
- **Timer and stopwatch** — Use either during a workout. Their state is saved across app restarts, and a running timer or stopwatch is shown separately from the active-workout notification.
- **Personal records** — Flag sets that match a user's best recorded reps at a given weight.
- **Local-first storage** — Drift and SQLite store workouts, body-weight entries, and timer/session settings on-device. Legacy SharedPreferences data is not migrated.
- **Warm, dark-themed interface** — Rounded controls, compact workout cards, and animated transitions.

## Tech Stack

| Category | Tools |
|---|---|
| Framework | Flutter (Dart) |
| State management | `ChangeNotifier`-based workout, body-weight, timer, and stopwatch sessions |
| Database | Drift with SQLite |
| Charts | [`fl_chart`](https://pub.dev/packages/fl_chart) |
| Notifications | [`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications), [`live_activities`](https://pub.dev/packages/live_activities) |
| CI/CD | GitHub Actions for APK builds and GitHub Releases |

## Timer and Stopwatch Notifications

- **Android:** The app displays an ongoing notification for an active workout, with a separate notification for a running timer or stopwatch. Timer completion triggers a one-time vibration. Notification and exact-alarm behavior depends on Android permissions and system settings.
- **iOS:** Timer alerts use local notifications. The stopwatch uses a Live Activity on iOS 16.1 and later; Live Activities must be enabled in device settings.
- **iOS signing:** The Runner app and `StopwatchLiveActivity` extension use an App Group. Register an App Group for your Apple Developer team and replace `group.com.example.fitmeadi` in both entitlement files and `lib/services/timer_notification_service.dart` before signing.

## Project Structure

```text
lib/
  data/        Drift database and generated database code
  models/      Workout and body-weight data models
  providers/   Workout and body-weight state
  screens/     Workout, history, analytics, timer, and other screens
  services/    Notification and live-activity services
  theme/       App colors and theme
  widgets/     Shared UI components
```

## Getting Started

### Prerequisites

- Flutter SDK compatible with Dart 3.11.0 or later
- Android Studio or VS Code with the Flutter extension
- An Android device or emulator

### Setup

```bash
git clone https://github.com/adiKr07/NexRep.git
cd NexRep
flutter pub get
flutter run
```

### Run checks

```bash
flutter analyze
flutter test
```

### Build an Android APK locally

```bash
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

## GitHub Releases

Pushing to `main` runs [`.github/workflows/build.yml`](.github/workflows/build.yml). It builds an APK, uploads a workflow artifact, and publishes a GitHub Release tagged `v1.0.<run number>`. The APK's version name and version code use that same run number. You can also start the workflow manually from the repository's **Actions** tab.

The Android release build currently uses the debug signing key and is intended for testing. GitHub-hosted runs may use different debug keys, so installing a later APK as an update may require uninstalling the previous build. For stable updates or Play Store distribution, configure a private release keystore and GitHub Actions secrets; never commit the keystore or its passwords.

## License

This project is licensed under the [MIT License](LICENSE).
