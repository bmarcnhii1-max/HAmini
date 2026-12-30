# HAmini — development build

Native Home Assistant client for ARMv7 iPhone, iPod touch and iPad. StandBy is available on iPad only. iOS 5.0 is the deployment target; runtime compatibility is still under test.

## Build

Use Linux or WSL with Meow, its iPhoneOS 9.2 SDK, a C compiler, Python 3, unzip, sha256sum, lipo and ldid. Extract the [Yoko 1.4.0 stable SDK](https://github.com/sqmrak/yoko/releases/download/v1.4.0-stable/Yoko-v1.4.0-stable-sdk.zip) outside the checkout. Point `YOKO` to the folder containing `YKWebView.h` and `SHA256SUMS`, `TOOLCHAIN_BIN` to the directory with lipo and ldid, and `MEOW` to the Meow executable.

Run `bash scripts/build.sh`. The script verifies the pinned SDK manifest, builds the native app, bundles the signed ARMv7 browser library with its data and notices, and checks `build/HAmini.ipa`. Running Meow alone skips packaging. Installation requires an environment supporting embedded, ad-hoc signed libraries.

## Testing sign-in

Use a disposable test account. In setup choose Home Assistant, enter the HTTPS origin including any custom port, then select Yoko for the server's sign-in page or supply a long-lived token. The token field is optional for Yoko. Only use a trusted server. The browser runs in the app process and may retain site data.

Build 24 accepts HTTP on private and loopback IPv4 addresses after confirmation. Use only disposable credentials in an isolated lab: HTTP exposes credentials and commands. The experimental browser flow uses a same-origin `/robots.txt` callback. Avoid logging query strings. Native HTTPS requests must pass the device's own certificate checks.

Select favorite entities after sign-in. Dashboard cards request states every ten seconds and support confirmed on/off commands for lights, fans, switches and input booleans. Commands require a snapshot less than 15 seconds old. Build 26 stores the server and refresh token or long-lived token in the device Keychain when setup finishes. Browser cookies are separate. StandBy on iPad shows a weather entity and up to four other favorites. Keychain persistence and iPad behavior still need runtime testing. The separate simulated home is a development fixture.
