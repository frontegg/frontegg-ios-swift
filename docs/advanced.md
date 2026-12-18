# Advanced options

In this guide, you'll find an overview and best practices for enabling advanced features like passkeys and multi-app configurations.

## Multi-app support

If your Frontegg workspace supports multiple apps, you need to specify which one your iOS client should use.

To enable this feature, add `applicationId` to `Frontegg.plist` as follows:

```xml
<plist version="1.0">
  <dict>
    <key>applicationId</key>
    <string>{{FRONTEGG_APPLICATION_ID}}</string>

    <key>baseUrl</key>
    <string>{{FRONTEGG_BASE_URL}}</string>

    <key>clientId</key>
    <string>{{FRONTEGG_CLIENT_ID}}</string>
  </dict>
</plist>
```

- Replace `{{FRONTEGG_APPLICATION_ID}}` with your application ID.
- Replace `{{FRONTEGG_BASE_URL}}` with the domain name from your Frontegg Portal.
- Replace `{{FRONTEGG_CLIENT_ID}}` with your Frontegg client ID.

## Login per account (custom login box)

When your Frontegg workspace uses **login per account**, each account (tenant) has its own login URL and branded login experience. To route users to a specific account’s login from the iOS app, set the account alias via config or in code.

### Enable via config (Frontegg.plist)

Add `loginOrganizationAlias` to your `Frontegg.plist` and set it to the account’s **alias** (the identifier configured in Frontegg for that account). Leave the key out or set it to an empty string for standard (non–login-per-account) login.

```xml
<key>loginOrganizationAlias</key>
<string>acme</string>
```

The SDK reads this at startup and adds `organization=<alias>` to the authorize URL for all login flows. No code changes are required.

### Set the account alias in code

You can also set `loginOrganizationAlias` on `FronteggApp` at runtime (e.g. from a deep link or tenant context). This overrides the plist value. Set it to the account’s **alias** so the SDK adds `organization=<alias>` to the authorize URL.

**Query parameter (recommended)**  
If your app knows the account from a URL or deep link (e.g. `?organization=acme`), set the alias before presenting login:

```swift
// Before showing login (e.g. when user opens a tenant-specific link)
FronteggApp.shared.loginOrganizationAlias = "acme"  // account alias from your URL/context
// Then call your usual login flow (hosted or embedded)
```

**Subdomain**  
If you use subdomains per account (e.g. `acme.yourdomain.com`), derive the alias from the host and set it the same way before login.

### Hosted vs embedded

- **Hosted login**: The authorize URL becomes `https://[YOUR_DOMAIN]/oauth/authorize?organization=[ALIAS]&...`.
- **Embedded login**: The same `organization` query parameter is included when loading the login page in the WebView.

All login entry points (hosted, embedded, social, magic link, etc.) use `FronteggApp.shared.loginOrganizationAlias` when generating the authorize URL, so you only need to set it once before starting the flow.

### Limitations

