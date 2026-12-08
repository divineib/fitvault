# fitvault product backlog

the full list of user stories for fitvault, in priority order within each sprint. each story is also tracked as an issue on the project board.

- **priority:** high means the app isn't usable without it, medium adds real value but can wait a sprint, low is nice to have.
- **points:** relative size on a 1, 3, 5 scale. sprint 1 finished 11 points.

---

## us01: encrypted storage

- priority: high
- points: 5
- sprint: sprint 1

as a user, i want my health data stored encrypted on my phone so that no one can read it if they get my device.

acceptance criteria:
- [x] the database file can't be opened with a normal sqlite viewer
- [x] no encryption key is hardcoded in the code or the repo. the key lives in the keychain
- [x] saved data still loads after the app is closed and reopened

---

## us02: app lock with pin or face id

- priority: high
- points: 3
- sprint: sprint 1

as a user, i want to lock the app with a pin or face id so that people using my phone can't open my logs.

acceptance criteria:
- [x] the app asks for the pin or face id on every launch and after 2 minutes in the background
- [x] after 5 wrong pins, entry is blocked for 30 seconds
- [x] the pin is stored as a salted hash, never as plain text

---

## us03: log a workout

- priority: high
- points: 3
- sprint: sprint 1

as a lifter, i want to log a workout with exercises, sets, reps, and weight so that i can track what i did.

acceptance criteria:
- [x] a workout with 5 exercises can be logged in under 2 minutes
- [x] each set saves its reps and weight
- [x] workouts show in history newest first and can be edited or deleted

---

## us04: log meals

- priority: high
- points: 3
- sprint: sprint 2

as a user, i want to log my meals with calories and protein so that i know what i'm eating each day.

acceptance criteria:
- [x] calories and protein are required. carbs and fat are optional
- [x] daily totals update right after saving
- [x] blank or negative calories are rejected with a clear message

---

## us05: food search

- priority: high
- points: 5 (confirmed by the usda api spike, see docs/spike-usda-api.md)
- sprint: sprint 2

as a user, i want to search for a food and pull its nutrition info so that i don't have to type the numbers in myself.

acceptance criteria:
- [x] results come back within 3 seconds on a normal connection
- [x] picking a result fills in calories and protein for the chosen serving
- [x] if offline or the api fails, the app shows a message and still allows manual entry
- [x] only the search term leaves the phone
- [x] the api key is not committed to the public repo

---

## us06: daily goals

- priority: high
- points: 1
- sprint: sprint 2

as a user, i want to set daily goals for calories, protein, and sleep so that the app can tell me if i'm on track.

acceptance criteria:
- [x] goals can be set and changed
- [x] goals stay saved after restarting the app
- [x] goals only accept positive numbers

---

## us07: home dashboard

- priority: high
- points: 5
- sprint: sprint 3

as a user, i want a home dashboard showing today's numbers compared to my goals so that i can check my day at a glance.

acceptance criteria:
- [x] calories and protein show as current / goal with a progress bar
- [x] shows whether a workout was logged today
- [x] numbers update within 1 second of a new log

---

## us08: workout templates

- priority: medium
- points: 3
- sprint: sprint 3

as a lifter, i want to save workout templates for my weekly split so that i can start a session without rebuilding it.

acceptance criteria:
- [x] templates can be created, renamed, and deleted
- [x] starting from a template fills in all its exercises
- [x] at least 7 templates can be saved

---

## us09: sleep log

- priority: medium
- points: 1
- sprint: sprint 3

as a user, i want to log my sleep and rate how well i slept so that i can see how sleep affects my training.

acceptance criteria:
- [x] saves hours (0 to 24) and a rating from 1 to 5
- [x] only one sleep entry per date. adding a second asks to replace the first

---

## us10: body weight log

- priority: medium
- points: 1
- sprint: sprint 3

as a user, i want to log my body weight so that i can see if i'm moving toward my goal.

acceptance criteria:
- [x] saves weight with a date
- [x] switching between lbs and kg converts all values correctly
- [x] shows the change from the last entry

---

## us11: progress charts

- priority: medium
- points: 5
- sprint: sprint 4

as a user, i want charts of my calories, protein, sleep, and weight so that i can see trends over time.

acceptance criteria:
- [x] charts can show the last 7 days or the last 30 days
- [x] days with no data show as gaps, not zeros
- [x] charts load in under 2 seconds with 90 days of data

