# fitvault

a private health tracker for iphone. everything stays on your phone, encrypted. no accounts, no servers.

![ios 17+](https://img.shields.io/badge/ios-17%2B-blue) ![swiftui](https://img.shields.io/badge/swift-swiftui-orange) ![tests](https://img.shields.io/badge/tests-251%20passing-brightgreen)

<p>
  <img src="docs/screenshots/41-home-workout-logged.png" width="180" alt="home tab">
  <img src="docs/screenshots/33-history-timed-and-lifting.png" width="180" alt="workout history">
  <img src="docs/screenshots/53-charts-7-days.png" width="180" alt="progress charts">
  <img src="docs/screenshots/57-insights.png" width="180" alt="insights">
</p>

## features

- **workouts:** sets, reps, and weight, timed cardio, templates, and name suggestions
- **meals:** calories and protein, with usda food search
- **sleep and weight:** daily logs, weight in lbs or kg
- **home:** today's totals against your goals
- **charts and insights:** 7 and 30 day trends, and tips once you have a week of logs
- **reminders:** daily nudges to log meals and sleep
- **your data:** export to csv or delete everything

## privacy

- encrypted with sqlcipher (256-bit aes). the key lives in the keychain.
- locked with a pin or face id. the pin is only stored as a salted hash.
- hidden in the app switcher, and reminders never show your numbers.
- only food search words leave the phone.

## getting started

needs xcode 27 or later. runs on ios 17 or later.

1. clone the repo and open `fitvault.xcodeproj`.
2. optional, for food search: copy `Config/secrets.example.xcconfig` to `Config/secrets.xcconfig` and add a free key from [api.data.gov](https://api.data.gov/signup).
3. pick an iphone simulator and press run.

to try the charts with 90 days of made-up data (debug builds only):

```
xcrun simctl launch booted com.divineib.fitvault -sample-history
```

## tests

```
xcodebuild test -project fitvault.xcodeproj -scheme fitvault -destination 'platform=iOS Simulator,name=iPhone 17'
```

## built with

swift, swiftui, swift charts, and [sqlcipher](https://github.com/sqlcipher/SQLCipher.swift), the only outside library.

## docs

- [backlog](docs/backlog.md): the user stories, built over four sprints ([board](https://github.com/users/divineib/projects/2))
- [final self-test](docs/final-self-test.md)
- [screenshots](docs/screenshots/)
