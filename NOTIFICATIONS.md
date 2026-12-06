# KosKu Finance — Local Notifications

KosKu uses on-device local notifications. No Firebase project, server, account, or paid API is required.

## Included reminders

- Morning greeting: daily at 06:00 local device time.
- Expense log reminder: daily at 16:00 local device time.
- Savings goal reminder: every two days, one random time from 06:00 through 18:00 inclusive. The random schedule is saved on-device so reopening the app does not reshuffle already planned times.

The savings reminder uses the selected active goal. With automatic selection, KosKu uses the first active goal. If there is no active, incomplete goal, no savings notification is scheduled. Completing, editing, or deleting a goal refreshes the pending savings reminders.

## Permissions and timing

- Android 13+ notification permission is requested only when the user turns on a reminder in Profil > Settings > Pengingat otomatis. A shortcut opens Android's notification settings if permission is later disabled.
- Exact-alarm access is optional and is requested separately by the user. When it is not available, KosKu falls back to Android's inexact, idle-compatible scheduling mode. The system may delay these notifications, especially under battery restrictions or Do Not Disturb.
- Scheduled notifications are restored by the plugin after reboot and app updates through the manifest receiver.
- Thirty savings reminders are planned ahead (up to roughly 60 days). Opening the app replenishes the schedule. If the app is not opened beyond that horizon, the savings reminder queue can run out until the next app launch.

## Rebuilding

Run `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk --release`. GitHub Actions in `.github/workflows/build-apk.yml` runs these checks and uploads the release APK as an artifact.
