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
- Daily tasks with pinning and a calendar view
- Offline-first data storage

## Tech Stack

- Flutter
- Dart
- SQLite via `sqflite` (local, offline-first)

## Project Status

Currently under development.

Planned next:

- Insights tab: weekly completion trends, best streaks, per-habit completion rates
- History tab: a timeline of past activity
- Settings tab: theme, data export/backup, reminders
- Habit reminders (local notifications)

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

## License

To be determined.