---

## us12: personalized insights

- priority: medium
- points: 5
- sprint: sprint 4

as a user, i want personalized insights from my logs so that i know what to change.

acceptance criteria:
- [ ] at least 4 insight rules work, and they run on the phone
- [ ] insights only appear once there are 7 or more days of data
- [ ] every insight is worded as a suggestion, not medical advice

---

## us13: export or delete all data

- priority: medium
- points: 3
- sprint: sprint 3

as a user, i want to export or delete all my data so that i stay in control of it.

acceptance criteria:
- [x] export creates a csv file for each log type
- [x] the app switcher cover also shows while the export share sheet is up
- [x] delete-all asks for the pin first, then a final confirm
- [x] after deleting, the database is empty and the app goes back to first-time setup

---

## us14: reminders

- priority: low
- points: 3
- sprint: sprint 4 (stretch goal, first thing cut if behind)

as a user, i want reminders to log my meals and sleep so that i don't forget.

acceptance criteria:
- [ ] each reminder can be turned on or off and given a time
- [ ] notifications never show health numbers on the lock screen
- [ ] reminders still work after the phone restarts

---

## us15: hide my data in the app switcher

- priority: high
- points: 1
- sprint: sprint 2

as a user, i want fitvault to hide my logs when it's in the app switcher so that people near my phone can't see my data without unlocking.

acceptance criteria:
- [x] the app switcher preview shows a plain cover, not workout or health data
- [x] the cover also shows while the face id prompt is up
  - the share sheet check moved to us13, since the app has no sharing yet
- [x] the app still opens to the lock screen or the last screen as before

added after the sprint 1 self-test: the app switcher showed workout names and dates (finding 1).

---

## us16: exercise name suggestions

- priority: medium
- points: 1
- sprint: sprint 3

as a lifter, i want the app to suggest exercise names i've used before so that i don't have to type them every workout.

acceptance criteria:
- [x] typing the first letters of an exercise shows matching names from past workouts
- [x] tapping a suggestion fills in the name
- [x] suggestions come only from data on the phone

added after the sprint 1 self-test: typing exercise names was the slowest part of logging a workout (finding 2), and it puts the 2-minute target for us03 at risk.

---

## us17: safer workout delete

- priority: medium
- points: 1
- sprint: sprint 2

as a user, i want a chance to undo or cancel before a workout is deleted so that one slip doesn't lose my log.

acceptance criteria:
- [x] swipe-to-delete asks to confirm or offers an undo for a few seconds
- [x] the delete confirm popup has a visible cancel button
- [x] a deleted workout's exercises and sets are still removed from the database

added after the sprint 1 self-test: swipe-delete had no confirm or undo, and the editor's delete popup had no visible cancel (findings 3 and 4).

---

## us18: sprint 1 polish fixes

- priority: low
- points: 3
- sprint: sprint 3

as a user, i want the small rough edges from sprint 1 fixed so that the app feels finished and easy to use.

acceptance criteria:
- [x] tapping a filled-in number in the workout editor selects the whole number
- [x] the workout date can't be set in the future
- [x] unlocking returns to the tab that was open before
- [x] the security screen says "1 time" instead of "1 times"
- [x] the security screen's bottom note isn't hidden by the tab bar
- [x] the app has an icon
- [x] "use face id" is hidden, or explains why, when face id isn't set up on the phone
- [x] the lock screen checks for face id once, not every second while the countdown runs
- [x] autocorrect doesn't change workout and meal names while typing (found while testing us08)

added after the sprint 1 self-test (findings 5 to 10). the last two items were found while testing us15 in sprint 2.

---

## us19: log cardio, stretching, and set times

- priority: medium
- points: 3
- sprint: sprint 3

as a user, i want to log cardio and stretching by time, and how long my lifting sets take, so that my whole workout fits in one log.

acceptance criteria:
- [x] an exercise can be logged by time (for example a 30-minute incline walk) instead of reps and weight
- [x] cardio like an incline walk can also save speed and incline
- [x] a lifting set can optionally save how long it took, as minutes and seconds (for example 2:39 for a squat set or 1:37 for a dumbbell set)
- [x] timed exercises show in history next to lifting exercises in the same workout

added after the sprint 1 self-test: a real routine with stretching and an incline walk could only be logged as "1 rep" (finding 11).
