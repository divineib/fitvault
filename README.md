<p align="center">
  <img src="docs/assets/icon.png" alt="fitvault icon" width="200" />
</p>

<p align="center">
  <a href="https://www.swift.org"><img src="https://img.shields.io/badge/swift-1A7A52?style=flat&logo=swift&logoColor=white" alt="swift" /></a>
  <a href="https://developer.apple.com/swiftui/"><img src="https://img.shields.io/badge/swiftui-1A7A52?style=flat&logo=swift&logoColor=white" alt="swiftui" /></a>
  <a href="https://developer.apple.com/ios/"><img src="https://img.shields.io/badge/ios_17+-1A7A52?style=flat&logo=apple&logoColor=white" alt="ios 17+" /></a>
  <a href="https://github.com/sqlcipher/sqlcipher"><img src="https://img.shields.io/badge/sqlcipher-1A7A52?style=flat&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSJ3aGl0ZSIgc3Ryb2tlLXdpZHRoPSIyLjYiIGQ9Ik03IDExVjcuNWE1IDUgMCAwIDEgMTAgMFYxMSIvPjxyZWN0IHg9IjMuNSIgeT0iMTAiIHdpZHRoPSIxNyIgaGVpZ2h0PSIxMyIgcng9IjEuNSIgZmlsbD0id2hpdGUiLz48ZyBmaWxsPSIjMUE3QTUyIj48cmVjdCB4PSI2IiB5PSIxMyIgd2lkdGg9IjUiIGhlaWdodD0iMS42Ii8%2BPHJlY3QgeD0iMTIuNSIgeT0iMTMiIHdpZHRoPSI1LjUiIGhlaWdodD0iMS42Ii8%2BPHJlY3QgeD0iNiIgeT0iMTYuMyIgd2lkdGg9IjEyIiBoZWlnaHQ9IjEuNiIvPjxyZWN0IHg9IjYiIHk9IjE5LjYiIHdpZHRoPSI4IiBoZWlnaHQ9IjEuNiIvPjwvZz48L3N2Zz4%3D" alt="sqlcipher" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-mit-1A7A52?style=flat" alt="mit license" /></a>
  <a href="fitvaultTests"><img src="https://img.shields.io/badge/tests-251_passing-0F6340?style=flat&logo=xcode&logoColor=white" alt="251 tests passing" /></a>
</p>

# fitvault

a private health tracker for iphone. log workouts, meals, sleep, and weight. everything stays on your phone, encrypted, with no accounts and no servers.

## preview

<p align="center">
  <img src="docs/screenshots/66-home.png" width="200" alt="home tab" />
  <img src="docs/screenshots/67-workout-editor.png" width="200" alt="workout editor" />
  <img src="docs/screenshots/75-charts-7-days.png" width="200" alt="progress charts" />
  <img src="docs/screenshots/79-security.png" width="200" alt="security checks" />
</p>

## documentation

see the [documentation](docs/documentation.md) for how each part of the app works.

## getting started

### what you need

- a mac with xcode 27 or later
- an iphone simulator or iphone on ios 17 or later

### build and run

1. clone the repo and open `fitvault.xcodeproj`.
2. optional, for food search: copy `Config/secrets.example.xcconfig` to `Config/secrets.xcconfig` and add a free key from [api.data.gov](https://api.data.gov/signup).
3. pick an iphone simulator and press run.

to put it on your own iphone, see [run on your iphone](docs/run-on-iphone.md).

to fill the charts with 90 days of made-up data (debug builds only):

```bash
xcrun simctl launch booted com.divineib.fitvault -sample-history
```

### run the tests

```bash
xcodebuild test -project fitvault.xcodeproj -scheme fitvault -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

## license

this project is licensed under the [mit license](LICENSE).
