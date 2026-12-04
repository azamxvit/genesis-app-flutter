# SDD ledger — plan: docs/superpowers/plans/2026-12-04-study-planner.md

User approved design and requested immediate implementation on Android using Timetable reference.
Execution: native in current checkout on feat/timetable-planner. No additional worktree created; branch provides separation and changes remain in the user's workspace.
Pre-flight: repository produces PlannerData used by controller and reminder builder; screens consume controller. All share row names and UTC epoch timestamps. No conflicts found.
Ruling: preserve the reference's four-tab navigation by grouping cards under learning/tasks and placing subject management/statistics in profile — user requested reference UX/UI — additional sections take one extra navigation action.
Ruling: exact visual comparison applies to the two published screens; unseen screens extend their styling — reference lacks those screens — no claim of pixel equality for unpublished flows.


Task 1: complete — real SQLite tests passed: persistence across file reopening, CRUD update, cascades, atomic review, validation; review/date/streak functions verified.
Task 2: complete — Android notifications configured; request builder tested; permission failures isolated from data writes.
Task 3: complete — four-tab reference layout, full CRUD, card sessions, statistics; snapshots rendered at 393×852 and reviewed. Long-title overflow reproduced then corrected with Expanded/ellipsis.
Task 4: complete — final Flutter analyze: no issues; flutter test --dart-define=CAPTURE_VISUALS=true: 16 passed; flutter build apk --debug: successful.
Final independent read-only review: no Critical, two Important fixed. Tests reproduced opt-out reactivation and permission exception data loss, then passed after fixes. Navigation shortcut and same-day overdue findings regraded as functional issues and fixed with RED→GREEN regression tests. No deferred code-review minors.
Ruling: retain pre-extraction Material/Cupertino imports with narrow deprecation annotations for compatibility with older Flutter SDKs — all checks pass on Flutter 3.50.1 — future SDK removal would require import migration.
Ruling: use inexact Android alarms to avoid exact-alarm permission — appropriate for study reminders — delivery time depends on OS scheduling and energy settings.
Verification limitation: adb devices returned no attached Android device; actual notification delivery, reboot and permission dialogs remain unverified on hardware. Screenshots are Flutter widget renders, not device captures.
User requested commit and push to share the public GitHub repository with their teacher. Final integration targets existing main via fast-forward, then ordinary push; no force push.
