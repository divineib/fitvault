# technical info

what fitvault is built with and how the project is laid out.

## tech stack

| part | what it uses |
| --- | --- |
| language | swift |
| interface | swiftui |
| charts | swift charts |
| database | sqlcipher 4.20.0 (the only outside library) |
| keys and pin | keychain, pbkdf2-sha256 through commoncrypto |
| unlock | localauthentication (face id) |
| reminders | usernotifications |
| food data | usda fooddata central api |
| tests | swift testing |

## project layout

```text
.
|-- fitvault/              # the app
|   |-- Storage/           # encrypted database and keychain
|   |-- Lock/              # pin, face id, and auto-lock
|   |-- Workouts/          # workouts, exercises, and sets
|   |-- Templates/         # workout templates
|   |-- Meals/             # meals
|   |-- Food/              # usda food search
|   |-- Sleep/             # sleep log
|   |-- Weight/            # weight log
|   |-- Goals/             # daily goals
|   |-- Home/              # today's totals
|   |-- Charts/            # chart data and sample history
|   |-- Insights/          # tips from your logs
|   |-- Reminders/         # daily notifications
|   |-- Data/              # csv export
|   |-- Views/             # all the screens
|-- fitvaultTests/         # unit tests
|-- Config/                # build settings and the example secrets file
|-- tools/                 # script that draws the app icon
|-- docs/                  # this documentation, the backlog, and screenshots
```

## tests

```bash
xcodebuild test -project fitvault.xcodeproj -scheme fitvault -destination 'platform=iOS Simulator,name=iPhone 17'
```

## sample data

debug builds can fill the app with 90 days of made-up meals, sleep, and weight, so the charts and insights have something to show:

```bash
xcrun simctl launch booted com.divineib.fitvault -sample-history
```

## food search key

food search needs a free key from [api.data.gov](https://api.data.gov/signup). copy `Config/secrets.example.xcconfig` to `Config/secrets.xcconfig` and put the key there. that file is ignored by git, so the key never ends up in the repo.

## app icon

the icon is drawn in code by `tools/make-icon.swift`. add `book` at the end to draw the docs icon instead.
