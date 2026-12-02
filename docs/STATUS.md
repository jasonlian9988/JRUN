# STATUS (as of 2026-11-21, checked against the code and `flutter test` 493/493 on `main`)

Test devices: realme C55 (phone) and Xiaomi Pad 6 (tablet). Write down their Android versions for the report's test chapter.

## Done
- Environment, Firebase (Spark, Firestore Standard, asia-southeast1), GitHub (private, SSH).
- Auth: login, register, forgot password, **email verification gate**, reset password for
  signed-in users. Verified on device. Rules with `email_verified` are published.
- Profile: first-run setup (display name required; age/height/weight/weekly goal optional), profile page,
  edit profile. Profile counters `totalDistanceKm`, `runCount` exist.
- Navigation shell with floating bottom nav (Home / Events / Run / Rank / Profile).
- Run flow: GPS preview -> Start (foreground service) -> pause/resume -> hold-to-finish ->
  save (batch) -> detail page. History list with route thumbnails and "Waiting to sync".
- Detail page: OSM map, distance, duration, avg pace, km splits, GPS-gap warning.
- Unit tests for geo utils, RunSession (distance, pause, spike, splits, gaps), formatting.
- A real 1.28 km screen-off run was recorded and shown correctly on a real phone.
- **Events (Sprint 3)**: map with region pins, state filter sheet, list/detail screens, pin-tap
  zoom animation with a conditional recentre button (shown only when the view has moved from
  rest) as a safety net for an `InteractiveViewer` pinch edge case. Verified on device 28 Oct,
  including the recentre button. 16 events seeded (2 `[TEST]` past ones), `flutter analyze` /
  `flutter test` clean.
- **Logout warning for unsynced runs**: the Log out button reads the newest 30 activities from the
  local Firestore cache (works offline), counts the ones with `hasPendingWrites`, and if any are
  pending shows "N runs have not been synced yet..." with a destructive "Log out anyway" button
  instead of the plain confirm dialog. Only warns — choosing "Log out anyway" still loses the runs
  (Known problem 6: no server to delay sign-out on Spark). **Verified on device 29 Oct** (wording,
  singular/plural, "Log out anyway" still loses the run as expected, normal dialog when nothing
  pending).
- **Home (Sprint 4)**: this week's distance/runs, 7-day strip, daily streak, race prediction card
  (General estimate below 5 valid runs, Personal estimate at 5+, "How estimates work" explanation
  sheet), recent runs list linking to the activity detail screen. Reads the last 60 days (limit 60,
  `homeWindowDays`) with one `startedAt` query. **Verified on device 29 Oct.**
- **Home Progress chart**: Week | Month toggle, Distance | Pace | Runs chips, summary line, tooltips. Distance/Runs = bars
  (today solid amber), Pace = line (lower = faster, axis not inverted). **Month = rolling last 30 days** (`monthWindowDays`), not
  the calendar month, which would be almost empty at the start of a month. Pure logic in `domain/progress_chart.dart`
  (`buildProgress`, axis helpers) with unit tests; widget in `views/home/progress_section.dart`. `flutter analyze` 0 errors,
  `flutter test` 191/191 (29 Oct; one test-only `num`/`double` literal fixed). **Verified on device 29 Oct.**
