# AGENTS.md - JRun

Read this file first, then `docs/STATUS.md`. Keep both in mind for every task.

## 1. What this project is
JRun is a running-tracker **Android** app, built by **one student** as a university
Final Year Project (FYP). Users record GPS runs (also offline), see history with a
route map and km splits, see weekly/monthly progress, a weekly leaderboard, running
events in Malaysia filtered by state, and a 5K/10K finishing-time prediction.

Deadlines: **feature freeze 13 Nov 2026**, final system testing 20 Nov, draft report
4 Dec, **final report 11 Dec 2026** (14-15 Dec is buffer only). The schedule has
almost no slack. Prefer the smallest change that works.

## 2. How to work with the student
- The student writes Chinese. **Reply in Chinese** (keep technical terms in English).
  Code, comments, commit messages and docs are in **English**.
- Be direct. Do not flatter and do not agree by default. If an idea is weak, has a
  logic problem or lacks evidence, say so with a concrete reason.
- Guide step by step and always say how to verify a change (command or manual check).
- **Never invent** APIs, package versions, prices or quotas. If unsure, say so and
  check (read the code, run a command, read package docs in `.pub-cache`).
- A lot of the existing code was written by another AI assistant that could **not
  compile or run Flutter**. Treat `flutter analyze` and `flutter test` as the source
  of truth, not the code's apparent correctness.
- You cannot run the app on a phone. The student tests on a physical **realme C55** (phone)
  and a **Xiaomi Pad 6** (tablet, a much wider screen: layouts must work on both) (Windows PC, PowerShell, Android Studio). Ask the student to run on-device checks
  and tell you the result; do not assume they passed.
- Before large refactors, new dependencies, or schema changes: **ask first**.

## 3. Hard constraints (do not break)
- **Firebase Spark plan only. Never require Blaze** (no credit card). Therefore:
  no Cloud Functions, no Cloud Storage (so no avatar upload), no phone auth,
  no Google Maps Platform (using it would auto-upgrade the project to Blaze).
- Maps: `flutter_map` + OpenStreetMap tiles. OSM's public tile server forbids heavy
  use and offline pre-downloading; a real User-Agent (`AppConfig.userAgentPackageName`)
  and visible attribution are required. Prototype scale only.
- Email/password auth with **email verification link** (no OTP codes: not possible
  securely without a server). Firestore rules require `email_verified == true`.
- Android only. Do not add iOS work.
- Do not add `permission_handler` (latest version needs compileSdk 37, build broke).
- Do not run `flutter pub upgrade` or bump versions without asking.
- Never print, edit or commit secrets: `android/app/google-services.json`,
  `lib/firebase_options.dart`, any service-account JSON, SSH keys.
- No external ML dataset for prediction (two public race datasets were evaluated and
  rejected: one result per bib, no person ID, same-day events). Use the Riegel
  formula T2 = T1 * (D2/D1)^1.06 as default, optionally fit a per-user exponent by
  least squares on the user's own runs (ridge shrinkage toward 1.06, clamp 1.00-1.15; exact thresholds in
  `docs/STATUS.md` "Prediction spec"). T1/D1 is always the runner's best run of 2 km or more (`bestEffort`), never an
  average of the runs: the fit only supplies the exponent. Predictions are
  computed on device and **not stored**. Do not use pace/speed as regression
  features (collinear with distance/duration; target leakage).

## 4. Stack and commands
Flutter (Dart 3), Provider (`ChangeNotifier` MVVM), `firebase_core`, `firebase_auth`,
`cloud_firestore`, `geolocator` + `geolocator_android` (foreground service),
`flutter_map` + `latlong2`, `url_launcher`, `fl_chart`, `google_fonts` (Barlow Condensed, Plus Jakarta Sans;
bundled in `assets/fonts/` with runtime fetching switched off in `main.dart`, so text never needs the network; the 5 font files
and 2 OFL licences are listed in `docs/FONTS.md`. Debug builds stop at start-up with "Missing bundled font files" if one is missing).

```
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <device id>
```
Run `flutter analyze` and `flutter test` before saying a task is done, and report the
real output.

## 5. Architecture (lib/)
```
View (widgets) -> ViewModel (ChangeNotifier) -> Repository / Service -> Firestore / plugins
                                   \-> domain/ (pure Dart, no Flutter imports, unit-tested)
```
- `main.dart`: providers + `AuthGate` (signed out -> Login; signed in, unverified ->
  VerifyEmail; verified -> `ProfileGate` -> profile setup or `MainShell`).
