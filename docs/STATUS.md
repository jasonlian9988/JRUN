# STATUS (as of 2026-10-24)

## Done
- Environment, Firebase (Spark, Firestore Standard, asia-southeast1), GitHub (private, SSH).
- Auth: login, register, forgot password, **email verification gate**, reset password for
  signed-in users. Verified on device. Rules with `email_verified` are published.
- Profile: first-run setup (display name required; age/height/weight optional), profile page,
  edit profile. Profile counters `totalDistanceKm`, `runCount` exist.
- Navigation shell with floating bottom nav (Home / Events / Run / Rank / Profile).
- Run flow: GPS preview -> Start (foreground service) -> pause/resume -> hold-to-finish ->
  save (batch) -> detail page. History list with route thumbnails and "Waiting to sync".
- Detail page: OSM map, distance, duration, avg pace, km splits, GPS-gap warning.
- Unit tests for geo utils, RunSession (distance, pause, spike, splits, gaps), formatting.
- A real 1.28 km screen-off run was recorded and shown correctly on a real phone.

## Known problems (priority order)
1. **Screen-off tracking is unreliable on the realme C55.** Same phone, same route:
   Run screen run OK (1.28 km); GPS lab run delivered only 2 fixes during ~6 min of
   screen-off (longest gap 142 s). Hypothesis (unverified): Android/realme throttles
   location for the app when the foreground service is not effective or battery
   management restricts it. Mitigations added: `maxGapSeconds` stored per run, live
   "no GPS update" warning, battery-settings tip with a button to app settings.
   Needed: 3 repeat screen-off runs after setting JRun battery usage to Unrestricted.
   Fallback if still unstable: keep the screen on while running (wakelock) and document it.
2. **Map tiles sometimes go blank during a run** (route polyline stays). Debug builds show
   a counter of failed tiles. Check that `AppConfig.userAgentPackageName` was set to the real
   applicationId. Hypotheses: failed tiles are not retried after screen-off, or OSM throttling.
3. **Distance accuracy**: four 200 m trials gave raw +4..+11 %, threshold filter +0..+8 %,
   median-of-5 -8..+5.5 % (n=3, true distance itself uncertain by a few % on a track). The
   200 m tests unfairly penalised the smoothing lag (fixed by tail flush). Needs 1+ km tests.
4. No in-app notification permission request (permission_handler removed).
5. Fonts are fetched at runtime; bundle them before the testing phase.
6. Logging out with unsynced offline activities loses them (rules reject unauthenticated writes).
7. App process killed by Android during a run = run lost (no crash recovery). Document as limitation.
8. Confirmed 26 Oct: `flutter analyze` and `flutter test` pass for the splits package and
   `AppConfig.userAgentPackageName` is set to the real applicationId. Still unconfirmed: whether the
   Firestore docs from a real run look right.

## Not built yet (planned)
- **Events (Sprint 3): code written 26 Oct (v2: map UI from the Stitch designs), not yet compiled or
  verified on device.** 16 events (2 `[TEST]` past ones) pass the seed script dry-run. To do:
  `flutter pub add url_launcher`, make sure `assets/images/malaysia_map.png` is in pubspec assets,
  seed Firestore (no composite index needed), run analyze/test, then check on the phone: pins sit on
  the right states (adjust `pin` in `event_regions.dart`), Peninsula/Borneo switch, tap pin -> card ->
  list, empty state, state sheet, 30/90-day chips, detail page, open link, offline.
- **Home (Sprint 4):** weekly/monthly distance summary + chart (fl_chart), recent runs, prediction card.
- **Rank (Sprint 4):** weekly leaderboard from `leaderboards/{weekId}/entries` (top 50, rank computed on read).
- **Prediction (Sprint 4-5):** Riegel default, optional per-user fit; show only when enough runs.
- Logout warning when unsynced runs exist; offline behaviour tests; font bundling; test plan.

## Schedule
| Dates | Plan |
|---|---|
| to 26 Oct | Run flow saved and visible in history (essentially done); resolve screen-off reliability |
| 27 Oct - 2 Nov | Events; history polish; offline/pending indicators; weekly real runs |
| 3 - 9 Nov | Home charts, leaderboard, prediction logic |
| 10 - 13 Nov | Prediction UI, font bundling, test plan, **feature freeze 13 Nov** |
| 16 - 20 Nov | Testing (20 Nov final system testing), 5-8 person usability test |
| 21 - 29 Nov | Bug fixes, report chapters (implementation, testing), update class diagram + ERD |
| 30 Nov - 4 Dec | Draft report (4 Dec) |
| 7 - 11 Dec | Final report (11 Dec) |
Cut order if behind: events map -> dropdown; leaderboard minimal; Home charts -> numbers only;
prediction -> Riegel only. **Never cut**: GPS tracking, offline sync, development log.

## Documents that lag behind the code (tell the student when you touch them)
- Class diagram and ERD in the report do not match the code yet: `RunningActivity` now has
  `splitSeconds`, `maxGapSeconds` and no stored pace/speed; `UserProfile` has optional
  age/height/weight plus counters; `RunSession`, `RunViewModel`, `ActivityRepository` are new;
  `PerformancePrediction` is not persisted; `MalaysiaState` is a constant, `EventCategory` is
  embedded; `rank` is not stored; `AuthRepository` has email-verification methods.
- The report (`docs/FYP_Report_text.md`, images removed) still contains known errors: references to
  weekly challenges/badges, "Firebase is free for education", Google Maps, iOS support, template
  leftovers ("Recycling Management System"), informal sentences in 1.1.2/1.1.3, Algorithm 4
  (leaderboard should be incremental, not a full scan), the ML section (see AGENTS.md section 3).
  Do not "fix" the report unless asked; do tell the student what is wrong.