- **Home chart fix and polish (16-17 Nov, committed 17 Nov on branch `fix/home-chart`, merged into `main` 20 Nov by fast-forward; the student
  reported on 20 Nov "home chart没问题了", without a per-item report and without naming the device)**: found on the Xiaomi Pad 6: one
  0.10 km run at 38'58" /km gave the pace chart 36 y-axis labels on top of each other (`paceAxis` used a fixed 60 s step; Week had the same
  bug). Fixes: (1) the pace axis has at most 6 intervals (`maxPaceAxisIntervals`; steps 30 s, then 1, 2, 5, 10, 15, 30, 60 min); (2) the
  axis is sized from the paces inside the prediction's running window (150-720 s/km) when there are any (`paceAxisFor`), and a day
  outside the axis is drawn on its edge with a hollow dot while its tooltip keeps the real pace; the data, the summary line and Home's
  "Avg pace" are unchanged; (3) y-axis labels stay on one line and shrink instead of wrapping (found by the new test: "12.5 km" or a
  large system font could wrap into the label below). Polish the student asked for after the freeze: the bars of a new bar chart rise
  from 0 once (fl_chart's own animation with `AppMotion.long`; instant with "Remove animations"), bar width follows the chart width
  (`progressBarWidth`: 5 / 14 px on a phone as before, up to 14 / 32 px on a tablet), the pace line has the soft fill of the run detail
  pace chart (`AppColors.primaryFill`, now shared by both), and the distance axis uses the steps 1, 2, 3, 4, 5, 6, 8, 10 (`niceAxisMax`;
  with 1, 2, 5, 10 a 5.27 km longest day gave a 10 km axis and bars of half the height; now 6 km) and is never smaller than 1 km (a
  0.1 km axis showed the label "0.1 km" twice). Tests: +23 (`progress_chart_test` 12, `progress_section_test` 11); mutation
  checks: 8 of 8 broken versions were caught. `flutter analyze` 0 errors (10 info hints, none new), `flutter test` 375/375 on this branch
  (the first line of this file is left alone on purpose: `feature/run-review` changes it too). Checked without a device: the chart was
  rendered to images from a widget test with the bundled fonts at 360 px and 800 px. Known limits: on a phone the chart is below the first
  screen, so the first rise can be over before the user scrolls to it; a pace under 2'30" /km on the bottom edge is covered by unit tests
  only.
- **Prediction starts from the best run (17 Nov, committed on branch `fix/home-chart`, merged into `main` 20 Nov; the student's 20 Nov
  report covered the chart, the prediction card was not mentioned separately)**: the student saw
  "5K 39:30 · Personal estimate · based on 6 runs" next to a recorded 5.27 km in 32:12. Cause: the personal estimate was the fitted
  line, i.e. an average run, and the easy runs (9'16", 9'45" /km) counted as much as the good one; the slope was clamped to 1.00, so
  the estimate was the average pace (7'54" /km) times the distance. Now both estimates scale the runner's best run of 2 km or more
  (`bestEffort`: smallest T / D^b) and the fit only supplies the exponent (see "Prediction spec"). The general estimate changes only
  when a longer run at a slightly slower pace is the better run. Changed: `domain/prediction.dart` (`predictRaces`, new `bestEffort`;
  `fitPersonal` and every threshold are unchanged), the two paragraphs of "How estimates work" in `home_tab.dart`. Tests: +9 in
  `prediction_test` (numbers checked against an independent calculation; 5 of 5 broken versions were caught); `flutter analyze`
  0 errors (10 info hints, none new), `flutter test` 384/384. To check on the device: the student's account should now show a 5K of
  about 30:30 if the 27 Oct run is the best one. Report: the FR10-FR12 text and the ML chapter must describe this rule.
- **Admin event management (20 Nov, committed as `5a93958` on branch `feature/admin-events` and merged into `main` 20 Nov, NOT verified on device; for the
  supervisor review on Tue 24 Nov)**: an account with a document at `admins/{uid}` sees "Manage events" (with an "Admin" chip) in
  Profile: a list of every event (past ones too, labelled "Past"; "Deadline passed" for open events whose deadline is over) with
  All / Open / Closed / Cancelled chips, and an add / edit form with the fields of `events/{slug}` (name, description <= 500,
  date and optional deadline from a date picker, state, city, venue, organiser, https official link, status Open | Closed | Cancelled,
  categories with an optional distance and link). Inline errors plus "N items need attention", Save only when valid, "Discard
  changes?" on back, "Mark this event as Cancelled?" when the status changes to Cancelled, "Event saved" snackbar. No delete anywhere.
  Saving is a Firestore transaction on purpose (only online; offline: "No connection, event was not saved" and nothing is queued).
  Details and file list: AGENTS.md section 5. Tests: +59 (`event_form_rules_test` 23, `event_form_viewmodel_test` 17,
  `admin_events_viewmodel_test` 8, `admin_screens_test` 11); mutation checks: 14 of 14 broken versions were caught. `flutter analyze`
  0 errors (10 info hints, none new), `flutter test` 443/443. **Still to do by hand (Firebase console)**: publish the new rules for
  `events` and `admins` (until then every save fails with "This account is not allowed to change events." and the row stays hidden for
  everyone), create `admins/<uid>` for the demo account. Decisions with the student (20 Nov): https links only and description, venue,
  organiser required (same as the seed script); a transaction instead of a timed-out plain write. Report: needs a new FR row and use
  case (admin adds / edits events), the `admins` collection in the ERD and data dictionary, and the new classes in the class diagram.
  **21 Nov additions (committed on `main`, NOT verified on device)**: (1) the "Manage events" title has a line of
  its own (next to the back button and "Add event" it was scaled down on the student's phone; new widget test at 360 px); (2) an
  optional "Image link (optional)" field with a live preview (the student asked for image upload; upload is not possible on Spark, so
  the admin pastes the https address of the organiser's image, like the seeded events; a cleared link deletes `imageUrl`). Limits for
  the report: the image lives on someone else's site and can disappear (the app then shows its placeholder), and organisers' promotional
  images are used for an academic prototype only. Tests: +6, `flutter analyze` 0 errors (10 info hints, none new), `flutter test`
  493/493; 4 of 4 broken versions of the image rules were caught. The student's first device check (20 Nov, on a phone reported by adb
  as NTH-NX9, not the realme C55): the "Manage events" row and list appear for the admin account.
- **Achievements and personal bests, Phase 1 (23 Nov, branch `feature/achievements` from `main` a4d331f, NOT committed, NOT verified on
  device)**: the 11 Nov "no badges" decision was reversed at the student's request. On the Profile tab, above "Log out": "Achievements"
  (5 cards: First Run, 5K Finisher, 10K Finisher, 10 Runs, Weekly Goal Reached; locked = grey medal + progress line + thin bar; tap =
  sheet with the description) and "Personal bests" (4 cards: longest distance, longest time, fastest 1 km, fastest 5 km; "--" before a
  record). Everything is derived in memory from the profile counters and ONE bounded stream of the newest 200 runs; nothing is stored,
  no schema change, no new dependency (pubspec: only `assets/medals/`). Rules and file list: AGENTS.md section 5. Decisions with the
  student (23 Nov): runs with a GPS gap over 60 s set no record; the weekly-goal achievement locks again every Monday; the sections sit
  above "Log out". Tests: +44 (`achievements_test` 12, `personal_bests_test` 18, `achievements_viewmodel_test` 5,
  `achievements_section_test` 9); 13 of 13 broken versions of the rules were caught (one first try failed to compile and was redone);
  `flutter analyze` 0 errors (10 info hints, none new), `flutter test` 537/537. Rendered without a device at 360 and 800 px with the real
  medals: found that `ach_10k.png`, `ach_10runs.png` and `pb_longest_time.png` (500x500) fill only 59-67 % of their canvas against 94-95 %
  for the other six, so those three medals look smaller; they need to be exported again cropped like the others.
- **Celebration after a save, Phase 2 (24 Nov, same branch, NOT committed, NOT verified on device; the student asked for it before Phase 1
  was checked on the realme C55)**: after "Save run" succeeds, what the run newly unlocked or broke plays over the run detail screen,
  one after another ("1 OF N"): scrim, medal with overshoot and turn, glow, two rings, shine, text sliding up, "Continue"; 44 confetti
  pieces and 16 streamers in a mixed palette; one haptic tick per badge. Achievement variant "ACHIEVEMENT UNLOCKED"; record variant "NEW
  PERSONAL BEST" with "old -> new". Before / after are computed in memory from the same inputs (nothing stored, no schema change, no new
  dependency, `RunViewModel` and its save methods unchanged; only `RunScreen._saveReviewed` wraps `confirmSave`). A failed save, a
  second tap, runs not loaded yet or any error = no celebration; shown once, never on a rebuild, never on the review page. With "Remove
  animations" the end state appears at once, without confetti (the spec said "fade only"; the app's rule that every duration goes
  through `AppMotion.of` makes it instant instead). Debug builds: long-press "Achievements" on Profile plays two samples. Files and
  rules: AGENTS.md section 5. Tests: +42 (`celebrations_test` 13, `celebration_particles_test` 12, `achievements_viewmodel_test` +5,
  `celebration_overlay_test` 9, `activity_detail_celebration_test` 3); 13 of 13 broken versions were caught (one first try did not apply
  because of CRLF line endings and was redone); `flutter analyze` 0 errors (10 info hints, none new), `flutter test` 579/579. Rendered
  without a device at 360x720, 740x360 and 800x1280 with the real fonts and medals; it matches the HTML reference. Known limits: (1) if the
  runs were never loaded on this phone (offline first start after a reinstall) the "before" can be incomplete, so 5K / 10K Finisher or
  the weekly goal could be celebrated a second time; records cannot (no previous value = baseline); (2) "Weekly Goal Reached" is
  celebrated again every week (agreed 23 Nov); (3) the frame rate on the realme C55 is unknown; debug builds are not representative and
  the debug trigger does not exist in profile builds, so the real check is a real save in a release build.

- **Activity detail redesign (28 Oct)**: full-bleed map behind a draggable sheet (same mechanic as Events), flat stat
  layout (Duration, Avg pace, Fastest split), per-km pace trend chart (`fl_chart`), Splits table with bars (normal = ink,
  fastest = amber). **Verified on device 29 Oct.** 4 Nov fix (code done, not yet verified on device): the route was fitted to the
  whole screen, so its lower part, the start marker and the OSM attribution were hidden behind the sheet; `StaticRouteMap` now fits the
  route into the area above the sheet and below the back button row and lifts the attribution above the sheet (`routeCameraFit`,
  `route_fit_test`).
- **Rank (Sprint 4)**: weekly leaderboard (top 50, own place pinned when outside it, empty-week and error states,
  pull-to-refresh). **Verified on device 29 Oct** (student's report: "no problems"). Not individually confirmed, so do
  not claim them in the report without checking: two accounts showing two rows, the outside-top-50 pinned card (needs
  `leaderboardLimit` temporarily set to 1), the empty-week state, and that the Firestore rules allow `list` on
  `leaderboards/{week}/entries`.
- **Rank extras (1-2 Nov; student reported all items of the 4 Nov device test list as passed)**: (A) one small line under the runner's own row, or in the
  pinned card, about the next goal ("2.3 km to reach #4", "You lead by 1.2 km", "You're in the lead", "3.5 km to reach the
  top 50"); (B) "Last week: #3 · 12.40 km" / "Last week: 12.40 km" (rank unknown, e.g. offline) / "Last week: no runs" under
  the week header. Pure logic in `domain/leaderboard_rules.dart` (`nextTargetFor`, `NextTarget`, `previousWeekId`,
  `LastWeekResult`), texts in `utils/rank_format.dart`, loading in `RankViewModel` (last week cached per week id, a failed
  read never affects the current week). No schema change, `LeaderboardSource` unchanged (it already took a week id).
  Also (2 Nov): a 4 px proportional bar under every row of the top list (share of the rank-1 total, `rankBarFraction`;
  amber on the runner's own row, 40% amber on the others, none in the pinned card or when the leader total is not
  positive), and the last-week line is now a quiet outline chip with a history icon next to the reset chip (it wraps to
  its own line on a narrow phone). `flutter analyze` 0 errors, `flutter test` 272/272. The 4 Nov test used hand-made entries in
  `leaderboards/2026-W45` and the real W44 result ("Last week: #2 · 12.80 km"); the screenshot is from the Xiaomi Pad 6,
  the realme C55 was not reported separately.
  **Restyle (4 Nov, code done, NOT yet verified on device)**: the top list is one grouped white card with hairline dividers,
  solid gold/silver/bronze medal circles for rank values 1-3 (ties share a medal, `medalForRank`), amber bars for the leader
  and the runner and neutral bars for the rest, a skeleton card while loading, and the tab is capped at 600 px on tablets.
  New `rank_list_card_test` (layout at 360/600/900 px, badge semantics); `flutter analyze` 0 errors, `flutter test` 302/302.
  White text on the bronze medal is about 4.4:1 (AA needs 4.5:1 for small text).
- **Design unification (29 Oct)**: one look across the whole app. Barlow Condensed for page titles and numbers
  (`AppText.number(size)`), Plus Jakarta Sans for everything else (Lexend removed), `AppColors.muted` darkened to
  `#6B6158`, sentence-case labels, bar charts with ink bars and one amber highlight, flat sections on Home. Main-tab
  titles share one style (`AppText.headlineLg`, top left); sub-pages with a back button use it too. Shared widgets:
  `RunRow` (Home + Run history), `StatValue` (a number + unit that shrinks to fit instead of showing "6'..."). System
  font scale is capped at 1.15 in `main.dart`. Events date chips are three equal-width pills. **Verified on device
  29 Oct** (numbers were truncated on one of the test devices; fixed with `StatValue`).
- **Events map clustering (29 Oct)**: zoomed out, the 10 Peninsular pins merge into one "Peninsular Malaysia" pin with
  the total count; tapping it zooms to the Peninsula and the region pins expand (`clusterBelowScale` 0.6,
  `peninsulaBox`, `fitMapBox` in `domain/event_regions.dart`). Verified on device 29 Oct. Bug to remember: read the map
  scale from `Matrix4.entry(0, 0)`, not `getMaxScaleOnAxis()` (z is always 1). `flutter analyze` 0 errors, `flutter test`
  199/199.
- **Weekly goal (1 Nov, student reported the on-device test passed)**: optional `users/{uid}.weeklyGoalKm` (km, 1-200, one
  decimal), set in the profile form, both at first-run setup and in Edit profile ("Weekly goal (km)", empty removes it), shown on Home under the week distance as a
  progress bar + "12.4 / 20 km", "Goal reached" in sage, or a "Set a weekly goal" link that opens Edit profile.
  Pure logic in `domain/weekly_goal.dart` (`parseWeeklyGoal`, `goalProgress`), labels in `utils/home_format.dart`
  (`goalProgressLabel`), shared `views/profile/edit_profile_flow.dart` (`openEditProfile`). Clearing writes
  `FieldValue.delete()`. Firestore rules need no change (`users/{uid}` is owner read/write, no field whitelist).
  Found on the way: `ProfileStore.addRun` rebuilt the profile without the goal, so it vanished after every run;
  fixed and covered by a test. `flutter analyze` 0 errors, `flutter test` 226/226. Renaming in Edit profile now also
  updates this week's leaderboard entry (`syncLeaderboardName`, found 1 Nov: the Rank tab kept the old name). The
  individual checklist items were not reported one by one.
- **Motion pass (4 Nov, committed 11 Nov as `71c18fb`; the student reported on 11 Nov that the animations look fine on device, without a per-item report and without saying which device)**: small, consistent motion; no new dependency. `theme/app_motion.dart`
  (`AppMotion`: 150 / 250 / 400 ms, easeOutCubic; `AppMotion.of` returns zero when Android "Remove animations" is on, read through
  `MediaQuery.disableAnimationsOf`). `widgets/pressable_scale.dart`: scale 0.97 + a light haptic tick when a tap completes, on
  `PillButton`, the bottom-nav Run button, `RunRow`, `EventCard` and the Events list buttons, the Home "Set a weekly goal" link and
  the Progress Week|Month toggle and metric chips. `AnimatedFillBar` (Home goal bar and Rank bars: grow from 0 once, then move) and
  `AnimatedNumber` (Home hero km: counts only when the value changes, never on the first build). The Progress chart area cross-fades
  (250 ms) between period / metric / state at a fixed 190 px height. Not touched: `views/run/`, hold-to-finish, GPS and session code,
  repositories, ViewModel logic, Firestore, the splits table, the Events map animation, `domain/`.
  Deviations from the brief (deliberate): (1) `PressableScale` takes a builder instead of wrapping a child, so every InkWell / button
  keeps its own ripple, tap area and semantics; (2) `PillButton` is the only shared pill, so the Run screen's Start / Retry buttons
  get the press feedback too (no file in `views/run/` changed), and the two Events pills are wrapped inline; (3) switching charts is a
  cross-fade, but new data for the SAME selection is left to fl_chart's own animation (no second one on top); (4) the hero number and
  the goal bar change together over the same 400 ms and count as one transition.
  Bug found by the new tests: `AnimatedSwitcher` threw "Duplicate keys found" when the user switched Distance -> Pace -> Distance
  quickly (the leaving child with the same key is still in the Stack); each key change now gets a new generation number.
  Tests: +50 (`app_motion_test`, `pressable_scale_test`, `pressable_sites_test`, `animated_number_test`, `animated_fill_bar_test`,
  `progress_section_test`, 4 more in `rank_list_card_test`); `flutter analyze` 0 errors (10 info hints, none new), `flutter test`
  352/352. Not individually confirmed on device: smoothness on the realme C55, and what Home does when the user comes back from a run (a
  covered screen does not tick, so the bar and number should animate when Home is shown again; reasoned, not tested).
- **Run review step (13 Nov on branch `feature/run-review`, merged into `main` 20 Nov; the student reported on 20 Nov "review测完了，完全没问题" after testing a `flutter run` build, without a per-item report; the RELEASE build has not been tested yet)**: "hold Finish" no longer saves at once. The run is
  stopped and shown on the activity detail screen in preview mode ("Review run" chip, no back button, a bottom bar with hint lines, "Save run" and
  "Discard"). `RunViewModel` has a new phase `review`: `finish()` stops tracking and keeps the run (`pendingActivity`, id ''), `confirmSave()` /
  `retrySave()` write it and only act in `review` / `saveFailed` (a second call while `saving` writes nothing; before, a second `retrySave()` could
  write the run twice), `discard()` writes nothing and is ignored while a save is in flight. A failed save keeps the run: error text, "Retry save",
  "Discard". Discard (the button, or back in `review` / `saveFailed`) asks "Discard this run?"; back while `saving` is ignored. The too-short dialog
  is unchanged; the leave-while-running dialog only changed its last sentence to "Hold Finish to review and save it instead." Hints (`domain/run_review.dart` `reviewHints`, texts in `utils/run_review_text.dart`; they only
  inform and never block saving): unusually fast (under 150 s/km), very slow (over 720 s/km), under 1 km (not used for predictions); the limits are
  the prediction's own constants. Not touched: `run_session.dart`, `location_tracking_service.dart`, `ActivityRepository.saveActivity`, Firestore
  rules, models, other tabs. Tests: +44 (`run_review_test` 16, `run_viewmodel_test` 17, `activity_detail_preview_test` 11). Mutation checks showed the
  tests catch a removed phase guard, a write at finish, the phase set after the stream cancel, a discard during a save, a preview that creates the
  repository, and off-by-one limits. `flutter analyze` 0 errors (10 info hints, none new), `flutter test` 396/396. Side effects to know: the phase stays
  `saving` after a successful save (the screen then moves on), and the saved run stays in `pendingActivity` until the screen is disposed.

## Known problems (priority order)
1. **Screen-off tracking: student re-tested on 28 Oct and reports no problems** (earlier it was unreliable on the
   realme C55). Still needed for the report: write down the `maxGapSeconds` values of those runs. History below:
   **Screen-off tracking was unreliable on the realme C55.** Same phone, same route:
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
5. **Fonts**: bundled and verified 4 Nov (resolved). The 5 `.ttf` and 2 `OFL-*.txt` files are in `assets/fonts/` (valid TrueType headers, OFL texts present),
   `main.dart` disables runtime fetching and `verifyBundledFonts` stops a debug build at start-up when a file is missing
   (seen working once, before the files were added). After adding the files the debug build starts and the Activity detail
   screenshot shows Barlow Condensed numbers and Plus Jakarta Sans text. **The offline check in `docs/FONTS.md` passed**
   (student's report, 4 Nov: uninstall, install, log in, airplane mode, force-stop, every screen; the report did not say
   which of the two devices). google_fonts alone would only log one line and silently use the system font (google_fonts_base.dart:107-109,
   179-201). Texts without an `AppText` style (two SnackBars, tooltips, the OSM attribution) stay in the system font.
6. Logging out with unsynced offline activities loses them (rules reject unauthenticated writes).
   Mitigated and verified on device 29 Oct: the user is now warned and must confirm "Log out
   anyway" (see "Done" above); the underlying loss itself is not fixable on Spark without a
   server, so this stays a documented limitation, not a bug.
7. App process killed by Android during a run = run lost (no crash recovery). Document as limitation. Since the review step (13 Nov, branch
   `feature/run-review`) the window is longer: from "hold Finish" until "Save run" the finished run exists only in memory, so a killed app on the
   review page loses it too. No draft recovery is built on purpose (Spark plan, one student, no schedule left).
8. Confirmed 26 Oct: `flutter analyze` and `flutter test` pass for the splits package and
   `AppConfig.userAgentPackageName` is set to the real applicationId. Still unconfirmed: whether the
   Firestore docs from a real run look right.
9. **Verification email not received / "Too many attempts" on Resend (1 Nov)**: Firebase rate-limits sending
   (`too-many-requests`), which the app cannot lift. Cause of the confusing screen: `register()` swallowed a failed
   first send and the verify screen still said "We sent a verification link". Now the screen says when the email was not
   sent, and Resend waits 60 s after a rate-limit error (30 s after a success). Student reported the on-device test as
   passed on 1 Nov. For the demo and the usability test, create and verify the accounts beforehand; do not register many
   new accounts in a short time.

## Not built yet (planned)
- Step counting was requested for the activity detail screen but intentionally NOT built (not in the 21 FR rows, would
  need a new runtime permission, and `permission_handler` already broke the build once, see AGENTS.md section 3; the
  student's own Strava reference screenshot does not show it either). Revisit only if the student decides it is worth
  the risk this late in the schedule.
- **Prediction:** logic (`domain/prediction.dart`) and Home card are DONE (unit tests pass, card verified on device 29 Oct). Still to do:
  tune `shrinkageLambda` by leave-one-out on the student's own runs (needs varied-distance runs, e.g. 2/3/5 km) and record the timing for the NFR "< 3 s".
- Offline behaviour tests (part of the release smoke test below). **RELEASE apk**: built 11 Nov 18:48 from the code that became `71c18fb`
  (55.5 MB, SHA-1 starts `1a0547cd3e65`, signed with the debug key, about 7 min to build; Gradle warns that `firebase_auth` and `firebase_core`
  still apply the Kotlin Gradle Plugin, which future Flutter versions will reject, so do not upgrade Flutter before the report).
  NOT installed on a device yet. Smoke test still to do on both devices (list given to the student on 11 Nov): login, Run with permissions and
  the foreground notification, offline run -> "Waiting to sync" -> sync, run detail route fit, Rank restyle, Events link, edit profile name -> Rank,
  kill and reopen. Test plan and test cases (due 13 Nov): first draft in `docs/TEST_PLAN.md` (11 Nov, 67 cases after the 13 Nov review-step update, traceability to FR1-FR21 and the
  4 NFR rows; not yet reviewed by the student, no case executed, Android versions and names are placeholders);
  report text fixes (FR/ML rows, see "Documents that lag behind the code").
- **Badges: decided 11 Nov NOT to build** (the student agreed). The 9 Nov gate had passed technically (prediction and charts work), but the
  13 Nov feature freeze is two days away and badges have no FR row, no tests and no UI. **Reversed 23 Nov**: 5 achievements and 4 personal
  bests are being built (see "Done"); the report needs an FR row, a use case and test cases for them instead of removing the mentions.
- Clean-up before any demo or usability test: delete the fake entries `test-a` .. `test-d` in `leaderboards/2026-W45` (Firebase
  console) and put the runner's own W45 entry back to the real total (or delete it if there was no run this week). Since 9 Nov W45 is
  "Last week" in the Rank header chip, so the fake entries now also distort the last-week rank.
- Demo data (checked 11 Nov): `tool/seed_events/events.json` has 16 events and the 2 `[TEST]` ones are past (hidden). The nearest upcoming
  event is 2026-12-13 (Penang, status closed), so the 30-day filter is empty or nearly empty until early December and shows its empty
  state. Add real events only; do not invent any. Prepare two verified accounts (A: fewer than 5 valid runs = General estimate, B: 5 or
  more = Personal estimate) with runs in the current week, so the Rank tab has 2 rows.

## Requirements coverage (report Table 3.1, 21 rows) - check before every demo
| Module | Status 4 Nov |
|---|---|
| User Management (4) | Done (register, login, reset password, edit age/height/weight) |
| Running Tracking (5) | Done. Needs test evidence for offline save -> sync |
| AI Performance Prediction (3) | Logic + Home card done (29 Oct, tests pass, card verified on device); lambda tuning and timing evidence still to do. **Report text does not match the implementation**: report says Linear Regression and >= 5 runs; plan is Riegel general estimate (>= 1 valid run of 2 km) + personal log-log regression with shrinkage (>= 5 valid runs, see "Prediction spec"). Rewrite these 3 rows + ML chapter, tell the supervisor on 13 Nov |
| Progress Visualization (3) | History + details done (detail screen now also has a per-km pace trend chart, **which is not** the weekly/monthly chart the FR asks for). Home done and verified (this week, streak, prediction, recent runs). Weekly/monthly chart (Week | Month x Distance | Pace | Runs) done and verified on device 29 Oct; Month = last 30 days |
| Event Discovery (4) | Done (date filter = 30/90-day ranges). Map zoom/recentre and Peninsular clustering verified on device 28-29 Oct |
| Leaderboard (2) | Done, verified on device 29 Oct. Extras added 1-2 Nov (next-rank line, last-week chip, proportional bars): verified on device 4 Nov. Still collect test evidence with 2 accounts (two rows, own rank) for the test cases |
Added after the FR table was written and not found in `docs/FYP_Report_text.md` (26 Oct text): weekly goal, daily streak, Rank extras
(next goal, last week, bars), Peninsular map clustering. Decide whether to add FR rows or describe them as extra features.
NFR evidence still to collect: 2 s response, prediction < 3 s, "minimize data loss" (logout with unsynced runs, killed process).
Marking rubric (Working system, 50 marks, 5 criteria scored 1-10): Completeness & Appropriateness; Accuracy; UX Design;
Programming Logic & Validation (errors handled well); Programming Complexity / Use of New Knowledge.
Deadlines (FYP office): 13 Nov test plan/cases + **System Preview with supervisor**; 20 Nov **Final System Testing with
supervisor and moderator**; 27 Nov make-good (do not plan on it); 4 Dec draft report; 11 Dec final report.

## Prediction spec (single source of truth, decided 28 Oct, starting run revised 17 Nov; supersedes any other threshold in this repo)
Only 5 km and 10 km. Computed on the device, never stored. Pure functions in `domain/`.
- **Runs considered**: those of the last 60 days (the Home window, `homeWindowDays`).
- **Valid run**: `distanceKm >= 1.0`, `durationSeconds > 0`, pace between 150 and 720 s/km (2:30 - 12:00 per km).
  The three numbers are named constants.
- **Gate for both estimates (added 28 Oct, implemented in `predictRaces`)**: at least one valid run >= 2 km, otherwise
  "not enough data". Without it, five 1.2 km runs would be extrapolated to 10 km.
- **Both estimates scale the runner's best run (revised 17 Nov)**: T2 = T1 * (D2/D1)^b. T1/D1 is the valid run >= 2 km with the
  smallest T / D^b (`bestEffort`; the same run for 5 km and 10 km), so an estimate is never slower than a run the runner has
  already done over that distance. Only b differs between the two estimates. Why it was changed: the general estimate took the
  best PACE (2 km at 6:00 beat 10 km at 6:05 and gave a 10 km estimate of 66:05, slower than the 60:50 already run), and the
  personal estimate was the fitted line itself, which describes an AVERAGE run (found 16 Nov on the student's own account:
  5.27 km in 32:12 stood next to a 5 km estimate of 39:30, and the general estimate would have said about 30:27).
- **Fewer than 5 valid runs**: show a **General estimate**: b = 1.06 (Riegel). No valid run >= 2 km: say "not enough data".
- **5 or more valid runs**: show a **Personal estimate**: b is the slope of ln T = a + b ln D, fitted by ridge least squares and
  shrunk toward 1.06: b = (Sxy + L*1.06) / (Sxx + L) (x, y centred; Sxx, Sxy from the runs).
  L is a named constant (start 0.5, tune with leave-one-out on the student's own runs). The final b is clamped to
  [1.00, 1.15]. **There is no "longest >= 1.5x shortest" rule**: the shrinkage already pulls b to 1.06 when the distances
  are too similar. Only the slope goes into the estimate; the intercept a = mean(y) - b*mean(x) (`PersonalFit.a`,
  `predictSeconds`) is the line of an average run and is kept for checking the fit (leave-one-out).
- Tests assert properties, not magic numbers: no spread -> b is 1.06; large spread -> b close to the plain slope;
  identical runs give a Riegel-consistent value; clamp works; < 5 valid runs falls back; invalid runs are ignored;
  an estimate is never slower than a run already done; the best run, not the best pace, is the starting run.
  Plus one hand-calculated example.
- Known limits (say them in the report): one run with an inflated GPS distance becomes the starting run and makes both estimates
  too fast (the valid-pace window is the only guard); training runs have mixed effort, so the fitted exponent often ends on a
  clamp (the student's data on 16 Nov: raw slope below 1, clamped to 1.00, so the 10 km estimate is exactly twice the 5 km one).
- Report wording: "simple linear regression on log-transformed distance and time, with shrinkage towards the Riegel
  exponent; the fitted exponent is applied to the runner's best recent run". FR rows 742-744: keep "at least five valid runs"
  for the personalised estimate, add the Riegel general estimate.

## Schedule (revised 28 Oct, progress marked 11 Nov)
| Dates | Plan |
|---|---|
| 28 - 29 Oct | Rank and activity detail verified; logout warning done; design unified. Release apk built 11 Nov; the smoke test on the devices is still open |
| 30 Oct - 1 Nov | Done 29 Oct (ahead of plan): Home statistics (this week km, runs, daily streak); prediction pure functions + unit tests (Riegel + log-log fit with shrinkage toward 1.06, spec in "Prediction spec") |
| 2 - 5 Nov | Weekly/monthly chart: done 29 Oct (ahead of plan) |
| 6 - 9 Nov | Font bundling done and offline check passed 4 Nov (ahead of plan); fix FR/ML text in report; weekly goal done and tested on device 1 Nov (ahead of plan); Rank extras done and tested on device 4 Nov. **9 Nov gate passed technically; on 11 Nov decided NOT to build badges** |
| 10 - 12 Nov | Test plan + test cases (traceability to FR), demo accounts and seeded data, demo script. Progress 11 Nov: motion pass committed, release apk built, test plan drafted (`docs/TEST_PLAN.md`, to be reviewed); demo data clean-up, demo script and usability materials not started |
| 13 Nov (Fri) | **System Preview** + test plan due. Feature freeze. The run review step was added on this day on branch `feature/run-review`; merged into `main` on 20 Nov after the student's device test |
| 14 - 15 Nov (weekend) | Usability test with 5-8 people (release apk) |
| 16 - 19 Nov | Bug fixes only; run the test cases and record results |
| 20 Nov (Fri) | **Final System Testing**. Home chart and prediction fix, admin event management and (after its device test) the run review step merged into `main` |
| 21 - 23 Nov | Publish the rules and create `admins/<uid>`; admin events device test on both devices (23 Nov) |
| 23 Nov | Achievements and personal bests Phase 1 on `feature/achievements` (main unchanged for the review) |
| 24 Nov (Tue) | Supervisor review of the admin event management |
| after 24 Nov | Achievements Phase 1 and the celebration (Phase 2, built 24 Nov) device test on the realme C55 |
| 21 Nov - 4 Dec | Report (implementation, testing, usability), ERD/class diagram; draft 4 Dec |
| 5 - 11 Dec | Final report 11 Dec |
Cut triggers: chart not started by 5 Nov -> one metric chart + numbers for the rest (and edit the FR row);
prediction personal fit is cut LAST (it carries the "complex algorithm" criterion), Home charts first.
**Never cut**: GPS tracking, offline sync, development log.

## Documents that lag behind the code (tell the student when you touch them)
- Class diagram and ERD in the report do not match the code yet: `RunningActivity` now has
  `splitSeconds`, `maxGapSeconds` and no stored pace/speed; `UserProfile` has optional
  age/height/weight plus counters; `RunSession`, `RunViewModel`, `ActivityRepository` are new;
  the report's `PerformancePrediction` is `PredictionOutcome` / `RacePrediction` / `PersonalFit` in the code and is not
  persisted; `MalaysiaState` is a constant, `EventCategory` is embedded; `rank` is not stored; `AuthRepository` has
  email-verification methods; new since then: `UserProfile.weeklyGoalKm`, `WeeklyGoalInput` / `GoalProgress`,
  `RankedEntry`, `OwnStanding`, `NextTarget` (`Leading`, `Chase`, `ChaseTopList`, `NoTarget`), `LastWeekResult`.
  Admin events (20 Nov): the `admins/{uid}` collection (ERD, data dictionary); `AdminSource` / `AdminRepository`, `EventAdminSource` /
  `EventAdminRepository`, `EventSaveException` / `EventSaveFailure`, `AdminViewModel`, `AdminEventsViewModel` (`AdminEventFilter`),
  `EventFormViewModel` (`EventSaveOutcome`), `EventFormInput` / `EventCategoryInput` / `EventFormErrors` / `EventCategoryErrors`;
  `RunningEvent.toMap`. The report's statement that events are read-only / seeded only is no longer true.
  Achievements (23 Nov, no stored data, so no ERD change): `Achievement` / `AchievementId`, `PersonalBest` / `PersonalBests` /
  `PersonalBestKind`, `RecordRun`, `BrokenRecord`, `AchievementsViewModel`. Celebration (24 Nov, also not stored): `ProgressInputs`,
  `ProgressSnapshot`, `Celebration` (`AchievementUnlocked`, `RecordBroken`), `SavedRunResult`, `CelebrationOverlay`, `CelebrationFrame`,
  `CelebrationParticles`, `CelebrationPainter`; `ActivityDetailScreen` takes a list of celebrations.
- The report (`docs/FYP_Report_text.md`, images removed) still contains known errors: references to
  weekly challenges/badges, "Firebase is free for education", Google Maps, iOS support, template
  leftovers ("Recycling Management System"), informal sentences in 1.1.2/1.1.3, Algorithm 4
  (leaderboard should be incremental, not a full scan), the ML section (see AGENTS.md section 3).
  Do not "fix" the report unless asked; do tell the student what is wrong.
