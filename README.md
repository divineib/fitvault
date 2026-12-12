# fitvault

a private health tracker for iphone. log workouts, meals, sleep, and body weight. everything stays on your phone, encrypted. no accounts, no servers.

![ios 17+](https://img.shields.io/badge/ios-17%2B-blue) ![swift](https://img.shields.io/badge/swift-swiftui-orange) ![tests](https://img.shields.io/badge/tests-251%20passing-brightgreen)

<p>
  <img src="docs/screenshots/41-home-workout-logged.png" width="180" alt="home tab">
  <img src="docs/screenshots/33-history-timed-and-lifting.png" width="180" alt="workout history">
  <img src="docs/screenshots/53-charts-7-days.png" width="180" alt="progress charts">
  <img src="docs/screenshots/57-insights.png" width="180" alt="insights">
</p>

## contents

- [features](#features)
- [privacy and security](#privacy-and-security)
- [getting started](#getting-started)
- [running the tests](#running-the-tests)
- [project structure](#project-structure)
- [built with](#built-with)
- [how it was built](#how-it-was-built)
- [docs](#docs)

## features

**training**
- log workouts with exercises, sets, reps, and weight (lbs). "add set" copies the last set.
- log timed exercises like an incline walk (minutes, speed, incline) or stretching next to lifting, plus an optional time for each lifting set.
- exercise name suggestions from your past workouts.
- workout templates: save a workout, start a new one from it, rename or delete templates.
- history is newest first. workouts can be edited, and deleting asks first.

**food**
- log meals with calories and protein (carbs and fat optional), grouped by day with daily totals.
- food search with the usda food database: pick a serving and the meal fills itself in. offline, you can still type the numbers in.

**sleep and body**
- sleep log: hours and a 1 to 5 rating, one entry per night.
- body weight log in lbs or kg, with the change from the last entry.

**progress**
- home tab: today's calories and protein next to your goals, and whether you trained today.
- daily goals for calories, protein, and sleep.
- progress charts for calories, protein, sleep, and weight over 7 or 30 days. days with nothing logged show as gaps, not zeros.
- insights once you have 7 days of logs: simple suggestions worked out on the phone, not medical advice.
- daily reminders to log meals and sleep, each with its own time.

**your data**
- export everything as csv files (workouts, meals, sleep, weight).
- delete all data after entering your pin.

## privacy and security

- all data is saved in an sqlite database encrypted with sqlcipher (256-bit aes).
- the database key is random, made on first launch, and kept in the ios keychain. it never leaves the device and is never in the code.
- the app is locked with a 4 to 6 digit pin or face id. the pin is never saved, only a salted pbkdf2 hash of it.
- after 5 wrong pins, entry is blocked for 30 seconds, even if the app is closed and opened again. the app locks again after 2 minutes in the background.
- the app switcher shows a plain cover instead of your data.
- reminders never show health numbers on the lock screen.
- the database is left out of phone backups, since it can't be opened on any other phone. use export to keep a copy.
- food search sends only the words you search for to the usda food database. nothing from your logs leaves the phone, and search words aren't saved.
- settings > security shows these checks passing on the phone itself.

## getting started

**requirements:** a mac with xcode 27 or later. the app runs on ios 17 or later.

1. clone the repo.
   ```
   git clone https://github.com/divineib/fitvault.git
   ```
2. optional, for food search: get a free api key at https://api.data.gov/signup, copy `Config/secrets.example.xcconfig` to `Config/secrets.xcconfig`, and put your key in it. git ignores that file, so the key stays out of the repo. without a key the app still builds, and food search says it isn't set up.
3. open `fitvault.xcodeproj` in xcode.
4. pick an iphone simulator and press run.

**sample data:** debug builds can fill the app with 90 days of made-up meals, sleep, and weight, which is handy for trying the charts and insights. with the app installed in a booted simulator, run:

```
xcrun simctl launch booted com.divineib.fitvault -sample-history
```

## running the tests

251 unit tests cover storage, the lock, every log type, food search parsing, charts, insights, reminders, and export.

```
xcodebuild test -project fitvault.xcodeproj -scheme fitvault -destination 'platform=iOS Simulator,name=iPhone 17'
```

or press cmd + u in xcode.

## project structure

```
fitvault/
├── fitvault/            app code
│   ├── Storage/         encrypted database and keychain
│   ├── Lock/            pin, face id, and lockout
│   ├── Workouts/        workouts, sets, and timed exercises
│   ├── Templates/       workout templates
│   ├── Meals/           meal log
│   ├── Food/            usda food search
│   ├── Sleep/           sleep log
│   ├── Weight/          body weight log
│   ├── Goals/           daily goals
│   ├── Home/            home tab
│   ├── Charts/          progress charts and sample data
│   ├── Insights/        insight rules
│   ├── Reminders/       daily reminders
│   ├── Data/            csv export
│   ├── Polish/          small shared helpers
│   └── Views/           screens, including the app switcher cover
├── fitvaultTests/       unit tests
├── Config/              build settings and the secrets example
├── docs/                backlog, test write-ups, and screenshots
└── tools/               the script that draws the app icon
```

## built with

- swift and swiftui, swift charts, swift testing
- [sqlcipher](https://github.com/sqlcipher/SQLCipher.swift) for the encrypted database (bsd-style license). it's the only outside library. everything else uses apple frameworks.
- [usda fooddata central](https://fdc.nal.usda.gov/) for food search

## how it was built

fitvault was planned as 19 user stories and built over four sprints with scrum. each story has acceptance criteria, and every story was closed only after its criteria were checked in the simulator.

| sprint | stories |
|---|---|
| 1 | encrypted storage, app lock, workout log |
| 2 | meal log, food search, daily goals, app switcher cover, safer delete |
| 3 | home tab, templates, sleep, weight, export and delete, exercise suggestions, polish fixes, timed exercises |
| 4 | progress charts, insights, reminders |

the backlog is in [docs/backlog.md](docs/backlog.md), and the work was tracked on the [project board](https://github.com/users/divineib/projects/2).

## docs

- [backlog](docs/backlog.md): every user story with its acceptance criteria
- [final self-test](docs/final-self-test.md): a hands-on test of the whole app
- [sprint 1 self-test](docs/sprint1-self-test.md): the first hands-on test, and what it led to
- [usda api spike](docs/spike-usda-api.md): the research done before building food search
- [screenshots](docs/screenshots/)
