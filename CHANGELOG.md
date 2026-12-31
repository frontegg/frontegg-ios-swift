## v1.3.29

## v1.3.28

- Fixed: on iPads with iPadOS 27 or later, hosted login (`embeddedMode` set to `false`) couldn't be used once the on-screen keyboard opened. The `ASWebAuthenticationSession` sheet moved up for the keyboard, but taps and the caret stayed where they were, so users couldn't tap into the email field or press Continue. On those iPads the SDK now runs in embedded mode, so `login()` and MFA open the SDK's own full-screen web view, and the SDK logs a warning that it overrode `embeddedMode`. Login there no longer shares the user's Safari session, and a rejected token refresh first tries to recover the session from the login web view, as in other embedded-mode apps. iPhone, iPadOS 26 and earlier, and iPad or Mac Catalyst apps running on a Mac keep the system sheet, and `loginWithPopup` still opens it. (FR-29566 — [#351](https://github.com/frontegg/frontegg-ios-swift/pull/351))
- Fixed: the embedded login didn't open when `login()` was called, or a magic link arrived, while the app was showing a sheet, popover or form sheet. It now opens from the topmost presented screen. A magic link that arrives while the embedded login is open now replaces it, instead of opening a second login that stayed over the app after sign-in. (FR-29566 — [#351](https://github.com/frontegg/frontegg-ios-swift/pull/351))

## v1.3.27

- Added: `AdminPortalView(layout:)` chooses how the embedded admin portal lays itself out. The default, `.desktop`, keeps the current layout: the portal renders at 1024px and is scaled to fit, with the sidebar always visible. `.responsive` uses the device's real width, so on phones the sidebar collapses into a menu button, as it does in Safari. `FronteggSecurityCenter(adminPortalLayout:)` passes the same option to the admin portal it opens from "Manage multi-factor authentication". Apps that don't pass a layout are unaffected.

## v1.3.26

- Fixed: `getOrRefreshAccessTokenAsync()` could sign the user out when the app resumed. It refreshed without waiting for an automatic refresh that was already running, so both sent the same single-use refresh token, and the rejected request cleared the session. It now waits up to 20 seconds for a running refresh and returns that refresh's token if it is still valid for more than 15 seconds; otherwise it refreshes with the newest refresh token. If the running refresh doesn't finish in 20 seconds, it throws `.authError(.failedToAuthenticate)`. (FR-25952 — [#347](https://github.com/frontegg/frontegg-ios-swift/pull/347))
- Fixed: after `initWithRegion`, `manualInit` or `manualInitRegions`, native Apple sign-in, native Google sign-in and passkey login failed when the user had to complete MFA. The MFA step kept the base URL and API client the SDK started with, which for apps using `lateInit` is the placeholder. It now uses the selected region's. (FR-25959 — [#347](https://github.com/frontegg/frontegg-ios-swift/pull/347))

## v1.3.25

- Added: native Google sign-in. Add the new optional `FronteggGoogleSignIn` library product (built on GoogleSignIn-iOS 7 to 9) and set `FronteggApp.shared.googleSignIn`; `FronteggAuth.shared.loginWithGoogle()` and the embedded login box's Google button then sign in without opening the hosted login page. Sign-up, step-up, login per account, and the activation, invitation and other account pages keep the browser flow. A cancel completes with `.authError(.operationCanceled)` and stays on the login box, any other failure falls back to the browser flow, and MFA continues in the open login box. Requires Google social login with your own Google app in Frontegg and an iOS OAuth client (`GIDClientID` and its URL scheme); with Frontegg's shared Google app the browser flow is used. Apps that don't add the product get no Google code linked, though SwiftPM still resolves Google's packages. Off by default.
- Added: opt-in DPoP token binding (RFC 9449). With `enableDPoP` set to `true` in `Frontegg.plist`, the SDK keeps a P-256 key (in the Secure Enclave when available) and signs a proof for the authorization code exchange and OAuth refreshes, so bound tokens can't be replayed from another device. Logout rotates the key. `FronteggAuth.shared.applyDPoP(to:)` and `dpopProof(method:url:)` let the app call its own APIs with the bound token. The environment must also enforce DPoP for tokens to be bound; refreshes with `enableSessionPerTenant` are not bound. Off by default.
- Added: an opt-in App Attest client, `FronteggApp.shared.appAttest`, enabled with `enableAppAttest` in `Frontegg.plist`. It generates and attests an App Attest key and produces assertions for the app's own backend; the SDK does not send attestations to Frontegg yet. Needs the App Attest capability and a physical device. Off by default.
- Added: `FronteggErrorCategory` (`network`, `cancelled`, `mfaRequired`, `server(statusCode:)` and more), read from `error.category`, so apps can tell why a call failed, and `loginAsync`, `switchTenantAsync` and `logoutAsync`. Existing `FronteggError` cases, `errorDescription` and `failureReason` are unchanged.
- Changed: the completions of `switchTenant`, passkey login and registration, and social, SSO, embedded and popup login now always run on the main thread. `switchTenant` previously completed on a background queue.
- Changed: some failures now arrive as `.authError(.other(cause))` instead of a generic error, so their `failureReason` reads `"other"`. An exhausted `getOrRefreshAccessTokenAsync` throws the last network or server error instead of `.failedToAuthenticate`, and token exchange, passkey and Apple sign-in failures keep their underlying cause. Apps that match on `failureReason` for these cases should check `error.category` instead.

## v1.3.24

- Fixed: embedded step-up never completed after MFA. The login box went on to the application's App URL (a blank page when the App URL is `localhost`) instead of returning to the app, so no stepped-up token was issued and the `stepUp()` completion never ran. Step-up now finishes through the hosted login and returns a stepped-up token.
- Fixed: embedded step-up could sign the user out before the MFA challenge appeared, because the step-up page could start before the login box had loaded the user's session. The step-up page now opens only once the session is loaded.

## v1.3.23

- Added: `FronteggApp.shared.loginBoxFooter` sets a host-supplied footer below the embedded login box, for example a sign-up link or the reCAPTCHA attribution Google requires when the badge is hidden. The login box renders it on its sign-in and password screens only. Links must be `http(s)` or one of the app's registered URL schemes; other links are shown as plain text. A tapped `http(s)` link opens in the system browser, and an app-scheme link is handed to the app. It requires the login box update from oauth-service (FR-27245); against an older login box the footer is ignored. (FR-27245 — [#333](https://github.com/frontegg/frontegg-ios-swift/pull/333))
- Fixed: users were signed out when a token refresh response arrived late or was lost on a slow network, because the server had already rotated the refresh token. Refresh requests now wait up to 30 seconds instead of 5, and in embedded mode a rejected refresh first recovers the session from the login web session, but only for the same user, before signing out. (FR-27189 — [#334](https://github.com/frontegg/frontegg-ios-swift/pull/334))
- Added: prebuilt SwiftUI views `FronteggTenantSwitcher` and `FronteggSecurityCenter` (step-up, passkeys, MFA and active sessions), iOS 15+. All copy can be localized through `FronteggTenantSwitcherStrings` and `FronteggSecurityCenterStrings`. (FR-25955 — [#326](https://github.com/frontegg/frontegg-ios-swift/pull/326))

## v1.3.22

- Fixed: the embedded step-up window closed by itself before the MFA challenge appeared, so step-up could never be completed and its completion was never called. The next `stepUp()` then failed with `operationCanceled`. The window now stays open until MFA completes, and the completion runs once the window has closed. (FR-27252 — [#331](https://github.com/frontegg/frontegg-ios-swift/pull/331))
- Changed: calling `stepUp()` or `login()` while an embedded login window is already on screen now completes with `operationCanceled` and leaves the open window untouched. Previously a second `login()` was silently ignored and its completion never called. (FR-27252 — [#331](https://github.com/frontegg/frontegg-ios-swift/pull/331))
- Fixed: embedded sign-in no longer paints a white frame over the app during the OAuth redirect, and a hex `backgroundColor` (`#RRGGBB` or `#RRGGBBAA`) is now applied; it was previously ignored. Sign-in also makes fewer network requests. (FR-27246 — [#332](https://github.com/frontegg/frontegg-ios-swift/pull/332))
- Changed: when `backgroundColor` is not set, the embedded login web view is now transparent instead of opaque white, so the login screen's system background shows behind the page while it loads: white in light mode, black in dark mode. Apps that want a specific colour there, including the previous white, should set `backgroundColor` (for example `#FFFFFF`). (FR-27246 — [#332](https://github.com/frontegg/frontegg-ios-swift/pull/332))
- Added: an Apple privacy manifest (`PrivacyInfo.xcprivacy`) in the FronteggSwift bundle, which App Store Connect requires from third-party SDKs. (FR-25929 — [#324](https://github.com/frontegg/frontegg-ios-swift/pull/324))

## v1.3.21

- Added: runtime theme and copy overrides for the embedded login box. `FronteggApp.shared.loginBoxThemeOptions` and `FronteggApp.shared.loginBoxLocalizations` take the same shapes as `themeV2` and `localizations` in the environment's login-box configuration, and are deep-merged over it — keys the override does not mention keep whatever the environment defines. This covers appearance that is only known at runtime, such as a white-labeled app resolving each brand's logo and colours from its own backend, which per-environment configuration cannot express. Set them before calling `login()`; both default to `nil`, so apps that do not set them are unaffected. Embedded mode only — hosted mode runs outside the app's WebView. Requires a hosted login box that applies host-supplied overrides; against an older login box the properties are ignored and the environment's own branding is rendered. ([#320](https://github.com/frontegg/frontegg-ios-swift/pull/320))

## v1.3.20

- Fixed: with `useAssetLinks` enabled, sign-in could fail to return to the app for environments whose Frontegg base URL includes a path — for example `https://api.example.com/fe-auth`, where a shared domain routes a prefix through to Frontegg. The App-Link callback was built without that path, so it matched neither the association file published for the app nor the redirect URI registered for it: iOS never handed the callback back and the browser was left on a page the shared domain does not serve, after the user had already authenticated. The callback now carries the path, and the previous form keeps working so sessions issued before upgrading are unaffected. Environments whose base URL has no path are unchanged. (FR-26673 — [#318](https://github.com/frontegg/frontegg-ios-swift/pull/318))

## v1.3.19

- Fixed: users could be signed out when the app relaunched while the keychain was temporarily unreadable — for example after a device reboot, before the phone had been unlocked. A read that failed for that reason was indistinguishable from having no session stored, so the SDK reported the user as signed out without contacting the server. It now waits until the device is unlocked and restores the session. No app or configuration changes are needed. (FR-26384 — [#310](https://github.com/frontegg/frontegg-ios-swift/pull/310))
- Fixed: a data race on the connectivity monitor's configured base URL — it could be written while a reachability probe was reading it on a background thread. Access is now serialized, matching the existing handling of the monitor's other shared state. ([#313](https://github.com/frontegg/frontegg-ios-swift/pull/313))

## v1.3.18

- Fixed: SSO sign-in could return the user to the login screen with `Failed to login with SSO`, even though authentication with the identity provider (Google, Microsoft) had already succeeded. After a successful assertion the SDK was left waiting for a callback that never arrived; it now completes the sign-in from the session issued by that same response. No app or configuration changes are needed. (FR-26387 — [#306](https://github.com/frontegg/frontegg-ios-swift/pull/306))
- Fixed: tapping the unlock link in an account-lockout email opened the app and hung on a loading spinner, with no way to reach the login screen short of restarting. The SDK now recognises a completed unlock and returns the user to a fresh login page. No app or configuration changes are needed. (FR-26330 — [#307](https://github.com/frontegg/frontegg-ios-swift/pull/307))

## v1.3.17

- Fixed: social sign-in could fail on recent iOS versions with a "Failed to get extract code" error, even though the user had already authenticated with the provider successfully. Some values returned by the provider contain characters that must be escaped in a URL, and they were not being escaped when the SDK built the URL that completes the exchange — so iOS rejected it and sign-in stopped about a second later. Retrying did not help. No app or configuration changes are needed. (FR-26132 — [#305](https://github.com/frontegg/frontegg-ios-swift/pull/305))
- Improved: when a social login callback cannot be processed, the SDK now logs the specific reason it was rejected instead of a single generic message, making these reports faster to diagnose. (FR-26132 — [#305](https://github.com/frontegg/frontegg-ios-swift/pull/305))

## v1.3.16

- Fixed: with `useAssetLinks` enabled, embedded login failed with an `ER-00001` error and a reloading login box. The App-Link callback was being treated as a magic link, which dropped the PKCE code verifier from the token exchange. Introduced in 1.3.14; the option is off by default, so only apps that had explicitly enabled it were affected. (FR-26308 — [#299](https://github.com/frontegg/frontegg-ios-swift/pull/299))

## v1.3.15

- Fixed: when a social login could not be handed back to the embedded login view, the SDK now reports the failure immediately instead of surfacing a misleading "failed to get extract code" error about a second later. (FR-26132 — [#300](https://github.com/frontegg/frontegg-ios-swift/pull/300))

## v1.3.14

- Added: opt-in App-Link (https) OAuth redirect. Setting `useAssetLinks` in `Frontegg.plist` routes the OAuth callback through `https://{your-frontegg-domain}/oauth/account/redirect/ios/{bundleId}` instead of the custom URL scheme, matching Android's `useAssetsLinks`. Off by default, and requires iOS 17.4+ — older versions fall back to the custom-scheme callback. (FR-26224 — [#294](https://github.com/frontegg/frontegg-ios-swift/pull/294))
- Fixed: a failed or cancelled passkey sign-in could leave the embedded login box hanging instead of surfacing the error — error messages containing a quote, backslash or newline broke the JavaScript the bridge injected to reject the credential request, so the login page's promise never settled. (FR-26113 — [#292](https://github.com/frontegg/frontegg-ios-swift/pull/292))

## v1.3.13

- Fixed: the SDK failed to establish a session for phone-only accounts whose `/me` response omits `email` (they are identified by `phoneNumber`) — `email` is now decoded leniently (defaults to `""` when absent) so profile decoding no longer aborts. (FR-26108 — [#289](https://github.com/frontegg/frontegg-ios-swift/pull/289))
- Fixed: a data race on the internal `api` client — it could be reassigned during a region switch or `manualInit` while background work was still reading it. Access is now serialized, matching the existing handling of `featureFlags`. ([#291](https://github.com/frontegg/frontegg-ios-swift/pull/291))

## v1.3.12
## Summary
`embeddedLogin` called `exit(500)` when `getRootVC()` returned nil — terminating the **host app**. That branch is reachable in scene-based apps during startup, or when login is triggered before a window exists. Under XCTest it returned without invoking the completion handler, hanging the caller.

A library must never kill the host process. This surfaces `.couldNotFindRootViewController` through the completion handler so the caller can recover.

## Test
`EmbeddedLoginRootViewControllerTests`. Full FronteggSwiftTests suite green (747 tests).

Fixes FR-25926.
## Summary
Both `enableSessionPerTenant` branches of `refreshTokenWhenNeeded` reloaded the tenant refresh token with an unconditional `DispatchQueue.main.sync {}`. The only caller, `applicationDidBecomeActive`, is `@MainActor` — so on the main thread `main.sync` deadlocked the app (permanent freeze / watchdog kill). The legacy non-per-tenant branch already guarded with `Thread.isMainThread`.

Extracts the anti-deadlock decision into `FronteggAuth.applyOnMain` (run directly when already on main, dispatch otherwise) and routes both per-tenant branches through it. The helper's primitives are injectable, so the rule is unit-tested without reproducing a real deadlock.

## Test
`RefreshTokenMainThreadGuardTests`. Full FronteggSwiftTests suite green (747 tests).

Fixes FR-25925.
## Summary
The single-flight guard was `if self.refreshingToken { return }` followed by `setRefreshingToken(true)`. Because `setRefreshingToken` dispatches async to main, the check-then-set was **non-atomic**: two concurrent refreshes (scheduled timer, foreground, reconnect, `getOrRefreshAccessTokenAsync`) could both pass the guard and issue duplicate `POST /oauth/token` with the same rotating refresh token. The loser got 401 `failedToRefreshToken`, credentials were cleared and `isAuthenticated=false` — a **spontaneous logout** of a valid session.

Introduces a `RefreshGate` actor whose `tryBegin()` atomically claims the refresh slot; `refreshTokenIfNeededInternal` now gates entry through it. The published `refreshingToken` flag is retained for UI observers but is no longer the concurrency guard. Loser semantics (return false / skip) are unchanged, keeping the fix low-risk on this core path.

## Test
`RefreshGateTests` (concurrent `tryBegin` → exactly one winner). Full suite green (747 tests), including the refresh-recovery / 401-logout / retry tests.

Fixes FR-25927.
## Problem (FR-26003)

The native passkey **registration** flow (`startWebAuthn`) never invoked its completion on success.

`authorizationController(didCompleteWithAuthorization:)` clears `callbackAction` as soon as it returns. But registration isn't actually finished at that point — it still has to POST to the `webauthn/v1/devices/verify` endpoint via the async `verifyNewDeviceSession`. That call signalled its success/failure through the now-`nil` `callbackAction`, so the result was silently dropped and the caller's completion never fired.

## Fix

- Add a dedicated `registrationCompletion` slot that survives the ASAuthorization delegate boundary; `verifyNewDeviceSession` now delivers the registration result through it (via a `completeRegistration` helper that fires exactly once).
- Make `verifyNewDeviceSession` `async` with an injectable transport (`VerifyTransport`), so the completion wiring is unit-testable without a live network round-trip.
- Add a memberwise `WebauthnRegistration` initializer for test construction.

Success/failure semantics of the verify response are unchanged — only the delivery path is fixed.

## Tests

New `PasskeysRegistrationCompletionTests`:
- empty-body 2xx verify → completion fires with no error
- transport error → completion fires with an error

Written TDD (both failed on the pre-fix signaling for the exact drop, then passed). Full suite green: **747 tests, 0 failures**.
## Summary
`loginWithPasskeys` had two defects:
- The **success** path ended at `setCredentials` and never invoked `completion`, hanging any caller awaiting the result.
- The `FronteggError` **failure** branch called `completion` but never reset `isLoading`, leaving the loader spinning forever (only the generic-error branch reset it).

Refactors `loginWithPasskeys` to take an injectable `auth` + assertion provider so both outcomes are unit-testable, then invokes `completion` (.success/.failure) and resets `isLoading` on every exit path. Adds a memberwise `WebauthnAssertion` initializer so a canned assertion can be supplied in tests.

> Scope: **login path only.** The registration-path completion bug (`callbackAction` nil'd before `verifyNewDeviceSession` resolves) needs a separate ASAuthorization delegate-lifetime change and is tracked as FR-26003.

## Test
`PasskeysLoginCompletionTests` (success + failure). Full suite green (747 tests).

Fixes FR-25928 (login path).
Fixes the DSN-hijack half of FR-25990. **No dependency or deployment-target changes.**

## Problem — DSN hijack

The SDK called `SentrySDK.start()` with Frontegg's hardcoded DSN on init, binding the **process-global** Sentry client to our DSN. A host app running its own Sentry then had its events routed to Frontegg's project instead of the customer's.

## Fix

Build a private `SentryClient` + `SentryHub` and route all Frontegg telemetry (errors, messages, breadcrumbs, user, tags, scope) through it. We never call `SentrySDK.start()`, so the host app's global Sentry is untouched — Sentry's recommended pattern for embedded SDKs. Per-call context is layered on a copy of the hub scope (`Scope(scope: hub.scope)`) so global metadata is preserved. Breadcrumb redaction, `logLevel` gating, and offline caching are unchanged.

## Test

`SentryIsolatedHubTests.test_initialize_doesNotStartGlobalSentrySDK` asserts `SentrySDK.isEnabled` stays `false` after `initialize()` — RED before, GREEN after. Full unit-test suite green (**753 tests**).

## Part 2 (Xcode 26.6 build failure) — intentionally NOT here

The ticket's second symptom (`failed to build module 'Sentry'` on Xcode 26.6) could **not be reproduced** on a clean SPM build with the exact toolchain (Xcode 26.6 / 17F113, Swift 6.3.3, sentry-cocoa 8.58.0): the static `Sentry` product builds fine for both simulator and device. The customer is on v1.3.11 (SPM-only; CocoaPods tops out at 1.2.76), so their failure appears specific to their app's build environment. Pending the customer's full error log + build settings before shipping a linking-model change (`Sentry-Dynamic`) or a v9 bump (which would break iOS 14). Tracked separately.
Fixed problem with login blocking.

## v1.3.11

- Fixed: embedded step-up renders the MFA challenge instead of a blank page — the embedded login WebView now exposes the native `getTokens` token bridge (the same protocol the Admin Portal uses), and a new step-up web driver routes the hosted login box to its step-up page and completes with an elevated (stepped-up) token via the existing OAuth callback. Requires hosted login box ≥ 7.118.0. (FR-24939 — [#275](https://github.com/frontegg/frontegg-ios-swift/pull/275), [#278](https://github.com/frontegg/frontegg-ios-swift/pull/278))
- Fixed: the step-up authorize URL now emits OIDC-compliant integer `max_age` (`60`, previously `60.0`). ([#278](https://github.com/frontegg/frontegg-ios-swift/pull/278))
- Fixed: the connectivity observer stays alive across repeated offline/online cycles, so automatic offline recovery keeps working after multiple network drops. (FR-25783 — [#277](https://github.com/frontegg/frontegg-ios-swift/pull/277))
- Added: embedded step-up E2E coverage (`testEmbeddedStepUpMfaChallenge`) exercising the full `acr_values` → step-up page → elevated-token flow against the mock auth server. ([#278](https://github.com/frontegg/frontegg-ios-swift/pull/278))

## v1.3.10
- Added: Admin Portal hosted-login mode support — opening the embedded Admin Portal no longer forces a second login (native token bridge).

## v1.3.9
- Fixed: entitlement checks now run the full decision-logic evaluation on device (plans, feature flags, and per-rule conditions), matching the web SDKs — a feature gated by a plan's `defaultTreatment: false` no longer reports `isEntitled = true`. (FR-24821)
- Changed: Sentry breadcrumbs now respect the configured `logLevel`, and verbose info-level logs were trimmed — sharply reduces Sentry/log volume at the default `warn` level.
- Added: opening the embedded Admin Portal reuses the existing session instead of forcing a second login.

## v1.3.8
Fix for step Up feature with MFA.

## v1.3.7
## Summary

Port of [frontegg/frontegg-android-kotlin#254](https://github.com/frontegg/frontegg-android-kotlin/pull/254) to the Swift SDK. Adds the missing cache invalidation step in `setCredentialsInternal` so `getFeatureEntitlements` cannot leak the previous tenant's verdict during the in-flight reload window or after a failed reload.

## Why

`setCredentialsInternal` — the workhorse that `switchTenant` routes through after re-minting tokens — fires `loadEntitlements(forceRefresh: true)` on the new tenant's access token but never invalidates the cache first. Two windows still leak the previous tenant's view:

1. **In-flight reload** — between `loadEntitlements` being called and `performEntitlementsLoad`'s `Task` writing the new state, `getFeatureEntitlements()` keeps returning the PREVIOUS tenant's verdict. State and `hasLoaded` are unchanged until the load completes.

2. **Failed reload** — `Entitlements.load` returns `false` on HTTP error or decode failure WITHOUT touching `_state` ([Entitlements.swift:74-78](Sources/FronteggSwift/services/Entitlements.swift#L74-L78), [:94-97](Sources/FronteggSwift/services/Entitlements.swift#L94-L97)). The cache is pinned to the previous tenant forever — until another `getUserEntitlements` call eventually succeeds, or until the SDK process restarts.

**Customer-visible symptom (FR-24821):** after switching to a tenant without the `sso` feature, `fronteggAuth.getFeatureEntitlements(featureKey: "sso")` still reports `isEntitled = true`. With this change, the verdict is one of:

- the new tenant's verdict (reload succeeded — normal case), or
- `Entitlement(isEntitled: false, justification: "MISSING_FEATURE")` on the empty cache during the in-flight window or after a failed reload.

Never the previous tenant's verdict.

> NB: Swift's `Entitlements.checkFeature` reports `MISSING_FEATURE` on an empty state, whereas the Android counterpart returns `ENTITLEMENTS_NOT_LOADED` when `hasLoaded == false`. Same defensive boolean (`isEntitled == false`), different justification string. Documented in the failed-reload test. This PR doesn't change the justification surface — that's a separate platform-parity item if we ever want to align.

## The fix

One line in `setCredentialsInternal`, immediately before `loadEntitlements(forceRefresh: true)`:

```swift
entitlements.clear()
loadEntitlements(forceRefresh: true)
```

For login / restore-from-storage paths the cache is already empty (in-memory only, no persistence), so the clear is a no-op. The behavior change is scoped to tenant switching, where `setCredentialsInternal` runs with a populated cache from the prior tenant.

## Tests

Three regression tests in [`FronteggAuthEntitlementsTests`](Tests/FronteggSwiftTests/FronteggAuthEntitlementsTests.swift), sharing a `seedTenantAEntitlementsCacheWithSSO()` helper plus tenant-B JWT / User builders plus a `BlockingAuthEntitlementsApi`-driven poll helper:

| # | Test | What it covers | FAILS without fix? |
|---|---|---|---|
| 1 | `…(FR-24821 happy path)` | Successful reload returning empty entitlements for tenant B. Asserts `hasLoaded` true, `state.featureKeys` empty, `getFeatureEntitlements("sso") → MISSING_FEATURE`. | No — `loadEntitlements` is already fired. Kept as top-level guard for the customer-reported symptom. |
| 2 | `…in-flight window` | Blocks the reload's HTTP response so the load Task stays suspended in `api.getRequest`. Asserts cache is already empty + `hasLoaded` is already false BEFORE load completes. | **Yes** — without fix, `hasLoaded` stays true (tenant A's `{sso}`) until load completes. |
| 3 | `…failed reload` | Reload responds 500. `Entitlements.load` returns false on HTTP error without touching `_state`. With fix: cache empty, `getFeatureEntitlements("sso").isEntitled == false`. | **Yes** — without fix, cache stays pinned to tenant A's `{sso}` forever. |

Differential verified by temporarily removing `entitlements.clear()` from `setCredentialsInternal` and re-running: tests 2 and 3 fail, test 1 passes.

## Test plan

- [x] All 3 new tests pass with fix
- [x] Tests 2 and 3 fail without fix (differential — temporarily reverted the production change and re-ran)
- [x] Test 1 passes on bare master (top-level FR-24821 regression guard)
- [x] `xcodebuild -scheme FronteggSwift -destination 'platform=iOS Simulator,name=iPhone 16 Pro,OS=18.6' test` — full suite **683 tests / 0 failures / 18 skipped**
- [ ] Manual: in a demo app, force a tenant-B reload failure (e.g., kill network mid-switch) and confirm `getFeatureEntitlements("sso")` no longer reports the previous tenant's verdict

## Diff

- `+13 lines` in [FronteggAuth+CredentialHydration.swift](Sources/FronteggSwift/auth/FronteggAuth+CredentialHydration.swift) (1 line of code + 12-line explanatory comment).
- `+227 lines` in [FronteggAuthEntitlementsTests.swift](Tests/FronteggSwiftTests/FronteggAuthEntitlementsTests.swift) (helpers + 3 tests).

## Related

- [frontegg-android-kotlin#254](https://github.com/frontegg/frontegg-android-kotlin/pull/254) — the equivalent Android fix this is ported from.


## v1.3.6

- Sentry's automatic network breadcrumbs have been disabled
## Summary

Follow-up to [#261](https://github.com/frontegg/frontegg-ios-swift/pull/261). Removes the `Unit Tests (Thread Sanitizer)` job from [.github/workflows/demo-e2e.yml](.github/workflows/demo-e2e.yml).

## Why

The TSan job that landed in #261 has two known issues:

1. **Real race in `FronteggSwift.FeLogger.dispatchToDelegate`** — reproduces locally during `LoggerDelegateTests` when run as part of the full suite. Delegate-registration writes from one test race dispatch-queue reads from another.
2. **Test-runner hang under TSan instrumentation** — even with `timeout-minutes: 25`, the job sits at ~25m26s before timing out on every PR.

Pulling the job is cleaner than leaving it as a 25-min advisory failure on every PR. Both findings are captured in `CONTRIBUTING.md` → "Known TSan findings (CI integration deferred)" for the follow-up that fixes the race and re-adds the job.

## Changes

- `.github/workflows/demo-e2e.yml` — remove the `unit-tests-tsan` job, its entry from the `summary` job's `needs:`, the artifact-download step, and the `Append Thread Sanitizer summary` step.
- `CONTRIBUTING.md` — update the "Unit tests with Thread Sanitizer" section to say it's local-only; replace the old "Thread Sanitizer — currently advisory" subsection with "Known TSan findings (CI integration deferred)" that documents both blockers for the re-add.

## Test plan

- [ ] CI: all checks pass without TSan job
- [ ] No red \`Unit Tests (Thread Sanitizer)\` mark on this PR
- [ ] After merge, future PRs no longer run TSan


## v1.3.5
## Summary
Adds Admin Portal BETA version to the SDK. Opens `${baseUrl}/oauth/portal?appId=<applicationId>` in a WebView that shares the process-wide CookieManager with the SDK's login WebView so authenticated users don't see a second login.

- New public surface: `AdminPortalView` from anywhere in the host app
- Demo app: "Open Admin Portal" button on the home screen

## Implementation details
`applicationId` is required. Without it, the portal renders "Application not found" after login when the SDK was configured with an application context.

## v1.3.4
Removed logging of 502/503 errors for Sentry

## v1.3.3
## Summary
- When a user logs out while offline (or network drops during logout), `reconnectedToInternet()` only ran the authenticated path (`refreshTokenIfNeeded`), which is a no-op without tokens — leaving a blank screen
- Added unauthenticated handling: detects no-session state and clears offline flags + reloads the login page via `reloadFreshLoginPage()`
- Mirrors the existing `recheckConnection()` logic for the automatic reconnection callback


## v1.3.2
- Added disableAutoRefresh feature

## v1.3.1
- `reinitWithRegion()` accessed `FronteggApp.shared.entitlementsEnabled` during `FronteggApp.init()`, before the singleton was assigned — causing `EXC_BREAKPOINT` crash for returning users on multi-region configs with entitlements enabled
- Pass `entitlementsEnabled` as a parameter to `reinitWithRegion()` instead of referencing the singleton, consistent with how `manualInit()` and `manualInitRegions()` already work

## v1.3.0

**Added**
- Offline mode support with authenticated startup session restore, network path assessment, and offline state handling
- Step-up authentication methods via refactored OAuth state handling
- Customizable OAuth error handling and presentation
- Transactional logout process with timeout for cookie clearing
- Transactional refresh token handling with enhanced diagnostics
- API retry logic for `/me` and `/me/tenants` endpoints with error handling
- Social login watchdog to recover from stalled `/oauth/account/social/success` pages
- `offlineDebounceDelay` plist option (default `2.0s`) — configurable delay before committing to offline mode, prevents flicker during WiFi-to-cellular handoff
- `dismissAuthSessionOnOffline` plist option (default `false`) — opt-in cancellation of active Safari auth sheet when device goes offline

**Changed**
- Refactored connectivity and refresh handling to use async/await for improved responsiveness
- Made login progress state actor-safe and enhanced token exchange handling
- Skip PKCE injection for custom providers to align with hosted social flow
- Generation-based invalidation for connectivity callbacks to prevent stale offline transitions
- Enhanced API error handling and logging for GET requests
- Improved redirect URI extraction with base path and root callback alias support
- Increased offline debounce delay from 0.6s to 2.0s (configurable via plist) to reduce false offline transitions
- Improved `suggestSavePassword` error message to include expected payload format for custom login script integration

**Fixed**
- Fix PKCE state registration race condition — serialize `registerPendingOAuth` with NSLock to prevent concurrent calls from overwriting each other's state entries, which caused "Invalid or stale OAuth state" on first login attempt
- Remove WebView warmup (`warmingWebView`) that generated a competing authorize URL during app startup, causing PKCE state mismatch with the real login WebView
- Fix social login watchdog infinite retry loop — the retry counter was reset on each reload because `socialSuccessRetryCount` was zeroed when the reloaded `/social/success` page re-triggered navigation detection; now only genuinely fresh flows reset the counter
- Prevent incorrect setting of `isSocialLoginFlow` in OIDC SSO process, ensuring correct PKCE `code_verifier` usage
- Prevent unexpected logout by refreshing token on tenant retrieval failure (FR-22001)
- Fix tenant ID persistence and credential namespace issues
- Handle stalled social login success page with retry logic and improved error visibility
- Skip connectivity state handling if generation has changed during token updates
- Improve async handling in connectivity checks and token change monitoring
- Add Sentry breadcrumb when hosted login callback arrives with unregistered OAuth state for improved diagnostics

## v1.2.79
- Require Swift SDK E2E workflow for release PRs
**Changed**
- Token refresh: HTTP 408, 429, and 5xx on refresh (oauth/token and tenant refresh) are treated as transient and retried via the existing offline/retry path instead of mapping to failedToRefreshToken (which cleared the session).
- Connectivity classification: isConnectivityError recognizes ApiError.refreshEndpointTransient so behavior matches other retryable failures

**Fixed**
- Intermittent logout and auth state issues when the network is poor or the API briefly returns gateway/rate-limit responses during refresh, while 401 and other non-transient failures still end the session as before.

## v1.2.78
**Entitlements support**
- Adds support for Frontegg Entitlements so apps can load and check user features and permissions.
- What’s new
- Load entitlements from the Frontegg API and cache them locally
- Check feature and permission access with `getFeatureEntitlements`, `getPermissionEntitlements`, and `getEntitlements`
- Entitlements load automatically on login and refresh; cache is cleared on logout
- Enable via `entitlementsEnabled: true` in Frontegg.plist

**Docs & demos**
- Entitlements section in README
- Entitlements UI in demo apps

## v1.2.77
Changed baseUrl and clientId for test and demo projects.
- Replace Cocao deprecated swift dependency manager
ephemeralSession fix

## v1.2.76
Fixed: "Remember MFA Device" Setting Ignored

## v1.2.75
- added login for account support

## v1.2.74
- covered bigger area with unit tests
- removed local sentry flag

## v1.2.73
Fixed regression in Microsoft URL handling for 1.2.72. Need to upgrade to 1.2.73.
Removed security package

## v1.2.72
- updated url handler for microsoft

## v1.2.71
Increased logs for sdk.
- Google redirect callback handling

## v1.2.70
- added callback for Microsoft login `/social/success`

## v1.2.69
Google: Uses shared session → shows saved accounts
Microsoft: Uses shared session → shows saved accounts

## v1.2.68
Fix: Improved token refresh reliability when enableSessionPerTenant is enabled
- Added migration-safe logic that falls back to legacy global tokens if tenant-specific tokens or lastActiveTenantId are not yet available (e.g. right after upgrading from a version without per-tenant sessions)
- This prevents one-time refresh failures on the first app launch after upgrade while still using existing tokens, and ensures a smoother transition to per-tenant token storage

Fix: Social login PKCE flow
 - Hardened the OAuth callback handler to be more defensive (better error checks, weak self, more logging).
  - Improved tenant-specific token refresh behavior, including safe fallback to legacy tokens for migration scenarios – making refresh failures less likely to log out existing users.
  - Added rich PKCE debug logging around token exchange so that future customer logs immediately reveal whether the verifier is present, its length, and the redirect URI used.
  - Ensured `WebAuthenticator` is always created with the correct presentation anchor and, for Microsoft, uses a non-ephemeral session while still using ephemeral sessions for other providers
### Sentry Error Tracking

- **Feature Flag**: Added `enableSentryLogging` in `Frontegg.plist` to enable/disable Sentry logging
- **Offline Support**: Configurable `sentryMaxQueueSize` (default: 30) for event queuing during offline periods
- **Comprehensive Breadcrumbs**: Automatic tracking of social login flows, OAuth callbacks, token refresh attempts, and associated domains configuration
- **Trace ID Correlation**: Trace IDs from API responses logged to Sentry breadcrumbs and local files

### Enhanced Logging

- **Social Login Visibility**: Detailed logging for `ASWebAuthenticationSession` flows including callback URLs, query parameters, and redirect success/failure
- **Associated Domains Verification**: Startup logging to verify associated domains configuration
- **Improved Error Messages**: Refresh token errors now include detailed API error messages

## Migration Notes

If you were using `enableTraceIdLogging`:

1. Remove `enableTraceIdLogging` from your `Frontegg.plist`
2. Add `enableSentryLogging`:
   
   <key>enableSentryLogging</key>
   <true/>
   ## Dependencies

- Added Sentry SDK dependency (`~> 8.46.0`)

## v1.2.67
- updated logout api 

## v1.2.66
- microsoft verification callback support

## v1.2.65
- updated to use `POST` instead of `GET`

## v1.2.64
- added web example `SignUp` flow with usage of `/frontegg/oauth/authorize/silent`

## v1.2.63
- Replaced silent authorize api  

## v1.2.62
- Offline Mode /test Calls Fixes
- Network Monitoring Enhancements
- Session Per Tenant Fixes
- Offline Authentication Improvements
- **New debug utility**: Added `TraceIdLogger` class to capture and store `frontegg-trace-id` headers from API responses
- **Configurable via plist**: Added `enableTraceIdLogging` boolean flag to `FronteggPlist` config
-  **Configurable monitoring interval**: Added `networkMonitoringInterval` config option (defaults to 10 seconds) to control frequency of `/test` calls
- fixed keychain error in demo app
- added more debug logs

## v1.2.61
- Only one subscription exists at a time (previous ones are canceled)
- Only one monitoring instance runs at a time (stopped before starting)
- Rapid successive calls are debounced to prevent multiple simultaneous starts
- /test calls only occur when the user is not logged in (no tokens)

## v1.2.60
- Before login (login screen shown): /test calls run every 10 seconds to check connectivity
- After login (user authenticated): /test calls stop completely, reducing network usage
- After logout: /test calls resume automatically
- Respects configuration: Only runs when enableOfflineMode == true in Frontegg.plist

## v1.2.59
- If the customer leaves enableOfflineMode false (the default), the SDK will no longer schedule the 10‑second background probes to `/fe-auth/test` at all, significantly reducing network usage during normal app usage (before and after authentication)
- `NetworkStatusMonitor.isActive` is still available and used for on-demand checks (e.g., before refreshing tokens) but those do not run every 10 seconds and won’t generate the continuous `/test` traffic they’re seeing
- Apps that do rely on Frontegg’s offline mode can keep `enableOfflineMode = true` and will retain the existing connectivity monitoring behavior

## v1.2.58
Fixed: Login with SSO OIDC.

## v1.2.57
Fixed: Google Login fails to redirect to app in embeddedMode when Safari session exists

## v1.2.56
https://frontegg.atlassian.net/browse/FR-22800

## v1.2.55
Redirect fixing for unlock account, forgot password and invite existing user to another tenant.

## v1.2.54
Fixed: post Activation Redirect to App fails, leaving user on "Opening Application" page

## v1.2.53
FR-22756 Unexpecred logouts fix.

## v1.2.52
Apple login fix in webview from embedded mode.
Magic links directLogin fix.

## v1.2.51
Added example of receiving token after login session below the "Sensitive action" button.

## v1.2.50
Fixed race condition for handleHostedLoginCallback method.
- Add a debounce when transitioning to offline to avoid brief misfires during quick reconnects
- Cancel any pending offline transition immediately when connectivity is restored

Implementation:
`FronteggAuth`:
1. Added offlineDebounceWork and offlineDebounceDelay = 0.6s
2. `disconnectedFromInternet()` now schedules setIsOfflineMode(true) after the debounce delay
3. `reconnectedToInternet()` cancels the pending work and sets isOfflineMode(false) immediately.

## v1.2.49
FR-22001 - Fix network connection monitor and add isOfflineMode indicator

<!-- CURSOR_SUMMARY -->
---

> [!NOTE]
> Introduce offline mode with a revamped network monitor, integrate reconnection-aware auth flows, and add demo UI for no-connection states.
> 
> - **Core Auth (`Sources/FronteggSwift/FronteggAuth.swift`)**:
>   - Add offline state handling: `reconnectedToInternet()`, `disconnectedFromInternet()`, `recheckConnection()`, and `setIsOfflineMode(false)` on successful auth.
>   - Integrate `NetworkStatusMonitor`: `configure(...)`, background monitoring, and gating feature-flag/social-config loads on `isActive`.
>   - Centralize retry/backoff via `handleOfflineLikeFailure(...)`; classify errors with `isConnectivityError(...)`; adjust token refresh/logout flows accordingly.
>   - Warm webview on main thread via `warmingWebViewAsync()` and clean up sequence.
> - **State (`Sources/FronteggSwift/state/FronteggState.swift`)**:
>   - Add `@Published isOfflineMode` with thread-safe setter.
> - **Networking (`Sources/FronteggSwift/utils/NetworkStatusMonitor.swift`)**:
>   - Overhaul to strict reachability: configurable base URL probes (HEAD/GET), cached state, path monitoring, periodic checks, and token-based onChange handlers; expose async `isActive`.
> - **Demo App**:
>   - Add `demo-embedded/NoConnectionPage.swift` and show it when `isOfflineMode` is true.
>   - Update `demo-embedded/MyApp.swift` to branch UI among loading, logged-in, login, and no-connection.
>   - Show "Offline Mode" indicator in `demo-embedded/UserPage.swift`.
> 
> <sup>Written by [Cursor Bugbot](https://cursor.com/dashboard?tab=bugbot) for commit 2ebd47da5bf85efa4ca14e6edef7bc31357cb3d9. This will update automatically on new commits. Configure [here](https://cursor.com/dashboard?tab=bugbot).</sup>
<!-- /CURSOR_SUMMARY -->

## v1.2.48
FR-22185 - Added support for trigger login with custom sso via WebAuthenticationSession
FR-22185 - Fix offline mode
FR-22001 - Support embedded social login flows
- Detect legacy social login flow when authorizationUrl starts with /identity/resources/auth/v2/user/sso/default/
- Add legacyAuthorizeURL method to generate legacy URLs
- Modify handleSocialLogin to automatically switch to legacy flow when needed
- Maintain backward compatibility with existing configurations

<!-- CURSOR_SUMMARY -->
---

> [!NOTE]
> Release v1.2.48 adding custom SSO via WebAuthenticationSession, legacy embedded social login handling, offline fix, and podspec/changelog updates.
> 
> - **Release v1.2.48**
>   - **Auth**: Add custom SSO login via `WebAuthenticationSession`.
>   - **Embedded Social Login**: Detect legacy flow, auto-switch when `authorizationUrl` matches legacy path, and add `legacyAuthorizeURL`.
>   - **Fix**: Offline mode.
> - **Versioning/Docs**: Update `CHANGELOG.md`, move `v1.2.47` to `CHANGELOG.old.md`, and bump `FronteggSwift.podspec` to `1.2.48`.
> 
> <sup>Written by [Cursor Bugbot](https://cursor.com/dashboard?tab=bugbot) for commit 31e66ee26717b8b0b7cd67052af8fad646e50ffe. This will update automatically on new commits. Configure [here](https://cursor.com/dashboard?tab=bugbot).</sup>
<!-- /CURSOR_SUMMARY -->

## v1.2.47
This PR introduces fixes and enhancements to the logout flow, adds offline mode support, and addresses critical issues in login handling.
- updated readme with new frontegg.plist keys

## v1.2.46
- Modified `generateRedirectUri` method. It includes `path` now.
- Modified `AuthorizeUrlGenerator.generate` method.  It includes `path` now.
- Check Internet connection before run DEBUG checks

## v1.2.45
- Reduce number of full page load when loading login page

## v1.2.44
- Fix ConfigurationCheck.swift
- Updated example projects UI
Fix e2e trigger ref
- Added background color to web view to avoid blinks on redirect 

## v1.2.43
- Fix publish workflow

## v1.2.42
### 🔧 Enhancements
- **Improved WKWebView Performance**  
  Optimized the WebView initialization and loading flow for faster render and smoother UX.

- **Unified Loading Indicators**  
  Standardized the loading experience across login pages and social login flows for consistent UI behavior.

- **Social Login Stability**  
  Prevented unnecessary reloads of the login page when canceling a social login popup.

- **Unified Loader Support**  
  Integrated support for a centralized loading mechanism across the SDK.

---

### 🐞 Bug Fixes
- Fixed various crash scenarios related to view lifecycle and state handling in authentication flows.

---

### 🧪 QA & Automation
- **Simulator E2E Tests Added**  
  Extended test coverage with end-to-end tests running on iOS simulators.

- **Pre-Release E2E Trigger**  
  Introduced automatic E2E test triggers before each release to catch issues

## v1.2.41
- clear `fe_refresh` cookie on logout 

## v1.2.40
- Updated README.md
- Clear `frontegg.com` while logout;
- Do not post identity/resources/auth/v1/logout if refreshToken is null
- Updated README.md

## v1.2.39
FR-20294 - Reset login completion when deep link triggered

## v1.2.38
- Updated docs.
- Fixed opening external urls
- Support deep linking for redirect in Embedded Login WebView

## v1.2.37
-Added `step-up` instruction.
- Fixed `step-up` callback

## v1.2.36
- Fixed step-up
- updated demo projects
- added application-id project

# v1.2.35
- Added automation of generation CHANGELOG.md
- made `DefaultLoader`.`customLoaderView` public for flutter capability
