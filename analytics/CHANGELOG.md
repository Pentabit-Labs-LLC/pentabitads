# Changelog

Versions are `Major.Minor.Patch.Build`. `scripts/release.sh` adds each entry automatically from the commit messages.

## 0.3.0.1
- AppsKit version header; iOS reports the real install time and whether the app was updated

## 0.3.0.0
- Fix public repo path in release script
- Standalone Analytics: own key, report API, durable queue and v2 endpoints
- README: remove the deep link step, apps do not need it
- Tests: do not start the upload timer, it kept the test run going forever
- Pentabit Analytics as its own repo
