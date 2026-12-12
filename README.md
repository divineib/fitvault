<p align="center">
  <img src="docs/assets/icon.png" alt="fitvault icon" width="160" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/swift-1A7A52?style=flat-square&logo=swift&logoColor=white" alt="swift" />
  <img src="https://img.shields.io/badge/swiftui-1A7A52?style=flat-square&logo=swift&logoColor=white" alt="swiftui" />
  <img src="https://img.shields.io/badge/ios_17+-1A7A52?style=flat-square&logo=apple&logoColor=white" alt="ios 17+" />
  <img src="https://img.shields.io/badge/sqlcipher-1A7A52?style=flat-square&logo=sqlite&logoColor=white" alt="sqlcipher" />
  <img src="https://img.shields.io/badge/tests-251_passing-0F6340?style=flat-square&logo=xcode&logoColor=white" alt="251 tests passing" />
</p>

# fitvault

a private health tracker for iphone. log workouts, meals, sleep, and weight. everything stays on your phone, encrypted, with no accounts and no servers.

## preview

<p align="center">
  <img src="docs/screenshots/66-home.png" width="170" alt="home tab" />
  <img src="docs/screenshots/67-workout-editor.png" width="170" alt="workout editor" />
  <img src="docs/screenshots/75-charts-7-days.png" width="170" alt="progress charts" />
  <img src="docs/screenshots/79-security.png" width="170" alt="security checks" />
</p>

## documentation

how each part of the app works, plus the tech stack and project notes, is in the [documentation](docs/documentation.md).

## getting started

### what you need

- a mac with xcode 27 or later
- an iphone simulator or iphone on ios 17 or later

### build and run

1. clone the repo and open `fitvault.xcodeproj`.
2. optional, for food search: copy `Config/secrets.example.xcconfig` to `Config/secrets.xcconfig` and add a free key from [api.data.gov](https://api.data.gov/signup).
3. pick an iphone simulator and press run.

```bash
git clone https://github.com/divineib/fitvault.git
cd fitvault
open fitvault.xcodeproj
```

to fill the charts with 90 days of made-up data (debug builds only):

```bash
xcrun simctl launch booted com.divineib.fitvault -sample-history
```

### run the tests

```bash
xcodebuild test -project fitvault.xcodeproj -scheme fitvault -destination 'platform=iOS Simulator,name=iPhone 17'
```
