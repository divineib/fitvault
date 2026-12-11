# fitvault

a private health tracker for iphone. log workouts, meals, sleep, and body weight. everything stays on your phone, encrypted. no accounts, no servers.

## privacy

- all data is saved in an sqlite database encrypted with sqlcipher (256-bit aes).
- the database key is random, made on first launch, and kept in the ios keychain. it never leaves the device and is never in the code.
- the app is locked with a 4 to 6 digit pin or face id / touch id. the pin is never saved, only a salted pbkdf2 hash of it.
- the database is left out of phone backups, since it can't be opened on any other phone. use export to keep a copy.
- after 5 wrong pins, entry is blocked for 30 seconds, even if the app is closed and opened again.
- food search sends only the words you search for to the usda food database. nothing from your logs leaves the phone, and search words aren't saved on disk.

## what works so far

- encrypted storage, with a security screen in settings that shows the checks passing
- app lock: create a pin on first launch, unlock with the pin or face id, auto-lock after 2 minutes in the background
- workout log: log exercises with sets, reps, and weight (lbs). "add set" copies the last set. history is newest first, and workouts can be edited or deleted.
- meal log: log meals with calories and protein (carbs and fat optional). meals are grouped by day with daily totals.
- food search: search the usda food database, pick a serving, and the meal form fills itself in. if you're offline, you can still type the numbers in.
- daily goals for calories, protein, and sleep, shown next to each day's totals
- the app switcher shows a plain cover instead of your data, even over open sheets
- deleting anything asks first
- home tab: today's calories and protein next to the goals with progress bars, and whether a workout was logged today
- timed exercises like an incline walk (minutes, speed, incline) or stretching, next to lifting in the same workout, and an optional time for each lifting set
- exercise name suggestions from your past workouts
- workout templates: save a workout as a template, start a new workout from it, rename or delete templates
- sleep log: hours and a 1 to 5 rating, one entry per date
- body weight log in lbs or kg, with the change from the last entry
- progress charts for calories, protein, sleep, and weight over 7 or 30 days. days with nothing logged are gaps
- insights on the home tab once 7 days have logs: simple suggestions worked out on the phone, not medical advice
- daily reminders to log meals and sleep, each with its own time. they never show health numbers
- export all data as csv files (workouts, meals, sleep, weight), or delete all data after entering your pin

## build and run

built with xcode 27. runs on ios 17 or later.

1. for food search, get a free api key at https://api.data.gov/signup, copy `Config/secrets.example.xcconfig` to `Config/secrets.xcconfig`, and put your key in it. git ignores that file, so the key stays out of the repo. without a key the app still builds, and food search says it isn't set up.
2. open `fitvault.xcodeproj` in xcode.
3. pick an iphone simulator and press run.

run the tests from the terminal:

```
xcodebuild test -project fitvault.xcodeproj -scheme fitvault -destination 'platform=iOS Simulator,name=iPhone 17'
```

## libraries

- [sqlcipher](https://github.com/sqlcipher/SQLCipher.swift) for the encrypted database (bsd-style license). everything else uses apple frameworks.