- **Switching tenants**: `switchTenant` is not supported between accounts that have custom login boxes. Users who need to use another such account must log in again (with that account’s alias set).
- If you only need different app URLs per account and not different login experiences, use [Application URL](https://developers.frontegg.com/api/tenants/accounts/tenantcontrollerv1_createtenant#applicationurl) configuration instead of custom login boxes.

## Multi-region support

If you operate across multiple regions, you can dynamically switch between environments at runtime.

### Update `Frontegg.plist` for regions

1. Remove the existing `baseUrl` and `clientId` keys.
2. Add a new array key named `regions`. This array will hold dictionaries for each region.

```xml
<plist version="1.0">
  <dict>
    <key>regions</key>
    <array>
      <dict>
        <key>key</key>
        <string>us-region</string>
        <key>baseUrl</key>
        <string>https://{{FRONTEGG_BASE_URL}}</string>
        <key>clientId</key>
        <string>{{FRONTEGG_CLIENT_ID}}</string>
      </dict>
      <!-- Add more regions here -->
    </array>
  </dict>
</plist>
```

- Replace `{{FRONTEGG_BASE_URL}}` with the domain name from your Frontegg Portal.
- Replace `{{FRONTEGG_CLIENT_ID}}` with your Frontegg client ID.

### Configure associated domains

Each region must have its domain added to the iOS app for proper redirection and authentication. For example:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.developer.applesignin</key>
	<array>
		<string>Default</string>
	</array>
	<key>com.apple.developer.associated-domains</key>
	<array>
		<string>webcredentials:autheu.davidantoon.me</string>
		<string>applinks:autheu.davidantoon.me</string>
		<string>webcredentials:authus.davidantoon.me</string>
		<string>applinks:authus.davidantoon.me</string>
		<string>webcredentials:davidantoon.me</string>
	</array>
</dict>
</plist>
```

1. Open your project in **Xcode**.  
2. In the **Project Navigator**, click on your **project name**.  
3. Select your **target application**.  
4. Go to the **Signing & Capabilities** tab.  
5. Click **+ Capability**, then add **Associated Domains**.  
6. Under the **Associated Domains** section, click the **+** button.  
7. Add the following entries:
   ```
   applinks:your-associated-domain.com
   webcredentials:your-associated-domain.com
   ```

   For example, if your domain is `https://example.com`, add `applinks:example.com` and `webcredentials:example.com`.

8. Click **Done**.

### Implement region selection UI

The final step is to implement a user interface that allows the user to select their region. You can design this UI in any way that fits your application's needs.

**Important considerations**

- **Switching Regions**:  
  To switch regions, update the selected value in `UserDefaults`. If issues occur, re-installing the application may be required to reset stored data.

- **Data Isolation**:  
  Ensure that all data handling and API calls are region-specific. This is essential to prevent data leakage or access across different regions.


In the follwing example app, a simple picker view is used to let users choose their region.

```swift
import SwiftUI
import FronteggSwift

struct SelectRegionView: View {
    @EnvironmentObject var fronteggAuth: FronteggAuth

    var body: some View {
        VStack(alignment: .leading) {
            Text("Select your region")
                .font(.title)

            ForEach(fronteggAuth.regionData, id: \.key.self) { region in
                Button(action: {
                    FronteggApp.shared.initWithRegion(regionKey: region.key)
                }) {
                    VStack(alignment: .leading) {
                        Text("Region - \(region.key.uppercased())")
                            .font(.headline)
                        Text(region.baseUrl)
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .padding()
        .navigationTitle("Region")
    }
}
```

This is what this example looks like:

|                     Select EU Region                     |                     Select US Region                     |
|:--------------------------------------------------------:|:--------------------------------------------------------:|
| ![eu-region-example.gif](./images/eu-region-example.gif) | ![us-region-example.gif](./images/us-region-example.gif) |

## Logout after reinstall

To force logout when a user reinstalls the app, update your `Frontegg.plist` file:

```xml
<plist version="1.0">
  <dict>
    <key>keepUserLoggedInAfterReinstall</key>
    <false/>
    ...
  </dict>
</plist>
```

By default `keepUserLoggedInAfterReinstall` is `true`.

## Disable auto refresh

The SDK refreshes tokens automatically. To take full control of when that happens, set `disableAutoRefresh` in `Frontegg.plist`:

```xml
<key>disableAutoRefresh</key>
<true/>
```

- Defaults to `false`.
- When `true`, all internal refresh flows are blocked, including timers and offline-mode refreshing.
- Explicit calls such as `getOrRefreshAccessTokenAsync()` still work, so you can refresh on your own schedule.

## DPoP (sender-constrained tokens)

The SDK can bind tokens to a key held on the device, following [RFC 9449](https://www.rfc-editor.org/rfc/rfc9449). Turn DPoP on for your application in the Frontegg portal, then set `enableDPoP` in `Frontegg.plist`:

```xml
<key>enableDPoP</key>
<true/>
```

- Defaults to `false`. When `false`, the SDK sends no DPoP headers.
- The key is a P-256 key, created in the Secure Enclave when the device has one, or in software on the simulator. It is stored in the Keychain and replaced on logout.
- The SDK sends a `DPoP` proof on its `POST /oauth/token` calls (authorization-code exchange and refresh-token grants). The server then binds the refresh token to the key and returns `token_type: "DPoP"`.
- Refreshing through the per-tenant endpoint (`enableSessionPerTenant`) does not send a proof.
- The key is stored as this-device-only and can be used after the first unlock, so background refreshes work while the device is locked. If the key can't be read (for example, before the first unlock after a restart), the SDK doesn't send the token request, keeps the session, and retries later. The DPoP methods below throw `FronteggDPoPError.keyUnavailable` in that case.

To call your own API with a DPoP-bound access token:

```swift
var request = URLRequest(url: URL(string: "https://api.example.com/items")!)
request.httpMethod = "GET"
try FronteggAuth.shared.applyDPoP(to: &request)
// Sets "Authorization: DPoP <access token>" and a "DPoP" proof that includes `ath`
```

You can also use `dpopAuthorizationHeaders(method:url:)` or `dpopProof(method:url:)`. If your server replies with a `DPoP-Nonce` header, pass the response to `FronteggAuth.shared.dpop?.recordNonce(from:)`. Later proofs for that origin will include the nonce.

## Native Google sign-in

The optional `FronteggGoogleSignIn` library signs users in with the [Google Sign-In SDK](https://developers.google.com/identity/sign-in/ios) and exchanges the Google ID token with Frontegg, instead of going through the hosted login page. Apps that don't add the library get no new dependency.

1. Add the `FronteggGoogleSignIn` product of this package to your app target, next to `FronteggSwift`. It works with GoogleSignIn-iOS 7.x through 9.x.
2. In the Google Cloud project that holds the Google web client configured in Frontegg's Google social login, create an **iOS** OAuth client for your bundle ID.
3. In `Info.plist`, set `GIDClientID` to that iOS client ID, and add its reversed client ID (`com.googleusercontent.apps.…`) as a URL scheme.
4. Turn it on at launch, and pass Google's redirect back to it:

```swift
import FronteggSwift
import FronteggGoogleSignIn

FronteggApp.shared.googleSignIn = FronteggGoogleSignIn()

// SwiftUI
.onOpenURL { url in
    _ = FronteggGoogleSignIn.handle(url)
}
```

Then call it from your own button:

```swift
FronteggAuth.shared.loginWithGoogle { result in
    switch result {
    case .success(let user): print("Signed in as \(user.email)")
    case .failure(let error): print("Google sign-in failed: \(error.localizedDescription)")
    }
}
```

- Native sign-in needs your own Google app: configure Google social login in Frontegg with your custom credentials (client ID and secret). Google issues ID tokens only for a web client in the same Cloud project as your iOS client, so Frontegg's default shared Google app can't be used; with it, `loginWithGoogle` fails with `.configError(.socialLoginMissing("Google"))` and the login box uses the browser flow without showing the Google sheet.
- The Google web client ID comes from that Google social login and is used as the ID token's audience, so there is nothing else to configure in Frontegg.
- With `googleSignIn` set, the Google button of the embedded login box (with `handleLoginWithSocialProvider` on, the default) and `handleSocialLogin(providerString: "google", ...)` use it too, including with `useLegacySocialLoginFlow`. A cancel stays on the login box; any other failure falls back to the browser flow. Google sign-up, step-up and login per account (`loginOrganizationAlias` set) use the browser flow.
- If Google social login is not active in Frontegg, `loginWithGoogle` fails with `.configError(.socialLoginMissing("Google"))`. Once Google login is usable, its Frontegg settings are reused for 60 seconds, so turning it off or changing its client ID applies within a minute; turning it on applies at the next attempt. If the user dismisses the Google sheet, it fails with `.authError(.operationCanceled)`. During a step-up, or with `loginOrganizationAlias` set, it fails with `.authError(.operationCanceled)` without showing the Google sheet; use the login box there.
- An MFA-required response continues in the MFA flow, as other native sign-ins do.
- `FronteggGoogleSignIn` uses `GIDSignIn.sharedInstance`. It restores the app's `configuration` afterwards and, once Google returns a user, signs that Google user out, so Frontegg leaves no Google session behind; this also happens when the Frontegg exchange then fails. A cancelled attempt leaves the app's Google session as it was. An app that also signs users in with Google Sign-In for its own purposes should sign its user in again after a successful Frontegg Google login.

## Entitlements

The SDK can load and check user entitlements — features and permissions — from the Frontegg Entitlements API. Set `entitlementsEnabled` to `true` in `Frontegg.plist`, then:

1. Entitlements are fetched automatically on login. You can also call `FronteggApp.shared.auth.loadEntitlements(forceRefresh:completion:)` yourself. By default (`forceRefresh: false`) the SDK uses the cached entitlements when available and makes no network call; pass `forceRefresh: true` to always fetch from `GET .../frontegg/entitlements/api/v2/user-entitlements`.
2. Check against the cached state:
   - `getFeatureEntitlements(featureKey:)` — by feature key
   - `getPermissionEntitlements(permissionKey:)` — by permission key
   - `getEntitlements(options:)` — unified check with `EntitledToOptions.featureKey(_)` or `.permissionKey(_)`

Every check after `loadEntitlements` reads in-memory state, so there are no further network calls. The cache is cleared on logout. The raw cached keys are available via `FronteggApp.shared.auth.entitlements.state` (`EntitlementState`: `featureKeys`, `permissionKeys`).

## Logging

The SDK includes built-in logging capabilities to help you debug and monitor your application.

### Log Levels

The SDK supports the following log levels (from most verbose to least):

- `trace` - Detailed tracing information
- `debug` - Debug information for development
- `info` - General informational messages
- `warn` - Warning messages (default)
- `error` - Error conditions
- `critical` - Critical error conditions

### What is the difference between `trace` and `debug` (and others)?

In this SDK, the configured `logLevel` acts as a threshold. Selecting a level enables logs at that level **and all more severe levels**:

- `trace`: trace + debug + info + warn + error + critical
- `debug`: debug + info + warn + error + critical
- `info`: info + warn + error + critical
- `warn`: warn + error + critical
- `error`: error + critical
- `critical`: critical only

Practical guidance:
- Use `debug` for most troubleshooting sessions.
- Use `trace` only when you need very detailed step-by-step flow tracing (it can be noisy).

### Default Log Level

By default, the SDK uses **`warn`** log level, which means only warnings, errors, and critical messages will be logged.

### Configuring Log Level

You can configure the log level in your `Frontegg.plist` file:

```xml
<key>logLevel</key>
<string>debug</string>
```

Available values: `trace`, `debug`, `info`, `warn`, `error`, `critical`

### Logger Delegate

You can forward SDK log events to your own logging pipeline by implementing
`FronteggLoggerDelegate`.

```swift
final class SDKLogBridge: FronteggLoggerDelegate {
    func fronteggSDK(didLog message: String, level: FeLogger.Level, tag: String) {
        DispatchQueue.global(qos: .utility).async {
            print("[\(tag)] \(level): \(message)")
        }
    }
}

let bridge = SDKLogBridge()

// Capture logs as early as possible.
FeLogger.delegate = bridge

// Or set it after SDK initialization.
FronteggApp.shared.loggerDelegate = bridge
```

Notes:

- The delegate is stored weakly. Retain your bridge in app code.
- The delegate is called synchronously on the originating thread.
- `logLevel` controls the SDK's built-in `os.Logger` output only. The delegate
  receives all SDK log events.
- `info`, `warn`, `error`, and `critical` delegate messages are sanitized before
  delivery.
- `trace` and `debug` delegate messages are forwarded as-is and may contain
  sensitive values, so filter them before exporting to production systems.
- Assign `FeLogger.delegate` before accessing `FronteggApp.shared` if you need
  bootstrap logs.
- Avoid expensive work or recursive logging directly in the callback. Dispatch
  long-running export work to your own queue.

### OAuth Error Presentation and Delegate

The SDK can either render OAuth failures using its built-in toast or delegate
presentation to your app.

By default, the SDK uses:

```swift
FronteggApp.shared.oauthErrorPresentation = .toast
```

In `.toast` mode, the SDK shows its own top toast with a normalized,
user-facing error message.

If you want full control over the UI, switch to `.delegate` and implement
`FronteggOAuthErrorDelegate`:

```swift
import UIKit
import FronteggSwift

final class OAuthErrorBridge: FronteggOAuthErrorDelegate {
    weak var presenter: UIViewController?

    init(presenter: UIViewController) {
        self.presenter = presenter
    }

    func fronteggSDK(didReceiveOAuthError context: FronteggOAuthErrorContext) {
        let title: String
        switch context.flow {
        case .socialLogin:
            title = "Social Login Failed"
        case .sso, .customSSO:
            title = "SSO Failed"
        default:
            title = "Authentication Failed"
        }

        let alert = UIAlertController(
            title: title,
            message: context.displayMessage,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        presenter?.present(alert, animated: true)
    }
}

final class LoginViewController: UIViewController {
    private var oauthErrorBridge: OAuthErrorBridge?

    override func viewDidLoad() {
        super.viewDidLoad()

        let bridge = OAuthErrorBridge(presenter: self)
        oauthErrorBridge = bridge

        FronteggApp.shared.oauthErrorPresentation = .delegate
        FronteggApp.shared.oauthErrorDelegate = bridge
    }
}
```

The delegate receives a `FronteggOAuthErrorContext` with:

- `displayMessage`: the user-facing message the SDK would show in toast mode.
- `errorCode`: the raw OAuth error code, when available.
- `errorDescription`: the decoded OAuth error description, when available.
- `error`: the underlying `FronteggError`.
- `flow`: which OAuth flow failed (`login`, `socialLogin`, `sso`,
  `customSSO`, `apple`, `mfa`, `stepUp`, `verification`).
- `embeddedMode`: whether the SDK was running in embedded mode.

Notes:

- `oauthErrorPresentation` defaults to `.toast`.
- In `.delegate` mode, the SDK does not show its built-in toast.
- The delegate is stored weakly. Retain it in app code.
- The delegate callback is delivered on the main thread.
- User-cancelled OAuth flows are not reported to the delegate and do not show a
  toast.
- The auth flow's completion handlers still run. The delegate is only for UI
  presentation.

SwiftUI apps can use the same delegate approach by updating view state from the
callback and presenting an `.alert`, `.sheet`, or custom banner using
`context.displayMessage`.

### Trace ID Logging

The SDK logs trace IDs from API responses (in the `frontegg-trace-id` header) in two ways:

1. **File-based logging**: Saves trace IDs to a local file `frontegg-trace-ids.log` in your project directory (or Documents directory in the simulator) for local development
2. **Sentry breadcrumbs**: When the feature flag `mobile-enable-logging` is on, trace IDs are also sent to Sentry for production debugging and correlating client-side issues with server logs

Sentry reporting (including trace ID breadcrumbs) is controlled only by the remote feature flag `mobile-enable-logging`, not by plist.

### Sentry Max Queue Size

You can configure the maximum number of events that Sentry will cache when offline. This prevents memory abuse during extended offline periods.

```xml
<key>sentryMaxQueueSize</key>
<integer>30</integer>
```

- **Default**: `30`
- **Description**: Maximum number of events (errors, messages, breadcrumbs) that Sentry will cache locally when the device is offline. This maps to Sentry's `maxCacheItems` setting. When the cache is full, older events are dropped to make room for new ones. Sentry automatically sends cached events when the network becomes available.
- **Recommendation**: For apps with frequent offline periods, consider a lower value (e.g., `20`) to reduce memory usage. For apps that need comprehensive offline logging, you can increase it (e.g., `50`).

## Complete Frontegg.plist Configuration Reference

This section documents all available configuration keys in `Frontegg.plist`.

### Required Keys

| Key | Type | Description |
|-----|------|-------------|
| `baseUrl` | String | Your Frontegg domain (e.g., `https://app-xxxx.frontegg.com`) |
| `clientId` | String | Your Frontegg client ID |

### Optional Authentication Keys

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `applicationId` | String | `nil` | Application ID for multi-app workspaces |
| `embeddedMode` | Boolean | `true` | Use embedded webview (`true`) or system browser (`false`) for login. On iPad with iPadOS 27+, `login()` always uses the embedded webview |
| `loginWithSocialLogin` | Boolean | `true` | Enable social login (Google, GitHub, etc.) |
| `handleLoginWithCustomSocialLoginProvider` | Boolean | `true` | Enable custom social login providers |
| `handleLoginWithSocialProvider` | Boolean | `true` | Enable social provider login handlers |
| `loginWithSSO` | Boolean | `false` | Enable SSO login |
| `loginWithCustomSSO` | Boolean | `false` | Enable custom SSO login |
| `useLegacySocialLoginFlow` | Boolean | `false` | Use legacy social login flow (for backward compatibility) |
| `useAsWebAuthenticationForAppleLogin` | Boolean | `false` | Use `ASWebAuthenticationSession` for Apple Sign In |

### Session Management Keys

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `keepUserLoggedInAfterReinstall` | Boolean | `true` | Keep user logged in after app reinstall |
| `enableSessionPerTenant` | Boolean | `false` | Enable separate sessions per tenant (multi-tenancy) |
| `keychainService` | String | `"frontegg"` | Keychain service name for storing credentials |
| `enableDPoP` | Boolean | `false` | Send DPoP proofs on token requests to get sender-constrained tokens |

### Offline Mode Keys

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `enableOfflineMode` | Boolean | `false` | Enable offline mode - keep user logged in when network is unavailable |
| `networkMonitoringInterval` | Number | `10` | Interval (in seconds) for network status monitoring when offline mode is enabled |
| `offlineDebounceDelay` | Number | `2.0` | Delay (in seconds) before the SDK commits to offline mode after connectivity loss. Higher values prevent flicker during brief connectivity gaps (e.g. WiFi to cellular handoff). |
| `dismissAuthSessionOnOffline` | Boolean | `false` | When `true`, the SDK cancels any active Safari authentication sheet (ASWebAuthenticationSession) when the device goes offline. Enable this if your app shows a custom offline UI that would otherwise be hidden behind the auth sheet. Defaults to `false` to avoid dismissing the sheet during brief connectivity gaps. |

### Offline Mode Usage

When `enableOfflineMode` is set to `true`, the SDK preserves the user's authenticated session when the device loses connectivity. This is critical for apps that must remain accessible without network (e.g., aviation, field service, industrial).

For the full integration guide, including:

- custom unauthenticated offline UI wiring
- authenticated offline fallback rules
- logout and reconnect expectations
- troubleshooting for sticky offline screens or blank transitions
- the behavior changes between the previous baseline and the current SDK behavior

see [Offline Mode and Custom Offline UI](offline-mode.md).

#### Quick rules

- Gate logged-in UI on `isAuthenticated`, not on `user != nil`.
- Show your custom offline page only when `isAuthenticated == false && isOfflineMode == true`.
- Keep authenticated users in the authenticated area even when `isOfflineMode == true`.
- Wire the Retry action on your custom offline page to `fronteggAuth.recheckConnection()`.
- When offline, `getOrRefreshAccessTokenAsync()` returns the cached access token if one is available.

#### Offline restore on app restart

When the app is reopened without network, the SDK restores the session from keychain if sufficient artifacts exist:

| Cached state | Offline behavior |
|-------------|-----------------|
| Access token + refresh token | Authenticated offline, full restore |
| Access token only | Authenticated offline, no refresh capability until reconnect |
| Refresh token + cached user profile | Authenticated offline, can refresh when reconnect |
| Refresh token only (no cached profile) | Not authenticated offline — artifacts preserved for reconnect |
| No tokens | Not authenticated |

### Logging Keys

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `logLevel` | String | `"warn"` | Log level: `trace`, `debug`, `info`, `warn`, `error`, `critical` |
| `sentryMaxQueueSize` | Integer | `30` | Maximum number of events to queue when offline (Sentry) |

### UI Customization Keys

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `backgroundColor` | String | `nil` | Background color of the embedded login web view, as `#RRGGBB` or `#RRGGBBAA` (or an asset-catalog color name). It is painted between pages during the OAuth redirect, so set it to match your app's loader to avoid a white frame. Unset leaves the web view transparent over the login screen's system background. |
| `shouldSuggestSavePassword` | Boolean | `false` | Enable iOS password autofill suggestions |

### Cookie Management Keys

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `cookieRegex` | String | `nil` | Regular expression to match cookies for deletion (e.g., `"^_fe.*\|^session.*"`) |
| `deleteCookieForHostOnly` | Boolean | `true` | Delete cookies only for the host (excluding subdomains) |

### Advanced Keys

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `lateInit` | Boolean | `false` | Enable late initialization (allows SDK to initialize without full config) |
| `enableAppAttest` | Boolean | `false` | Enable App Attest key management via `FronteggApp.shared.appAttest` (see [App Attest](#app-attest-device-attestation)) |

### Multi-Region Configuration

Instead of `baseUrl` and `clientId`, you can use a `regions` array for multi-region support:

```xml
<key>regions</key>
<array>
  <dict>
    <key>key</key>
    <string>us-region</string>
    <key>baseUrl</key>
    <string>https://app-us.frontegg.com</string>
    <key>clientId</key>
    <string>your-client-id</string>
    <key>applicationId</key>
    <string>your-app-id</string>
  </dict>
  <dict>
    <key>key</key>
    <string>eu-region</string>
    <key>baseUrl</key>
    <string>https://app-eu.frontegg.com</string>
    <key>clientId</key>
    <string>your-client-id</string>
  </dict>
</array>
```

### Example Complete Configuration

```xml
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <!-- Required -->
  <key>baseUrl</key>
  <string>https://app-xxxx.frontegg.com</string>
  <key>clientId</key>
  <string>your-client-id</string>
  
  <!-- Optional: Multi-app -->
  <key>applicationId</key>
  <string>your-application-id</string>
  
  <!-- Optional: Authentication -->
  <key>embeddedMode</key>
  <true/>
  <key>loginWithSocialLogin</key>
  <true/>
  
  <!-- Optional: Session Management -->
  <key>keepUserLoggedInAfterReinstall</key>
  <true/>
  <key>enableSessionPerTenant</key>
  <true/>
  
  <!-- Optional: Offline Mode -->
  <key>enableOfflineMode</key>
  <true/>
  <key>networkMonitoringInterval</key>
  <real>10</real>
  <key>offlineDebounceDelay</key>
  <real>2.0</real>
  <key>dismissAuthSessionOnOffline</key>
  <false/>
  
  <!-- Optional: Logging -->
  <key>logLevel</key>
  <string>debug</string>
  <key>sentryMaxQueueSize</key>
  <integer>30</integer>
  
  <!-- Optional: UI Customization -->
  <key>backgroundColor</key>
  <string>#FFFFFF</string>
  
  <!-- Optional: Cookie Management -->
  <key>cookieRegex</key>
  <string>^_fe.*|^session.*</string>
  <key>deleteCookieForHostOnly</key>
  <true/>
</dict>
</plist>
```

## Passkeys authentication (iOS 15+)

Passkeys provide a seamless, passwordless login experience using WebAuthn and platform-level biometric authentication.

**Prerequisites**

1. **iOS Version**: Ensure your project targets **iOS 15 or later** to support the necessary WebAuthn APIs.
2. **Associated Domain**: Configure your app's associated domains to enable passkeys functionality.
3. **Frontegg SDK Version**: Use Frontegg iOS SDK version **1.2.24 or later**.

### Configure associated domains in Xcode

1. Open your project in **Xcode**
2. Go to your **target** settings
3. Open the **Signing & Capabilities** tab
4. Click the **+ Capability** button and add **Associated Domains**
5. Under **Associated Domains**, click the **+** and add: `webcredentials:your-domain.com`. For example, if your domain is `https://example.com`, use `webcredentials:example.com`.

### Host the `.well-known/webauthn` file

1. On your server, create a JSON file at the following location: `https://your-domain.com/.well-known/webauthn`.
2. Use the structure below:

```json
{
  "origins": [
    "https://your-domain.com",
    "https://subdomain.your-domain.com"
  ]
}
```

3. Ensure this file is publicly accessible (HTTP 200 OK).

### Test domain association

Verify that your associated domain configuration works using Apple's [Associated Domains Validator](https://developer.apple.com/contact/request/associated-domains).

### Register passkeys

Call this method from your app to enable passkeys registration for a user:

```swift
import FronteggSwift

func registerPasskeys() {
    if #available(iOS 15.0, *) {
        FronteggAuth.shared.registerPasskeys()
    } else {
        print("Passkeys are only supported on iOS 15 or later.")
    }
}
```

### Login with passkeys

To log users in using a stored passkey:

```swift
import FronteggSwift

func loginWithPasskeys() {
    if #available(iOS 15.0, *) {
        FronteggAuth.shared.loginWithPasskeys { result in
            switch result {
            case .success(let user):
                print("User logged in: \(user)")
            case .failure(let error):
                print("Error logging in: \(error)")
            }
        }
    } else {
        print("Passkeys are only supported on iOS 15 or later.")
    }
}
```

## Step-up authentication

Step-Up Authentication allows you to temporarily elevate a user's authentication level to perform sensitive actions. This is useful for operations like updating credentials, accessing confidential data, or performing secure transactions.


#### `stepUp`

Starts the step-up authentication flow. This will usually trigger a secondary authentication method ( e.g. biometric, MFA, etc).

`maxAge` (optional): How long the elevated session is considered valid, in seconds.

`completion`: A closure called after authentication finishes. If step-up fails, it receives an error.

```
Task {
    await FronteggAuth.shared.stepUp(maxAge: 300) { error in
        if let error = error {
            print("Step-up failed: \(error.localizedDescription)")
            return
        }

        // Authentication successful, continue with the secure action
        self.performSensitiveAction()
    }
}
```

#### `isSteppedUp`

This method hecks whether the user has recently completed a step-up authentication and whether it is still valid.


```
let isSteppedUp = FronteggAuth.shared.isSteppedUp(maxAge: 300) // 300 seconds = 5 minutes

if isSteppedUp {
    // Proceed with secure operation
} else {
    // Trigger step-up flow
}
```

**Example**
```
func performSensitiveFlow() {
    let isElevated = FronteggAuth.shared.isSteppedUp(maxAge: 300)

    if isElevated {
        performSensitiveAction()
    } else {
        Task {
            await FronteggAuth.shared.stepUp(maxAge: 300) { error in
                if let error = error {
                    showAlert("Authentication Failed", message: error.localizedDescription)
                    return
                }
                performSensitiveAction()
            }
        }
    }
}

func performSensitiveAction() {
    // Proceed with a high-security task
    print("Secure action performed.")
}
```

## App Attest (device attestation)

Opt-in support for Apple [App Attest](https://developer.apple.com/documentation/devicecheck/establishing-your-app-s-integrity) (iOS 14+). The SDK manages the App Attest key and produces attestations and assertions; it does not send them to Frontegg. Verify them on your own backend.

### Enable

1. Set `enableAppAttest` to `true` in `Frontegg.plist`.
2. In Xcode, add the **App Attest** capability, or add the entitlement to your `.entitlements` file:

```xml
<key>com.apple.developer.devicecheck.appattest-environment</key>
<string>production</string>
```

Use `development` while testing against Apple's sandbox. App Attest is unavailable on the simulator, so `isSupported` is `false` there.

### Attest the key

Fetch a one-time challenge from your server, attest, and send the result back for verification:

```swift
let appAttest = FronteggApp.shared.appAttest

guard appAttest.isSupported, try await !appAttest.isKeyAttested() else { return }

let challenge = try await myBackend.fetchAttestationChallenge()
let attestation = try await appAttest.attestKey(challenge: challenge)
try await myBackend.verifyAttestation(
    keyId: attestation.keyId,
    attestationObject: attestation.attestationObject,
    challenge: challenge
)
```

The client data hash is `SHA256(challenge)`. The key identifier and whether it has been attested are stored in the keychain under `<keychainService>.appattest`, so they are reused across launches and survive logout.

Apple lets each key be attested only once. Once the stored key is attested, `attestKey(challenge:)` throws `keyAlreadyAttested` without contacting Apple, so an attested key is never replaced implicitly. To attest a new key, for example when your server lost the previous one, call `resetKey()` first:

```swift
await appAttest.resetKey()
let attestation = try await appAttest.attestKey(challenge: challenge)
```

If the system rejects a key that has not been attested yet, the SDK generates a new key and retries attestation once. Calls to `attestKey`, `generateAssertion` and `resetKey` run one at a time, so an assertion never races a key change.

### Sign requests

After the key is attested, sign each request with an assertion over request data that includes a fresh server challenge:

```swift
let requestData = try JSONEncoder().encode(payloadWithChallenge)
let headers = try await appAttest.assertionHeaders(for: requestData)
// X-Frontegg-App-Attest-Key-Id, X-Frontegg-App-Attest-Assertion (base64)
```

Use `generateAssertion(for:)` to get the raw assertion instead.

### Errors

`FronteggAppAttestError`:

| Case | Meaning |
|------|---------|
| `disabled` | `enableAppAttest` is not set |
| `unsupported` | Simulator, unsupported device, or missing entitlement |
| `keyNotAttested` | No attested key yet; call `attestKey(challenge:)` |
| `keyAlreadyAttested` | The stored key is already attested; keep using it, or call `resetKey()` before `attestKey(challenge:)` to attest a new key |
| `keyInvalidated` | The attested key is no longer valid (for example after a restore to a new device) and was removed; call `attestKey(challenge:)` again |
| `invalidKey` | A fresh key was also rejected |
| `serverUnavailable` | Apple's service is unreachable; retry later |
| `failed(String)` | Any other failure, including a locked keychain; the stored key is kept |

Call `resetKey()` to discard the stored key.

## Admin portal (BETA)

The Admin Portal is a hosted page that lets end users manage their account, profile, sessions, and tenant settings. The SDK ships an `AdminPortalView` SwiftUI view (iOS 14+) that loads the portal at `${baseUrl}/oauth/portal` in an embedded `WKWebView`.

The web view shares the SDK's persistent cookie store, so users who are already authenticated through the SDK's login flow are not asked to sign in again. If the cookies are missing or stale, the portal renders its own login form — after a one-time sign-in the cookies persist for next time.

> The Admin Portal entry point is in **BETA** as of SDK version `1.3.5`. The public API may still change.

### Multi-app prerequisite

For multi-app workspaces, set `applicationId` in your `Frontegg.plist` (see [Multi-app support](#multi-app-support)). The SDK appends `?appId=<applicationId>` to the portal URL. Without it, the portal renders **"Application not found"** after sign-in. Single-app workspaces don't need this.

### Present from SwiftUI

Present the view as a sheet (or any other modal style) from anywhere in your app:

```swift
import SwiftUI
import FronteggSwift

struct ProfileView: View {
    @State private var showAdminPortal = false

    var body: some View {
        Button("Open Admin Portal") {
            showAdminPortal = true
        }
        .sheet(isPresented: $showAdminPortal) {
            AdminPortalView()
        }
    }
}
```

### Present from UIKit

Wrap `AdminPortalView` in a `UIHostingController` and present it:

```swift
import UIKit
import SwiftUI
import FronteggSwift

final class ProfileViewController: UIViewController {
    @objc func openAdminPortal() {
        let host = UIHostingController(rootView: AdminPortalView())
        host.modalPresentationStyle = .pageSheet
        present(host, animated: true)
    }
}
```

### Layout on phones

By default the portal renders its desktop layout at 1024px and scales it to fit, so the sidebar stays visible. On phones that makes the text small. Pass `layout: .responsive` to use the device's real width instead; below 767px the sidebar collapses into a menu button, as it does in mobile Safari:

```swift
AdminPortalView(layout: .responsive)
```

| Layout | Behaviour |
|---|---|
| `.desktop` (default) | Desktop layout at 1024px, scaled to fit; sidebar always visible. |
| `.responsive` | Device width with the system's content mode; the portal adapts to the screen as it does in Safari. |

### Dismissal

The portal is dismissed in one of two ways:

- The user swipes down on the sheet (standard iOS sheet behaviour).
- The user taps the portal's **X** button — the page calls `window.close()`, which the SDK bridges to the SwiftUI `presentationMode` dismiss.

No additional code is required to wire this up.