- Email verification screen: `AuthRepository.register` returns false when the verification email could not be requested
  (it used to swallow the error); `AuthViewModel.verificationSendFailed` / `rateLimited` drive `verify_email_screen.dart`, which
  then says the email was not sent and makes Resend wait 30 s (60 s after Firebase's `too-many-requests`).
- `config/app_config.dart`: OSM tile URL and User-Agent package name (set to the real applicationId, confirmed 26 Oct).
- `domain/geo_utils.dart`: `haversineMeters`, `weekIdFor` (ISO week in Malaysia time UTC+8, Monday start).
- `domain/run_session.dart`: `RunSession` turns GPS fixes into distance, moving time
  (pauses excluded), km splits, route and the longest GPS gap. Distance = median of the
  last 5 fixes, steps >= 5 m, fixes with accuracy > 25 m ignored, smoothing restarts on
  resume, tail flushed on pause/finish (rejects a lone jump > 40 m). Injectable clock.
- `models/`: `UserProfile`, `RunningActivity`.
- `repositories/`: `AuthRepository`, `UserRepository`, `ActivityRepository`
  (batch write: activity + leaderboard entry + user counters; works offline).
- `services/location_tracking_service.dart`: permission check and the location stream
  (`foreground: true` uses the geolocator foreground service + notification).
- `viewmodels/`: `AuthViewModel`, `ProfileSetupViewModel`, `ProfileStore`, `RunViewModel`.
- `views/`: `auth/`, `profile/`, `shell/main_shell.dart` (bottom nav), `run/run_screen.dart`,
  `history/` (list screen; detail screen is a full-bleed map behind a
  draggable sheet, same mechanic as Events — see below).
- Run review (13 Nov, in `main` since 20 Nov; device test reported as passed 20 Nov): "hold Finish" calls `RunViewModel.finish()`, which stops tracking and moves to
  `RunPhase.review` without writing. `RunScreen` then shows `ActivityDetailScreen.review(...)` (preview mode: an activity with no id never watches
  Firestore, has no back button or sync chip and shows a "Review run" chip) with `views/run/run_review_bar.dart` (`RunReviewBar`: hint lines, "Save
  run" / "Retry save", "Discard") as its `Scaffold.bottomNavigationBar`. `confirmSave()` / `retrySave()` only act in `review` / `saveFailed`, so a
  second tap never writes twice; `discard()` writes nothing and is ignored while saving. Back on the review page asks "Discard this run?". 
  `domain/run_review.dart` (`reviewHints`, enum `ReviewHint`, reusing the limits of `domain/prediction.dart`) and `utils/run_review_text.dart` give at
  most two hints that only inform and never block saving.
- `domain/run_detail.dart`: `kmSplits()` turns `splitSeconds` into per-km `KmSplit`
  rows (pace, partial-km flag), shared by the Splits table and the pace trend chart
  (`views/history/pace_trend_chart.dart`, `fl_chart`) on the activity detail screen.
- `widgets/`: shared auth widgets, floating bottom nav, `route_maps.dart` (flutter_map; `StaticRouteMap(topCovered, bottomCovered)` fits the route into the part of the map
  the back button row and the detail sheet leave free and lifts the OSM attribution above the sheet, `routeCameraFit`),
  `route_thumbnail.dart` (hand-drawn route preview, no tiles), `run_row.dart` (`RunRow`, flat run list row shared by
  Home and Run history), `stat_value.dart` (`StatValue`: number + unit that shrinks to fit instead of truncating;
  use it for every big number), `pressable_scale.dart` (`PressableScale`: press feedback, scale 0.97 + a light haptic tick when a tap
  completes; builder API: the child passes the wrapped `onTap` to its own `InkWell` / button / `GestureDetector`, so the ripple,
  the tap area and the semantics do not change; `onTap` null = disabled; a `PressableScale` inside another one claims the press),
  `animated_number.dart` (`AnimatedNumber`: counts only when the value changes, the first build shows the final value),
  `animated_fill_bar.dart` (`AnimatedFillBar`: progress bar that grows from 0 once and then moves to a new value; used by the Home
  goal bar and the Rank bars).
- `theme/`: `AppColors`, `AppText`, `AppTheme`, `app_fonts.dart` (`requiredFontFiles`, `missingFontFiles`, `verifyBundledFonts`;
  a new font weight in `AppText` needs a file in `assets/fonts/`, a list entry and a row in `app_fonts_test`),
  `app_motion.dart` (`AppMotion`: `short` 150 / `medium` 250 / `long` 400 ms, `curve` = easeOutCubic, and `AppMotion.of(context, d)`,
  which returns `Duration.zero` when Android's "Remove animations" is on; it reads `MediaQuery.disableAnimationsOf`). `utils/`: `format.dart`, `validators.dart`.
- Motion (motion pass, 4 Nov; rules in section 9): press feedback (`PressableScale`) on `PillButton` (so also the Run screen's Start /
  Retry buttons), the Run button in the bottom nav, `RunRow`, `EventCard` and the Events list buttons, the Home "Set a weekly goal"
  link and the Progress Week|Month toggle and metric chips. Moving values: Home hero km (`AnimatedNumber`), Home goal bar and Rank bars
  (`AnimatedFillBar`). The Progress chart area (`views/home/progress_section.dart`, `_ChartArea`) is a fixed 190 px tall `AnimatedSwitcher`
  cross-fade (`AppMotion.medium`), keyed by period + metric + state (no runs / no runs in the period / chart); new data for the same
  selection keeps the same chart, so fl_chart animates it itself. Each change of the key gets a new generation number, because a leaving
  child with the same key is still in the `Stack` until its fade ends and the `AnimatedSwitcher` would throw "Duplicate keys found".
  Since 16 Nov the bars of a bar chart that has just been built (first appearance, or the chart that fades in after a switch) rise once:
  `_BarProgress` draws them at 0 for one frame and then gives fl_chart the real values (first frame = real values with "Remove
  animations"); the fade and the rise count as one transition. Both charts pass `AppMotion.of(context, AppMotion.long)` and
  `AppMotion.curve` to fl_chart, so its own animation also stops with "Remove animations" (its default was 150 ms linear).
  Not animated on purpose: `views/run/`, the hold-to-finish control, the splits table, the Events map.
- Events: `domain/malaysia_states.dart` (16 state codes), `domain/event_rules.dart`,
  `domain/event_regions.dart` (map regions, pin positions, `fitMapView`),
  `models/running_event.dart`, `repositories/event_repository.dart`,
  `viewmodels/events_viewmodel.dart` (shared by map and list), `views/events/` (`events_screen` = map
  root, `events_list_screen`, `event_detail_screen`, `event_widgets`), `utils/event_format.dart`,
  `utils/link_opener.dart` (url_launcher, copies the link if it cannot open).
- Rank: `models/leaderboard_entry.dart`, `domain/leaderboard_rules.dart` (`rankEntries`, `weekInfoFor`,
  `rankFromCountAhead`, `OwnStanding`), `repositories/leaderboard_repository.dart` (`LeaderboardSource`
  interface + Firestore implementation), `viewmodels/rank_viewmodel.dart`, `views/rank/rank_screen.dart`,
  `utils/rank_format.dart`. Loaded when the tab becomes active, pull-to-refresh, min 20 s between automatic reloads.
  Also in `leaderboard_rules.dart`: `nextTargetFor` (sealed `NextTarget`: `Leading`, `Chase`, `ChaseTopList`, `NoTarget`),
  `previousWeekId`, `LastWeekResult`, `rankBarFraction`, `medalForRank` (`RankMedal`); `rankBadgeLabel` in `utils/rank_format.dart`;
  `RankViewModel.nextTarget`, `lastWeek` / `lastWeekLoaded`, `leaderTotalKm`. `views/rank/rank_screen.dart` exports `RankListCard`
  and `RankSkeletonCard` (pure data in, so they have widget tests) and `rankContentMaxWidth`.
- Home: `domain/home_stats.dart` (`weekStatsFor`, `dailyStreak`, `weekDailyKm`), `domain/prediction.dart` (both estimates scale the best run, `bestEffort`; exponent 1.06 or a ridge log-log fit),
  `repositories/home_repository.dart` (`HomeSource`), `viewmodels/home_viewmodel.dart` (last 60 days, stream), `utils/home_format.dart`,
  `domain/progress_chart.dart` (`buildProgress`: Week = Mon-Sun, Month = rolling last 30 days (not calendar month), Malaysia dates; axis helpers:
  `paceAxis` has at most `maxPaceAxisIntervals` (6) intervals, so its labels cannot overlap; `paceAxisFor` sizes the pace axis from the paces
  inside the prediction's running window (150-720 s/km) when there are any, so one walk does not flatten the other days; `progressBarWidth`
  lets the bars grow with the chart width: 5 / 14 px on a phone, up to 14 / 32 px on a tablet; `niceAxisMax` is the top of the distance
  axis: 1, 2, 3, 4, 5, 6, 8 or 10 times a power of ten, at least 1 km, so the longest bar is always above half the height),
  `views/home/progress_section.dart` (Week|Month toggle, metric chips, fl_chart `BarChart` / `LineChart`; a day whose pace is outside the
  axis is drawn on its edge with a hollow dot and keeps its real pace in the tooltip; the pace line has the `AppColors.primaryFill` area of
  the run detail pace chart; y-axis labels stay on one line and shrink instead of wrapping; covered by `progress_section_test`: rise,
  reduced motion, bar width at phone and tablet width, pace labels not overlapping, a day off the axis),
  `views/home/home_tab.dart` (wired into `main_shell.dart` 29 Oct). Run titles are the derived
  "Morning/Afternoon/Evening/Night run" (`activityTitle`); route naming does not exist.
- Weekly goal: `domain/weekly_goal.dart` (`parseWeeklyGoal` -> cleared / valid / invalid(message), `goalProgress`, limits 1-200 km,
  one decimal place), `UserProfile.weeklyGoalKm` (null = no goal; unusable stored values are ignored; clearing writes
  `FieldValue.delete()`), field in the profile form (first-run setup and Edit profile), `views/profile/edit_profile_flow.dart`
  (`openEditProfile`, also used by Home), progress row in `home_tab.dart` (`_GoalRow`), `goalProgressLabel` in `utils/home_format.dart`.
  `ProfileStore.addRun` must copy every profile field (it once dropped the goal).
- Display name on the leaderboard: the entry copies `displayName` when a run is saved, so `UserRepository.syncLeaderboardName`
  updates this week's entry after every profile edit (fire-and-forget, ignores "not-found"). Earlier weeks are not updated.
- Logout guard: `repositories/pending_sync_repository.dart` (counts runs still waiting to sync; local cache only, works offline),
  `views/profile/logout_flow.dart` (`confirmLogout`: warns "N runs have not been synced yet" before logging out), `utils/sync_text.dart`.
- Admin event management (20 Nov, in `main` since 20 Nov, NOT verified on device): an admin is a user with a document at `admins/{uid}` (created by hand in
  the Firebase console; the app only reads it). `repositories/admin_repository.dart` (`AdminSource`, `AdminRepository.isAdmin`: one get,
  any error = not admin) -> `viewmodels/admin_viewmodel.dart` (`AdminViewModel`, provided by `ProfileGate` next to `ProfileStore`, so one check
  per sign-in) -> a "Manage events" row with an "Admin" chip in `ProfilePage` (`ProfileActionList.onManageEvents`, null = hidden).
  `repositories/event_admin_repository.dart` (`EventAdminSource`: `allEvents` ordered by date descending, limit 200, single-field, no index;
  `create`, `update`; NO delete; failures as `EventSaveException(EventSaveFailure)`). Saving uses `runTransaction` (timeout 8 s, one
  attempt) ON PURPOSE: a transaction only runs online, so offline nothing is queued and "No connection, event was not saved" is true
  (a plain write would reach the server later). Create fails if `events/{id}` exists; update fails if it does not; writes are merges
  (fields the form does not know are kept); a cleared deadline or image link is written as `FieldValue.delete()`; `updatedAt` = server
  timestamp. Event image (21 Nov): an optional "Image link (optional)" field (`EventFormInput.imageUrl`, https only) with a preview drawn by
  the public `EventImageBanner` (placeholder when the link fails; nothing is loaded until the text is a valid https link,
  `EventFormViewModel.previewImageUrl`). No upload on purpose: no Cloud Storage on Spark, and storing images in Firestore or on a
  third-party host was rejected (1 MB document limit, new dependencies, API keys).
  `viewmodels/admin_events_viewmodel.dart` (list, filter by STORED status, Past / "Deadline passed" labels, load / refresh),
  `viewmodels/event_form_viewmodel.dart` (`EventFormInput` state, errors shown after the first change or at once when editing, Save only
  when valid and not saving, duplicate name + date checked against the loaded list, its own 10 s timeout as a last resort,
  `needsCancelConfirmation` only when the status changes TO cancelled). Rules in `domain/event_rules.dart`: `validateEventForm` (same
  rules as `tool/seed_events`: every text field required except the category link, https links only, deadline <= race day, distance
  empty = time-based or 0 < km < 1000, description <= 500), `eventSlug(name, date)` (seed slug + "-yyyy-MM-dd"; seeded ids have no date),
  `isSameEvent`, `isPastEventDate`, `dateKeyOfDay`. Views: `views/admin/manage_events_screen.dart` (`openManageEvents`, `AdminEventCard`),
  `event_form_screen.dart` ("Add event" / "Edit event", "N items need attention" banner, "Discard changes?", "Mark this event as
  Cancelled?"), `admin_widgets.dart`. Both screens are a column of at most 640 px on tablets. `RunningEvent.toMap` / `EventCategory.toMap`.
  The client check only decides what is SHOWN; the Firestore rules (published by hand) decide who may write.
- Achievements and personal bests (Phase 1, 23 Nov, branch `feature/achievements`, NOT verified on device): derived in memory, NOTHING stored,
  no schema change. `domain/achievements.dart` (`achievementsFor`: exactly 5 - First Run and 10 Runs from the profile's lifetime `runCount`;
  5K / 10K Finisher = one VALID run (`isValidRun`) >= 5.0 / 10.0 km among the loaded runs; Weekly Goal Reached = this week's distance
  (`weekStatsFor`) >= `weeklyGoalKm` (`goalProgress`), locked with "Set a weekly goal" without a goal, and it locks again every Monday).
  `domain/personal_bests.dart` (`personalBestsFor`: exactly 4 - longest distance, longest moving time, fastest 1 km = smallest split,
  fastest 5 km = smallest sum of 5 consecutive splits; only runs that pass `isValidRun` AND have `maxGapSeconds <= maxRecordGapSeconds`
  (60 s, decided with the student 23 Nov); a single split outside 150-720 s is not a record either (a GPS jump inside a valid run);
  ties keep the earlier run; `brokenRecords(before, after)`: a record without a previous value is a baseline, not broken; equal is not
  broken). `viewmodels/achievements_viewmodel.dart` (`AchievementsViewModel`: ONE bounded stream, `ActivityRepository.watchActivities`
  with `achievementsRunLimit` = 200 newest runs (each document comes with its route); listens to `ProfileStore`; provided by
  `ProfileGate`). `utils/achievement_format.dart` (progress lines rounded DOWN to 0.1 km, record values). Views:
  `views/profile/medal_image.dart` (`MedalImage`: `assets/medals/` PNG decoded at drawn size, locked = greyscale `ColorFilter` + 45 %
  opacity, a broken image shows a Material icon), `views/profile/achievements_section.dart` (`AchievementGrid` 2 / 3 / 5 columns,
  `AchievementCard` with an `AnimatedFillBar` when locked, `showAchievementSheet`, `PersonalBestRow` that scrolls sideways when 4 cards do
  not fit). Both sections sit on the Profile tab above "Log out".
- Celebration after a save (Phase 2, 24 Nov, branch `feature/achievements`, NOT verified on device): `domain/celebrations.dart`
  (`ProgressInputs`, `progressFor` = the one place achievements and records are derived, also used by `AchievementsViewModel`;
  sealed `Celebration` = `AchievementUnlocked` | `RecordBroken`; `celebrationsBetween` (newly unlocked achievements first, then broken
  records; an achievement already unlocked is never celebrated again); `celebrationsForSavedRun` (computes before and after from the SAME
  inputs at the same moment, after = the saved run added and `runCount` + 1; a run with the saved id is left out of "before")).
  `AchievementsViewModel.saveWithCelebrations(save)` reads `celebrationBase` (null until the runs are loaded = nothing celebrated), calls
  `save` (`RunViewModel.confirmSave`) once and synchronously, so its phase guard still refuses a second tap; null = failed save = nothing.
  `RunScreen._saveReviewed` wraps the existing `confirmSave` with it (`RunViewModel` is unchanged) and passes the list to
  `ActivityDetailScreen(celebrations:)`, which shows it once after its first frame (never in preview mode; the list is emptied before it is
  shown, so a rebuild never replays it; try/catch so it can never stop the screen from opening). Views in `views/celebration/`:
  `celebration_motion.dart` (`CelebrationFrame`: every value of the 2.6 s timeline of `tool/preview/achievement_animation_preview.html`),
  `celebration_particles.dart` (44 confetti, 10 burst + 6 corner streamers, seeded Park-Miller generator, constants computed once, one
  `CelebrationPainter` with `repaint: controller`; everything fades out from t = 0.92 so nothing freezes in the air; lower the two streamer
  counts to 6 + 4 if the realme C55 drops frames), `celebration_overlay.dart` (`showCelebrations` = `showGeneralDialog`; ONE
  `AnimationController`; medal with overshoot and turn, glow, two rings, shine (`ShaderMask` srcATop, only on the medal's pixels), text,
  late "Continue" (`PillButton`, not tappable before t = 0.5, closes once); "1 OF N"; one medium haptic tick per badge; back closes it).
  Colours `AppColors.primaryLight`, `celebrationScrim`, `celebrationGlow*`, `celebrationShine*`, `confettiTheme` / `confettiAccent` (the
  accents are used nowhere else). Texts in `utils/achievement_format.dart` (`celebrationEyebrow`, `celebrationTitle`,
  `achievementUnlockedLine`, `recordChangeTexts`, `celebrationCounter`). Debug builds only: long-press the "Achievements" title on
  Profile to play `debugSampleCelebrations()` (behind `kDebugMode`, not in release or profile builds).
- `tool/seed_events/`: Node + firebase-admin script that validates and writes events JSON
  (`--dry-run` first). Its service-account key must never be committed.
- Tests in `test/`: `geo_utils_test`, `run_session_test`, `format_test`, `event_rules_test`,
  `event_regions_test`, `running_event_test`, `leaderboard_rules_test`, `rank_viewmodel_test`,
  `run_detail_test`, `sync_text_test`, `prediction_test`, `home_stats_test`, `home_viewmodel_test`, `home_format_test`,
  `progress_chart_test`, `weekly_goal_test`, `user_profile_test`, `next_target_test`, `app_fonts_test`, `route_fit_test`.
  Widget tests: `rank_list_card_test` (layout at 360 / 600 / 900 px with long Chinese and Malay names, row and hairline right edges,
  own-row inset, badge semantics, bar animation and bars following their runner), and the motion tests `app_motion_test`,
  `pressable_scale_test` (press, cancel, scroll, nested, disabled, haptic only on a completed tap), `pressable_sites_test` (the real
  `PillButton`, bottom-nav Run button, `RunRow`, `EventCard` keep their tap, size and semantics), `animated_number_test`,
  `animated_fill_bar_test`, `progress_section_test` (fixed chart height, cross-fade, quick switching, same-selection data). The review step:
  `run_review_test` (hints and their limits), `run_viewmodel_test` (hand-written fakes that `implement` `LocationTrackingService` and
  `ActivityRepository`, so no Firebase and no GPS; phases, one write only, failed save, discard) and `activity_detail_preview_test` (preview mode
  and `RunReviewBar`).
  Admin events: `event_form_rules_test`, `event_form_viewmodel_test`, `admin_events_viewmodel_test` (also `AdminViewModel`),
  `admin_screens_test` (admin row, list, filter, empty / error, form banner, back and cancel dialogs, offline message); fakes in
  `test/admin_fakes.dart`. Achievements: `achievements_test` (5.0 vs 4.99, 10.0 vs 9.99, 9 vs 10 runs, no goal, zero runs, labels),
  `personal_bests_test` (valid-run and 60 s gap filter, 4 vs 5 splits, ties, baseline vs broken, several broken at once),
  `achievements_viewmodel_test`, `achievements_section_test` (cards, greyscale, sheet, columns, sideways scroll, missing image).
  Celebration: `celebrations_test` (nothing new, first run = First Run only, several at once and their order, already unlocked, 9 -> 10
  runs, weekly goal crossed / already reached / none, equal record, invalid pace, 60 s gap, saved run already in the stream, texts),
  `celebration_particles_test` (timeline end points, overshoot, button gate, reduced variant, 44 / 10 / 6, seed, mixed palette, nothing
  left at t = 1), `saveWithCelebrations` group in `achievements_viewmodel_test` (failed save, not loaded, retry, "before" read first),
  `celebration_overlay_test` (texts, one haptic per badge, Continue only at the end and only once, "1 OF 2", record variant, reduced
  motion, dispose mid-way, phone / landscape / tablet), `activity_detail_celebration_test` (once, no replay on rebuild, never in preview).

## 6. Firestore (NoSQL; the ERD is a logical model)
```
users/{uid}                          displayName, age?, heightCm?, weightKg?, weeklyGoalKm?, totalDistanceKm, runCount, createdAt, updatedAt
users/{uid}/activities/{id}          startedAt, endedAt, durationSeconds (moving), distanceKm, route: [GeoPoint],
                                     weekId ("2026-W43"), splitSeconds: [int] (per full km), maxGapSeconds, createdAt
leaderboards/{weekId}/entries/{uid}  displayName, totalDistanceKm, updatedAt   (rank is NOT stored)
events/{slug}                        name, description, date ("yyyy-MM-dd"), stateCode, city, venue, organiserName, officialUrl,
                                     status, registrationDeadline? ("yyyy-MM-dd"), updatedAt,
                                     categories: [{name, distanceKm (number or null = time-based), registrationUrl}],
                                     imageUrl? (https link to an image on the organiser's site; seeded or set in the admin form;
                                     the app stores no image)
                                     (seeded from JSON by tool/seed_events, or written by an admin from "Manage events";
                                     ids: seeded = slug of the name, admin-created = slug of the name + "-yyyy-MM-dd")
admins/{uid}                         (no fields needed; the document existing = admin; created by hand, never written by the app)
```
Events rules (implemented in `domain/event_rules.dart`, unit-tested):
- Dates are **date-only strings** in Malaysia time, not Timestamps. ISO strings sort in time
  order, so `where('date', >= todayKey).orderBy('date')` works. Today = `malaysiaDateKey(now)`.
- `status` is a manual override only: `open` (default, no override), `closed`, `cancelled`.
  `upcoming`/`past` are never stored; they come from `date`.
- Shown registration state: cancelled > closed > (today > registrationDeadline ? closed : open).
  The deadline day itself is still open. No deadline = trust `status`.
- List: date >= today, cancelled removed on the device, optional 30/90-day window on the
  device, sorted by date then name. Closed events stay visible with a "Registration closed"
  badge and no register link (official website link only).
- One query loads every upcoming event (`date >= today`, ordered by date, limit 200). The region
  filter, the 30/90-day window and the per-region counts are computed on the device, so **no composite
  index is needed** (single-field `date` only). Revisit if events ever reach the thousands.
- UI follows the Stitch mock-ups: map of Malaysia with one pin per region (`domain/event_regions.dart`;
  12 regions, e.g. "Selangor & KL" = SGR+KUL+PJY, "Sabah & Labuan"), bottom card with the next event,
  list screen with empty state ("Clear filters", "Browse other states"), detail screen.
  Not built on purpose (no data / out of scope): search, category chips (Trail etc.), price,
  capacity, start time, bookmarks, event photos, "Selling Fast"/"Early Bird" tags, zoom buttons.
- Zoomed out (scale < `clusterBelowScale` 0.6) the 10 Peninsular pins are drawn as one "Peninsular Malaysia" pin
  (`showPeninsulaCluster`, `peninsulaClusterPin`); tapping it zooms to `peninsulaBox` (`fitMapBox`), which expands the pins.
  Read the map scale from `Matrix4.entry(0, 0)`, never `getMaxScaleOnAxis()` (the z axis is always 1). Map labels stay 10 px.
- Map image `assets/images/malaysia_map.png` (1197x513, transparent). Pin and view coordinates in
  `event_regions.dart` are pixels of that image, estimated by eye; replacing the image means redoing them.
- Past sample events are named with a `[TEST]` prefix.
Leaderboard rules (implemented in `domain/leaderboard_rules.dart` and `RankViewModel`, unit-tested):
- Week = ISO week in Malaysia time (`weekIdFor`); header shows "26 Oct - 1 Nov" and "Resets in N days"
  ("Resets tomorrow" on Sunday), reset = Monday 00:00 Malaysia time.
- Top list: `orderBy('totalDistanceKm', descending: true).limit(50)` (single-field, no composite index).
  Entries with a total <= 0 are ignored. Equal totals share a rank ("1, 2, 2, 4"), ties ordered by name then uid.
- Own place: read `entries/{uid}`. If in the top list, use the list rank. Otherwise
  rank = (count of entries with a strictly larger total, via Firestore `count()`) + 1. The count query needs
  the network; offline the pinned card shows the total with "Rank unavailable".
- States: loading, error (Try again), empty week (card with "Start a run"), list, list + pinned own card
  (outside top 50), list + "You haven't run this week" card (not designed in Stitch; added on purpose).
- Next goal (one muted line on the runner's own row / pinned card, none in the "haven't run" card). Equal totals share a
  rank, so the target is the nearest entry above with a **strictly larger** total (rank 4 in "1, 2, 2, 4" chases rank 2).
  Rank 1 (also when tied) is `Leading`: lead = my total minus the nearest strictly smaller total, or "You're in the lead" if
  nobody is below. Outside the list: gap to the LAST entry of a full top list ("to reach the top 50"). No run, empty list or
  unknown rank (offline) = no line. Gaps are shown rounded UP to 0.1 km (a positive gap never shows 0.0); a runner whose
  total equals the last entry of the full list sees "Tied with the top 50 cut-off".
- Last week: a quiet outline chip with a history icon next to the "Resets ..." chip in the header ("Last week: #3 · 12.40 km";
  it wraps to its own line on a narrow phone). `previousWeekId(now)` = `weekIdFor(now - 7 days)`
  (2026-01-05 is in 2026-W02, so its last week is 2026-W01; 2027-W01 is preceded by 2026-W53). Cost: one `get` of
  `entries/{uid}` + one `count()` (only if there was a run) per week id per app session, read after the current week has
  been shown; cached in the ViewModel. A failed read shows nothing (retried on the next load) and never breaks the tab;
  a missing rank (count failed offline) shows the total only. Only the runner's own result is read, never other users' data.
- Look of the top list (4 Nov): ONE grouped white card (radius 24, `AppShadows.card`); rows have 15 px side padding and are
  separated by a 1 px `AppColors.hairline` that starts under the avatar and ends at the same 15 px right padding as the
  content; none next to the runner's own row, which has an `AppColors.tint` fill with an amber outline, inset 9 px from the
  card edge (margin 9 + border 1.5 + padding 4.5 = 15, so its content lines up with the other rows). Rank badge by rank VALUE (`medalForRank`,
  ties share it): 1/2/3 = solid circle `medalGold` / `medalSilver` / `medalBronze` (number `ink` on gold and silver, white on
  bronze), rank >= 4 = plain number, no medal in the pinned card. Avatars: pale tint for others, solid `primary` for the
  runner. The whole tab is a column of at most `rankContentMaxWidth` (600 px) in the middle on tablets. Loading shows
  `RankSkeletonCard` (same card, placeholder rows). Long names ellipsize; the km number is a `StatValue` (max 120 px).
- Bar under each row of the top list: width = row total / rank-1 total, clamped to 0..1 (`rankBarFraction`; null = no bar
  when the leader total is <= 0 or not finite), aligned with the avatar. Leader (rank 1) and own row `AppColors.primary`,
  every other bar `AppColors.outlineVariant`, track `AppColors.hairline`, decorative (`ExcludeSemantics`). Not drawn in
  the pinned card (the leader is not in view). Drawn by `AnimatedFillBar`: grows from 0 once when a row first appears and moves
  when its total changes; rows are keyed by uid, so a bar follows its runner when the order changes.
- Not built on purpose: bell icon, JRUN brand row, avatars/photos, friends, past weeks, per-run detail.
- Display names are visible to every signed-in user (privacy note for the report / usability test consent).
Rules summary: `signedIn()` = authenticated AND `email_verified`; users and their activities are
owner-only; leaderboard entries readable by any signed-in user, writable by the owner,
no delete; events readable by any signed-in user and (since 20 Nov, once the rules are published) created / updated only by an
admin (`exists(/databases/$(database)/documents/admins/$(request.auth.uid))`), never deleted; `admins/{uid}` readable only by that
user, never written by the app. A single-field index exemption for `activities.route` exists.
Known limitation: leaderboard totals are written by the client (no Cloud Functions), so
they can be tampered with. Malaysian states are a Dart constant list, not a collection.
Use `WriteBatch`, not transactions (transactions need to be online). The one exception is the admin event save, which must NOT
work offline (see "Admin event management" in section 5).

## 7. Design system ("Kinetic Amber"; `docs/DESIGN.md` and the Stitch HTML mock-ups are not in this repository, so the values below and `lib/theme/` are the source of truth)
Colors: canvas `#FAF7F1`, surface `#FFFFFF`, tint `#FDEFE2`, amber primary `#DE8A46`,
dark amber (text links) `#914C09`, sage `#4E9F6E`, coral `#E06D53` (**only** pause/stop/warnings), leaderboard medals `#D9A91E` / `#A7ADB4` / `#A8693A`,
ink `#2B2420`, muted `#6B6158` (darkened 29 Oct), error `#BA1A1A`. Fonts (revised 29 Oct): Barlow
Condensed (page titles and numbers, tabular figures, `AppText.number(size)`), Plus Jakarta Sans
(everything else); Lexend is no longer used. Main-tab titles use `AppText.headlineLg` at the top left; sub-pages with a
back button use it too. The app caps the system font scale at 1.15 (`main.dart`). Labels are sentence case ("Avg pace", "Log in"); only date
badges, "GPS" and the map's sea label are uppercase. Bar charts: normal bars ink, the highlighted bar
(today / fastest split) amber. Sections on Home and detail screens are flat (hairlines, no cards).
Pill buttons (56 px), cards radius ~24, inputs radius 16.
Use `AppColors` / `AppText`; do not hard-code colors. The Stitch mock-ups (not in this repo) were **references**:
several mock-ups contain features that do NOT exist and must not be built (see section 8).

## 8. Scope decisions
Weekly challenges (server-defined, same task for everyone) are removed: not possible on Spark without Cloud Functions.
Decided 28 Oct and now implemented: a **personal weekly distance goal** (optional `users.weeklyGoalKm`, set in the profile form, progress on
Home; implemented 1 Nov, device test passed) and a **daily-run streak** (derived on device from activities, Malaysia dates; shown in
the Home statistics, verified 29 Oct). **Badges**: decided 11 Nov NOT to build (too close to the 13 Nov freeze); **reversed on 23 Nov at the
student's request**: exactly 5 achievements and 4 personal bests, derived in memory and never stored (section 5). Do not add more of them.
Always call the goal a "weekly goal", never a "challenge".
**Admin event management** (decided 20 Nov for the supervisor review on 24 Nov, after the freeze): add / edit events in the app for
admins only. Not built on purpose: delete, notifications to runners, entry counts, refunds, archive, an admin dashboard, a separate
admin app, image upload (no Cloud Storage on Spark). The Stitch mock-ups for it (Roster / Live navigation, Garmin / PRO / QR widgets,
map preview, "participant checkout") are references only.
Removed on purpose: avatar upload, Google sign-in, phone
verification, shop/orders/e-tickets, third-party tracking apps, email change, settings
page, calories, heart rate, sharing, bookmarks, elevation, "GPS verified", route naming, stored badges or any badge beyond the 5 + 4.
Splits are in scope (km | pace | bar; no elevation column).

## 9. Conventions
- Business logic goes in `domain/` or ViewModels, never in widgets. Firestore only
  through repositories. English UI strings. Small, reviewable diffs.
- Add or update unit tests for any change in `domain/` or `utils/`.
- The pubspec package name is `JRun` (mixed case), so test imports must be `package:JRun/...`, **not** `package:jrun/...`
  (this broke the Rank and prediction tests once each).
- Motion: take durations and the curve only from `AppMotion` and read every duration through `AppMotion.of(context, d)`, so Android's
  "Remove animations" makes it instant. An animation is a transition only: it never delays data, nothing loops, there is at most
  one animation at a time on a screen (a number and the bar that shows the same value count as one), and no `AnimationController`
  is created in `build`. Prefer implicit widgets (`TweenAnimationBuilder`, `AnimatedScale`, `AnimatedSwitcher`). Press feedback is
  `PressableScale` with its builder API; do not wrap an `InkWell` or button from the outside, and do not use it on text fields, the map,
  `views/run/` or the hold-to-finish control. A number or bar moves on a CHANGE only (a number's first build shows the final value, a
  bar grows from 0 once). A new animated widget needs a widget test, including one with reduced motion
  (`MediaQuery.copyWith(disableAnimations: true)`); do not use `pumpAndSettle` (pump explicit durations; a controller is only done
  after MORE than its duration, so pump 16 ms extra).
  The one written exception is the celebration after a save (`views/celebration/`, 2.6 s, decided with the student 23-24 Nov): it is
  its own full-screen route over the saved run, plays once per badge, waits for "Continue" and never delays the save. It still reads
  its duration through `AppMotion.of`, so with "Remove animations" it shows its end state at once, without confetti or streamers.
  Its uppercase eyebrow ("ACHIEVEMENT UNLOCKED", "NEW PERSONAL BEST") and counter ("1 OF 3") are the student's design.
- Commit style: `feat(scope): ...`, `fix(scope): ...`. Do not commit unless asked.
- Keep `docs/` in sync: when you change a data field or a class, tell the student which
  diagram/report sections need updating (class diagram, ERD, data dictionary).
