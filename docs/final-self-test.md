# final self-test

what: a hands-on test of the whole app (us01 to us19) in the iphone simulator, done the way a user would use it, after all four sprints were merged.
when: december 11, 2026, on `main` after the sprint 4 merge.
device: iphone 18 pro simulator, xcode 27.2.
data: made-up data only (pin 2468, a workout named "sample push day", meals "greek yogurt" and "sample chicken and rice", and 90 days of made-up history from the app's debug-only sample data).
starting point: the app was deleted and reinstalled, so the test started from first launch.
how: taps and typing were entered with simulator automation. there was no second tester, so these results show the features work, but they are not outside user feedback. the first sprint's hands-on test is in `docs/sprint1-self-test.md`.

---

## results by story

| story | what was checked | result | what i saw |
|---|---|---|---|
| us01 | the database can't be read without the key | pass | `sqlite3` on the app's database file: "file is not a database". the file starts with random bytes, and none of the saved names ("sample push day", "bench press", "greek yogurt", "chicken") appear in the raw file. the security screen shows all five checks passing (screenshot 61). |
| us01 | the database is left out of phone backups | pass | the file has the `com_apple_backup_excludeItem` attribute. |
| us02 | create a pin, then unlock | pass | first launch asked to create and confirm a pin, then offered face id. |
| us02 | auto-lock after 2 minutes in the background | pass | back after 1 minute 24 seconds: still unlocked (correct). back after 2 minutes 13 seconds: locked. a matching face unlocked it and it returned to the home tab, where it was before. |
| us03, us19 | log a workout with lifting and a timed exercise | pass | "sample push day": bench press 2 × 8 at 135 lbs ("add set" copied the first set), and an incline walk logged as 20 min, 3.2 mph, 10 %. history shows "bench press, incline walk 20 min". |
| us06 | goals only accept valid numbers | pass | "22002200" for calories showed "calories goal must be a whole number from 1 to 10000." 2200 / 180 / 7.5 saved. |
| us08 | templates | pass | "save as template" saved "sample push day". starting a new workout from it filled in both exercises with all their sets and the incline walk numbers. |
| us16 | exercise name suggestions | pass | typing "ben" in a new exercise showed "bench press" from the earlier workout. |
| us17 | safer delete | pass | swipe left > delete asked "delete "sample push day"?" with the number of exercises and sets, and a visible cancel button. cancel kept it. |
| us04 | log a meal and see the day's totals | pass | "sample chicken and rice" 650 kcal, 45 g protein, typed by hand. the meals tab showed "770 / 2200 kcal · 58 / 180 g protein" right after saving. |
| us05 | food search | pass | first try, "greek yogurt": the list was still loading in a screenshot taken 4 seconds after searching and was there 5 seconds later, but that run also counted the automation's own pauses, so it isn't a clean timing. second try, "banana", with screenshots every half second: "searching..." at 0.5 and 1.0 seconds after the screenshots started, and the results at 1.4 seconds, so under 3 seconds. picking chobani greek yogurt and "1 container (150 g)" filled 120 kcal, 13 g protein, 16.1 g carbs, 0 g fat, which matches 150 g at 80 kcal and 8.7 g protein per 100 g. |
| us09 | sleep log | pass | 7.25 hours with a rating of 4 saved and showed "7.25 / 7.5 h" with 4 stars. saving with no rating showed "pick how well you slept, from 1 to 5." |
| us10 | weight log in lbs and kg | pass | 172.4 lbs, then 171.8 lbs: "-0.6 lbs since last". switching to kg showed 78.2 kg and 77.9 kg, with "-0.3 kg since last", which are correct conversions. |
| us07 | home tab | pass | calories and protein as current / goal with progress bars, "workout logged: sample push day", and the insights card saying "log 7 days to see insights. 1 of 7 so far." (screenshot 62). |
| us15 | app switcher cover | pass | the app switcher showed the plain fitvault cover, not the home tab. it also showed the cover while the export share sheet was open. |
| us12 | insights | pass | after loading 90 days of made-up history, the home tab showed insights such as "protein is a bit under your goal", worded as suggestions, with the "not medical advice" note under them. |
| us11 | progress charts | pass | the 7-day and 30-day charts were already drawn in the first screenshot, taken under a second after tapping, with 90 days of data. a day with no meals (dec 8) showed as a gap in the line, not a drop to zero. "6 of 7 days logged" and "24 of 30 days logged" matched the gaps. |
| us14 | reminders | pass | turning on the meals reminder asked for notification permission once, then showed the reminder time (7:00 pm). the lock-screen wording and the restart check were tested on december 9 (screenshots 59 and 60). |
| us13 | export | pass | "export all data" opened the share sheet with 4 documents (one csv each for workouts, meals, sleep, and weight). |
| us13 | delete all data | pass | asked for the pin, then "delete everything?" with a cancel button. after confirming, the app went back to "create a pin", and the home tab was empty with "0 of 7 so far". |

summary: every story's main flows passed. nothing found blocks the release.

## automated tests

all unit tests were run on the same day, on `main`, in the same simulator: 251 tests in 23 suites passed. the made-up data in the app was still there afterward.

---

## things found while testing

| # | what happened | how bad | what was done |
|---|---|---|---|
| 1 | on the daily goals screen, tapping "save goals" while the keyboard was still up didn't show "goals saved." the second tap did. this happened both times it was tried. it isn't clear yet whether the first tap saved and the message was cleared, or whether it didn't save at all. | low | not fixed yet. noted for a later fix. tapping "done" on the keyboard first avoids it. |
| 2 | cancel in the workout editor closes it right away, even with unsaved changes. | low | not fixed. it's how most ios editors behave, and nothing that was already saved is lost. |
| 3 | the weight screen once said "weight must be a number from 20 to 1000 lbs." for 172.4. it only happened when save was tapped a split second after the automation typed the number. with a normal pause, the same value saved, so it was the automation, not the app. | none | nothing to fix. |

---

## screenshots

new screenshots in `docs/screenshots/`, taken during this test with made-up data:

| file | shows |
|---|---|
| 61-fresh-install-security.png | security screen right after a fresh install, all checks passing |
| 62-fresh-install-home.png | home tab after logging a workout and two meals on a fresh install |
