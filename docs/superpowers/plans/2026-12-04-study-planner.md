# Timetable Study Planner Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Build a working offline Android study planner closely matching the selected Dribbble Timetable design.

**Architecture:** SQLite repository owns persistence and atomic review updates. A ChangeNotifier controller exposes snapshots to a compact Flutter UI and reconciles an injectable Android notification service. Pure functions calculate review intervals, weekly occurrences and statistics.

**Tech Stack:** Flutter, sqflite, flutter_local_notifications, timezone, flutter_timezone; sqflite_common_ffi for real database tests.

**Spec:** docs/superpowers/specs/2026-12-04-study-planner-design.md

## Global Constraints

- Android; SQLite inside the app; Russian copy; offline, no account.
- User selected https://dribbble.com/shots/19939091-Timetable and requested matching UX/UI. Match its two shown screens; extend the same style for remaining features.
- White surfaces, pastel lavender/blue/green subject cards, thin outlined icons, four bottom tabs, current lesson hero and vertical daily timetable. Profile tab contains subjects, statistics and notification settings; tasks tab includes flashcards to preserve the reference's four-tab navigation.
- No automatic sample data. Offer an explicit sample-data action to inspect populated screens.
- Main-branch changes are isolated on feat/timetable-planner. User said to start: execute continuously without another plan approval.

## Review Focus

- Empty and long Russian content must remain usable on narrow screens and with keyboard.
- Editing/deleting subjects must update dependent views and remove notification requests.
- Reopening the database must preserve all user entries and review history.
- Midnight/week rollover and local day boundaries must not lose lessons or count future activity.
- Permission refusal or notification failure must not discard saved study data.

### Task 1: Persistent planner and learning logic

**Files:** lib/data/planner_repository.dart, lib/domain/planner_logic.dart, test/planner_repository_test.dart, test/planner_logic_test.dart, pubspec.yaml.
**Interfaces:** `PlannerRepository.open({DatabaseFactory? factory, String? path})`; `readAll()` returns PlannerData containing typed row maps for subjects/tasks/lessons/flashcards/history/settings; `save(String table, Map<String,Object?> row)`, `remove(String table,int id)`, `review(int id,bool remembered,DateTime now)`, `close()`.

- [x] Write real SQLite tests: create all entity kinds, update, reopen file, cascade subject deletion, reject blank inputs, grade review atomically.
- [x] Run tests and observe failure before implementing repository.
- [x] Implement schema version 1, parameterized writes, FK cascade and indexes. Pure `nextReview`, `nextLessonDate`, `activitySummary` implement the specified date rules.
- [x] Test review intervals 1/3/7/14/30 days and 10-minute retry, Sunday rollover and activity streak ending yesterday.
- [x] Run focused tests until green, commit this deliverable.

### Task 2: Controller and Android reminders

**Files:** lib/app/planner_controller.dart, lib/services/reminders.dart, test/reminders_test.dart, Android manifest/build configuration/drawable icon.
**Interfaces:** Controller owns repository, data, busy/error state; `load`, `save`, `remove`, `toggleTask`, `reviewCard`, `setReminders`, `loadExamples`. Reminder service consumes a pure list of ReminderRequest from `buildReminderRequests(PlannerData,DateTime)` and supports `sync`, `requestPermission`, `enabled`.

- [x] Write tests for past/completed tasks excluded, lesson reminder wraps week, globally disabled requests empty and deterministic noncolliding IDs.
- [x] Observe failing test, implement pure request builder and platform scheduler; configure receivers, POST_NOTIFICATIONS, reboot handling and desugaring. Use inexact alarms to avoid exact-alarm permission.
- [x] Serialize writes and notification sync; persist first, separately surface scheduling errors. Refresh on app resume with device timezone. Limit schedule to nearest 64 requests and explain in settings.
- [x] Run tests, commit.

### Task 3: Reference-matched interface and complete CRUD

**Files:** lib/main.dart, lib/ui/planner_app.dart, lib/ui/planner_screens.dart, lib/ui/editors.dart, lib/ui/theme.dart, test/widget_test.dart.
**Interfaces:** `PlannerApp({required PlannerController controller})`; editors return validated row maps; UI listens to controller and uses reference-style shared subject colors/cards.

- [x] Replace counter test with widget scenarios: navigation, empty state, create subject/task, complete task and reveal/grade card; test narrow-screen overflow and form scrolling.
- [x] Observe failing widget tests before implementing screens.
- [x] Implement home and timetable first to match reference; tasks/flashcards and profile/statistics extend its visual language. Include day/week selection, month navigation, subject filters, reminders, confirmations and loading/error recovery.
- [x] Editors validate required fields and lesson end after start; warn about overlapping lessons. Session captures due cards once and prevents duplicate grades.
- [x] Run all tests and analyze, commit.

### Task 4: Verify, review and deliver

**Files:** README.md, docs/superpowers/plans/2026-12-04-study-planner-progress.md.

- [x] Run dart format, flutter analyze, flutter test and Android debug build if toolchain available.
- [x] Render widget screenshot of populated home/timetable at Android phone dimensions and compare visually with source; record limitations honestly.
- [x] Request one independent whole-branch code review, fix important findings with regression tests.
- [x] Document launch commands, database structure, notification limits and design credit. Deliver implementation and available APK/screenshots; state any unverified device behavior.
