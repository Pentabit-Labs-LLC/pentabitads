# Changelog

Versions are `Major.Minor.Patch.Build`. `scripts/release.sh` adds each entry automatically from the commit messages.

## 0.2.0.2
- Maintenance release

## 0.2.0.1
- Fix public repo path in release script
- The release script no longer publishes Pentabit Analytics, which has its own
- PentabitAds no longer starts Pentabit Analytics; apps start it themselves with their analytics key
- README: remove the deep link step, apps do not need it
- README: single onLoaded(info) and adSource examples
- README: ad source and campaign id in every format example

## 0.2.0.0
- Ad source and campaign id on every ad callback and error

## 0.1.0.5
- Privacy Policy default URL updated

## 0.1.0.4
- Reliable install, session and retention reporting

## 0.1.0.3
- Fix iOS foreground check for Kotlin 2.2
- Added support for the retention and session length analytics

## 0.1.0.2
- Production URLs for release
- In progress
- Fix version badge

## 0.1.0.1
- Make release script executable
- Production URLs: separate ads and reporting hosts
- Fix iOS/common compile errors
- Fix iOS compile errors in ads module
- Fix iOS build: platform IO dispatcher
- Add release script and 4-part versioning
- In progress
- AKS Ads SDK: core, ads, video, lite, platform modules and sample apps

## 0.1.0.0
- First public release: banner, interstitial, rewarded, app open, native and icon ads for Android, iOS and Kotlin Multiplatform, with action reporting (Pentabit Analytics).
