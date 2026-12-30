# HAmini 2.0 · Beta 1

Native Home Assistant client for ARMv7 iPhone, iPod touch and iPad. StandBy is available on iPad only. iOS 5.0 is the deployment target; runtime compatibility is still under test.

## License

HAmini is free software licensed under the GNU General Public License, version 3 only (GPL-3.0-only), without warranty. See [LICENSE](LICENSE). Copyright (C) 2026 HAmini contributors. The built IPA includes the license as `LICENSE-HAmini` and third-party notices as `THIRD-PARTY-NOTICES.txt`; Settings → About shows them inside the app.

The build tool [Meow](https://github.com/sqmrak/meow) is also GPL-3.0-only. It is a separate compiler and packager; its code is not part of the IPA. The pinned commit used for this build and the full license links for Meow, Yoko, SocketRocket and Chromium are in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

Built with [meow](https://github.com/sqmrak/meow) by [@sqmrak](https://github.com/sqmrak).

## Build

Use Linux or WSL with [Meow](https://github.com/sqmrak/meow), its iPhoneOS 9.2 SDK, a C compiler, Python 3, unzip, sha256sum, lipo and ldid. Extract the [Yoko 1.4.0 stable SDK](https://github.com/sqmrak/yoko/releases/download/v1.4.0-stable/Yoko-v1.4.0-stable-sdk.zip) outside the checkout. Point `YOKO` to the folder containing `YKWebView.h` and `SHA256SUMS`, `TOOLCHAIN_BIN` to the directory with lipo and ldid, and `MEOW` to the Meow executable. The corresponding source of Meow is at https://github.com/sqmrak/meow/tree/b45e821a9e807abef6941fddb94f40f351390caa and Yoko's at https://github.com/sqmrak/yoko/tree/v1.4.0-stable .

Run `bash scripts/build.sh`. The script verifies the pinned SDK manifest, builds the native app, bundles the signed ARMv7 browser library with its data and notices, and checks `build/HAmini.ipa`. Running Meow alone skips packaging. Installation requires an environment supporting embedded, ad-hoc signed libraries.

## Testing sign-in

Use a disposable test account. In setup choose Home Assistant, enter the HTTPS origin including any custom port, then select Yoko for the server's sign-in page or supply a long-lived token. The token field is optional for Yoko. Only use a trusted server. The browser runs in the app process and may retain site data.

Build 24 accepts HTTP on private and loopback IPv4 addresses after confirmation. Use only disposable credentials in an isolated lab: HTTP exposes credentials and commands. The experimental browser flow uses a same-origin `/robots.txt` callback. Avoid logging query strings. Native HTTPS requests must pass the device's own certificate checks.

Import a dashboard in Settings. Supported core cards and entity references from custom cards (including solar power-flow cards) are shown with native values; unsupported controls remain limited. Imports are stored per server in app preferences, not Keychain. Settings and favorite/imported dashboard selection are separate. Removing the login clears the imported dashboard for that server.

Select favorites after sign-in. The client loads the area, device and entity registries over WebSocket. Events trigger a REST refresh, with ten-second polling as fallback. Without registry permission, the client tries `/api/template` and falls back to states alone. Confirmed on/off commands support lights, fans, switches and input booleans. Commands require a snapshot less than 15 seconds old. The device Keychain holds the server and refresh token or long-lived token when setup finishes. Browser cookies are separate. StandBy on iPad shows weather and up to four other favorites.

The build also needs curl and tar to retrieve [SocketRocket 0.4.2](https://github.com/facebookincubator/SocketRocket/tree/0.4.2). Its pinned archive is cached under build/. The build uses the non-ICU path and disables debug mode. See LICENSE-SocketRocket inside the IPA. Yoko is distributed under GPLv3; see its LICENSE, NOTICE and Chromium acknowledgments. HAmini is GPL-3.0-only; see LICENSE-HAmini and THIRD-PARTY-NOTICES.txt in the IPA and the source of this repository. The Meow build tool is not embedded in the IPA.
