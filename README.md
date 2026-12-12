<p align="center">
  <img src="docs/assets/icon.png" alt="fitvault icon" width="200" />
</p>

<p align="center">
  <a href="https://www.swift.org"><img src="https://img.shields.io/badge/swift-1A7A52?style=flat&logo=swift&logoColor=white" alt="swift" /></a>
  <a href="https://developer.apple.com/xcode/swiftui/"><img src="https://img.shields.io/badge/swiftui-1A7A52?style=flat&logo=swift&logoColor=white" alt="swiftui" /></a>
  <a href="https://developer.apple.com/ios/"><img src="https://img.shields.io/badge/ios_17+-1A7A52?style=flat&logo=apple&logoColor=white" alt="ios 17+" /></a>
  <a href="https://github.com/sqlcipher/sqlcipher"><img src="https://img.shields.io/badge/sqlcipher-1A7A52?style=flat&logo=sqlite&logoColor=white" alt="sqlcipher" /></a>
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

xcode only runs on macs, so on windows or linux you can't build the app yourself. the [documentation](docs/documentation.md) walks through every screen with screenshots instead.

### build and run

1. clone the repo and open `fitvault.xcodeproj`.
2. optional, for food search: copy `Config/secrets.example.xcconfig` to `Config/secrets.xcconfig` and add a free key from [api.data.gov](https://api.data.gov/signup).
3. pick an iphone simulator and press run.

to fill the charts with 90 days of made-up data (debug builds only):

```bash
xcrun simctl launch booted com.divineib.fitvault -sample-history
```

### run the tests

```bash
xcodebuild test -project fitvault.xcodeproj -scheme fitvault -destination 'platform=iOS Simulator,name=iPhone 17'
```

## license

fitvault is open source under the [mit license](LICENSE). you can use, change, and share the code, as long as the license notice comes with it.
