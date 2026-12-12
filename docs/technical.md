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

to build, run, and test it, see [getting started](../README.md#getting-started).
