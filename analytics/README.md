# Pentabit Analytics SDK

Android, iOS and Kotlin Multiplatform SDK that reports installs, sessions, purchases, paywalls and ads. It works on its own, with its own **analytics key**. It does not need the Pentabit Ads SDK and shows no ads.

**Contents:** [Start](#start) · [Report](#report) · [Consent and children](#consent-and-apps-for-children) · [How events are delivered](#how-events-are-delivered) · [iOS (Swift)](#ios-swift) · [AppsKit SDK integration](#appskit-sdk-integration) · [Update from 0.2](#update-from-02) · [For the Pentabit team](#for-the-pentabit-team)

## Start

```kotlin
// build.gradle.kts (Android: dependencies, Kotlin Multiplatform: commonMain.dependencies)
implementation("com.pentabitlabs.pentabitads:pentabit-analytics:LATEST_VERSION")
```

The Maven repository is `https://pentabit-labs-llc.github.io/pentabitads/maven-repo`.

```kotlin
import com.pentabitlabs.pentabitads.analytics.*
import com.pentabitlabs.pentabitads.core.privacy.*

class MyApp : Application() {
    override fun onCreate() {
        super.onCreate()
        PentabitAnalytics.initialize(this, AnalyticsOptions(analyticsKey = "YOUR_ANALYTICS_KEY", debug = BuildConfig.DEBUG))
        PentabitAnalytics.setConsent(theUsersStoredChoice)   // see "Consent"
    }
}
```

Start it in `Application.onCreate`, not in an activity. Only then can Android send waiting events once a day when the user does not open the app.

**The key is not known at start** (it comes from a remote config)? Start with `analyticsKey = null` and pass it later. Events are saved on the device until then, and the key is remembered for the next launch:

```kotlin
PentabitAnalytics.setAnalyticsKey(keyFromConfig)
```

**The SDK reports by itself:** the install (with the Play referrer), every session and its length, and once a day that the app is still installed. It also adds the time, an event id, the package, platform, region, versions and allowed device ids to everything. You never pass those.

## Report

Every call returns at once, never throws, and works from any thread. It returns `false` when the data cannot be used (for example a currency that is not three letters).

### Purchases and subscriptions

Once for each transaction, after the store confirmed it. They are sent at once.

```kotlin
PentabitAnalytics.reportPurchase(PurchaseData(
    productId = "gems_100", price = 4.99, currency = "USD",
    paywallId = "12", placeholderName = "home_screen",      // null when it was not bought from a paywall
    purchaseToken = purchase.purchaseToken, orderId = purchase.orderId,
    environment = PurchaseEnvironment.PRODUCTION,
))
PentabitAnalytics.reportSubscription(SubscriptionData(productId = "pro_monthly", price = 9.99, currency = "USD", paywallId = "12"))
```

`SANDBOX`, `XCODE` and `TEST` purchases are marked as test purchases.

### Paywalls

```kotlin
PentabitAnalytics.reportPaywallStats(PaywallStats(paywallId = "12", event = PaywallEvent.IMPRESSION, placeholderName = "home_screen"))
PentabitAnalytics.reportPaywallStats(PaywallStats("12", PaywallEvent.CLICK, "home_screen", productId = "pro_monthly", price = 9.99, currency = "USD"))
```

Events: `REQUEST, LOADED, FAILED_TO_LOAD, IMPRESSION, CLICK, CLOSED`.

### Ads

An ad event goes to **one** of these two calls, never to both.

```kotlin
// ads of any network
PentabitAnalytics.reportAdEvent(AdEventData(
    event = AdEvent.IMPRESSION, format = AdFormat.INTERSTITIAL, network = "admob",
    adUnitId = "ca-app-pub-1/2", adSource = "AppLovin", placeholderName = "home_screen", revenue = 0.0123, currency = "USD",
))
// your own apps promoted in your app
PentabitAnalytics.reportCrossPromotionEvents(CrossPromotionData(event = AdEvent.CLICK, format = AdFormat.NATIVE, campaignId = 55))
```

Events: `REQUEST, LOADED, FAILED_TO_LOAD, SHOWN, IMPRESSION, CLICK, FAILED_TO_SHOW, EXPIRED, DISCARDED_UNUSED`. Formats (`com.pentabitlabs.pentabitads.core.model.AdFormat`): `BANNER, NATIVE, ICON, INTERSTITIAL, REWARDED, APP_OPEN`.

**A detail comes later?** For example the revenue comes a moment after the impression. Do not wait for it, because the app can be closed in between. Report twice with the same `eventId`:

```kotlin
val id = UUID.randomUUID().toString()   // any unique text
PentabitAnalytics.reportAdEvent(AdEventData(AdEvent.IMPRESSION, format, "admob", eventId = id, pending = true))              // saved now
PentabitAnalytics.reportAdEvent(AdEventData(AdEvent.IMPRESSION, format, "admob", revenue = 0.0123, currency = "USD", eventId = id)) // replaces it
```

It counts as one event. If the second call does not come within a minute, the first is sent as it is. The second call can also be `reportCrossPromotionEvents`, when you only then know that the ad was cross promotion.

### Your own events

```kotlin
PentabitAnalytics.reportEvent("watched_intro")
PentabitAnalytics.reportEvent("level_reached", mapOf("level" to "10"))
```

Names: lower-case letters, digits and underscores, at most 40. At most 10 params of 100 characters. Do not put personal data in them.

### Config version and A/B variant

Only for apps with such a config. It goes with every ad, paywall, purchase and own event reported after this call:

```kotlin
PentabitAnalytics.setConfigInfo(ConfigInfo(configVersion = 41, adsVariantId = 3, paywallVariantId = null))
```

## Consent and apps for children

```kotlin
PentabitAnalytics.setConsent(ConsentSignals(personalizedAdsAllowed = TriState.TRUE, isUnderAgeOfConsent = TriState.FALSE))
```

Call it at every start with the choice you stored, and again when the user changes it. The Ads SDK does not pass its consent on.

| User | What happens |
|---|---|
| Personalization allowed, and the device has an advertising id | Everything, with device ids |
| Not allowed, not known, or no advertising id | Everything except the daily "still installed", without device ids. The server cannot connect the user's sessions |
| GDPR applies and there is no TCF string | Events stay on the device until `setConsent` allows sending |
| Child-directed app, or `isUnderAgeOfConsent = TRUE` | Nothing is collected, and waiting events are deleted |
| `MIXED_AUDIENCE` app, age not known yet | Events stay on the device until the age is known |

On the very first launch the SDK waits up to 10 seconds for `setConsent` before it sends anything, so the install is not sent without device ids by accident.

## How events are delivered

Every event is saved in a database on the device first, and removed only after the server confirmed it.

| When | What is sent |
|---|---|
| At once | Install, purchase, subscription (with whatever else waits) |
| 100 events wait, or 5 minutes passed | Everything that waits, in one request of up to 200 events |
| The app is opened or goes to the background | Everything that waits |
| Once a day in the background (Android, with a connection) | Everything that waits, and "still installed" |

* **No connection, server problem, app killed, phone restarted:** the events stay and are sent later. Failed tries wait longer each time (30 seconds up to 15 minutes), so the battery and the server are not stressed.
* **One bad event** never blocks the others.
* **Clean-up:** the device keeps at most 10,000 ad events and 5,000 of each other kind; the oldest go first, and ad events can never push out purchases. Unsent ad, paywall and own events are removed after 30 days. Purchases, installs and sessions have no age limit.
* **What can still be lost:** what was reported in the last few milliseconds before the app is killed, events over the limits above, and everything unsent when the user uninstalls the app or clears its data.

iOS has no daily background send: waiting events are sent when the app is opened or left.

## iOS (Swift)

```ruby
pod 'PentabitAnalytics', :git => 'https://github.com/Pentabit-Labs-LLC/pentabitads.git', :tag => 'analytics-LATEST_VERSION'
```

Or by hand: add `PentabitAnalytics.xcframework` and link `libsqlite3`. Then add the Pentabit SKAdNetwork IDs to `SKAdNetworkItems` in Info.plist. Swift has no default values here, so every parameter is written out:

```swift
import PentabitAnalytics

PentabitAnalytics.shared.initialize(
    context: PlatformContext(),
    options: AnalyticsOptions(analyticsKey: "YOUR_ANALYTICS_KEY", audience: .general, debug: isDebugBuild)
)
PentabitAnalytics.shared.reportPurchase(data: PurchaseData(
    productId: "gems_100", price: 4.99, currency: "USD", paywallId: nil, placeholderName: nil,
    purchaseToken: nil, orderId: transactionId, environment: .production))
PentabitAnalytics.shared.reportEvent(name: "watched_intro", params: [:])
```

## AppsKit SDK integration

For the developer who adds this SDK to the AppsKit SDK v2. AppsKit then stops sending analytics itself.

1. **Start** in AppsKit's own start, before the config is loaded: `PentabitAnalytics.initialize(context, AnalyticsOptions(analyticsKey = null, audience = …, debug = …, appsKitVersion = SDK_VERSION))`. Call it from `Application.onCreate` so sessions are complete. In common code use `initialize(PlatformContext, …)`.
2. **When a config is ready** (from the cache or the network): `setAnalyticsKey(SETTINGS.ANALYTICS_KEY)` and `setConfigInfo(ConfigInfo(SETTINGS.VERSION, ads SETTINGS.VARIANT_ID, paywalls SETTINGS.VARIANT_ID))`. If the key is missing, do nothing: events wait.
3. **Consent:** call `setConsent` wherever AppsKit already passes consent to the Ads SDK. `PentabitAds.setConsent` does not do it.
4. **Report** where AppsKit records its events today:

| AppsKit today | Call |
|---|---|
| Ad row, `ad_type` = `advertising` | `reportAdEvent` |
| Ad row, `ad_type` = `cross_promotion` | `reportCrossPromotionEvents` with `campaignId` |
| Paywall `request`, `loaded`, `failed_to_load`, `impression`, `click`, `closed` | `reportPaywallStats` |
| Successful purchase, with or without a paywall | `reportPurchase` or `reportSubscription`, and no paywall event |
| Error code in `ad_source` of `failed_to_load` | `errorCode` |
| Row held until the revenue or the campaign is known | Report with `pending = true`, then again with the same `eventId` |
| Install, session, heartbeat | Nothing, this SDK does it |

5. **Remove from AppsKit:** the uploader, its queue and limits, `REPORTING_BASE_URL`, and the install, session and heartbeat requests. Keep the old uploader for one version, only to empty its own tables after the update; new events go only to this SDK. Otherwise events are lost or counted twice.
6. An app that uses AppsKit must not call `PentabitAnalytics.initialize` or report the same events itself.

**Check it:** start with `debug = true` and look for the log tag `PentabitAnalytics`. It says what was sent and why something waits.

## Update from 0.2

| 0.2 | Now |
|---|---|
| Started by `PentabitAds.initialize` | Call `PentabitAnalytics.initialize` yourself |
| Consent came from `PentabitAds.setConsent` | Call `PentabitAnalytics.setConsent` too |
| `AnalyticsOptions(appKey = …)` | `AnalyticsOptions(analyticsKey = …)`, a different key |
| `trackPurchase`, `trackSubscribe` | `reportPurchase`, `reportSubscription` |
| `trackRegistration`, `trackTutorialComplete`, `trackLevelReached`, `trackFeatureUsed`, `track` | `reportEvent("registration")` and so on |

Events that 0.2 had not sent yet are taken over and sent. The install is not reported again.

## For the Pentabit team

This repo holds only the `pentabit-analytics` module. It uses `pentabit-core` and `pentabit-platform` from the `pentabit-ad-network` repo, downloaded from our public Maven repository. Their version is `pentabit` in `gradle/libs.versions.toml`. The server contract is in [docs/BACKEND_CONTRACT.md](docs/BACKEND_CONTRACT.md).

Requires JDK 17 or newer and the Android SDK. iOS builds need a Mac with Xcode.

```
./gradlew :pentabit-analytics:testDebugUnitTest                              # tests
./gradlew :pentabit-analytics:assembleRelease                                # Android library
./gradlew :pentabit-analytics:assemblePentabitAnalyticsReleaseXCFramework    # iOS, Mac only
./gradlew publishAllPublicationsToLocalRepository                            # Maven files in build/maven-repo
```

**Code, in the order an event goes through it:** `PentabitAnalytics` (public calls) → `Events` (checks, JSON) → `Reporter` (saves, the only writer) → `EventQueue` (database) → `Sender` (requests, retries). `AnalyticsGraph` connects them. All numbers are in `Limits.kt`.

- **Version:** raise `pentabit.version` in `gradle.properties` and `SDK_VERSION` in `Limits.kt` together. A test checks that they are the same.
- **Do not release 0.3 before the v2 endpoints are live.** Apps would keep their events on the phone until then.

### Release (Maven and iOS)

Commit your work, then from a Mac with Xcode and JDK 17:

```
./scripts/release.sh             # the version in gradle.properties if it is not released yet, else the next one
./scripts/release.sh 0.4.0.0     # or an explicit Major.Minor.Patch.Build
./scripts/release.sh --dry-run   # build only, nothing committed or pushed
```

It raises both version numbers, builds, writes `CHANGELOG.md` from the commit messages, commits, tags and pushes this repo and the public repo `pentabitads`. The files go into the same Maven repository as the Pentabit Ads SDK. The tag is `analytics-<version>`, because the plain numbers are the Ads SDK's.

One-time setup: the public repo cloned at `../pentabitads`, and `gh auth login`. A new `pentabit-core` or `pentabit-platform` is released first, from `pentabit-ad-network`.
