# Eltarget

A local-first Flutter app for tracking **New Gold** and **Used Gold** weights against monthly gram targets. All data is stored locally on the device using `SharedPreferences`.

## Features
- **Dashboard:** Current-cycle totals and progress bars for New Gold and Used Gold targets.
- **Weight Entry:** Log weights with optional notes, metal category toggle, and Enter-to-submit.
- **All Entries:** Filter by category (`All`, `New Gold`, `Used Gold`) and date period (`All Time`, `This Month`, `This Year`, `Custom`).
- **Settings:** Configure monthly gram targets, cycle reset day (1–31), keyboard dismiss on submit, and whether "This Month" uses the calendar month or target cycle.

## Development
```bash
flutter pub get
flutter run
flutter analyze
flutter test
```
