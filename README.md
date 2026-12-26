# Little by Little

An offline-first personal habit tracker built with Flutter.

Little by Little is a personal habit-tracking application designed to help users build consistency through small, meaningful daily actions. It focuses on flexible habit scheduling, gentle streak tracking, and progress insights without relying on an internet connection.

## Features

- Flexible habit scheduling: every day, selected weekdays, every N days, or a weekly target
- Completion-based and counter-based habits with daily or weekly goals
- Home screen with today's progress ring and a weekly calendar
- Finished habits are struck through and slide to the bottom of the list
- Gentle overall streak: an unfinished today never resets it
- Editable habit history with per-habit calendars and streaks
- Daily tasks with pinning, Calendar and List views, an overdue Backlog, and undated tasks
- Drag-and-drop ordering for habits and for each day's tasks
- Customizable tags for daily tasks (your own names and colors), with filtering across both views
- Insights: 7 and 30 day completion charts, current and best streaks, per-habit rates
- History: a day-by-day look back at what you did
- Backup and restore through the clipboard
- Offline-first data storage

## Tech Stack

- Flutter
- Dart
- SQLite via `sqflite` (local, offline-first)

## Project Status

Currently under development.

Planned next:

- Habit reminders (local notifications)
- Light theme and theme settings
- Splitting up the largest screens and making app-level tests independent of the real database

## Getting Started

To run the project locally:

1. Install [Flutter](https://docs.flutter.dev/get-started/install).
2. Clone this repository.
3. Navigate to the project directory.
4. Run the following commands:

```bash
flutter pub get
flutter run
```

## Releasing

Release builds are still signed with the debug key, so they are not ready to
publish. See [docs/release.md](docs/release.md) for what has to happen first.

## License

Released under the [MIT License](LICENSE).