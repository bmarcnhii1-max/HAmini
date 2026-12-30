#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
cc -Wall -Werror tests/core.c -o build/core-test
build/core-test
yoko=${YOKO:-$HOME/pinbon-tools/Yoko-1.4.0/Yoko}
export PATH="${TOOLCHAIN_BIN:-$HOME/pinbon-tools/linux/iphone/bin}:$PATH"
(
 cd "$yoko"
 echo "37fb5d45f4f8d9cf65b6df1c3709ff931cc714c046d7a285ad1602d891b132a8  SHA256SUMS" | sha256sum -c -
 sha256sum -c --quiet SHA256SUMS
)
cp "$yoko/YKWebView.h" build/
sr=build/socketrocket.tar.gz
if ! test -f "$sr"; then
 curl -fsSL --retry 2 https://codeload.github.com/facebookincubator/SocketRocket/tar.gz/refs/tags/0.4.2 -o "$sr"
fi
echo "0b21c30fe807f19a36ca8a1d81876f477b4995bbef77f28e4457192490818496  $sr" | sha256sum -c -
tar -xzf "$sr" -C build SocketRocket-0.4.2/{LICENSE,SocketRocket/SRWebSocket.h,SocketRocket/SRWebSocket.m}
sed -i '/^#define HAS_ICU/d' build/SocketRocket-0.4.2/SocketRocket/SRWebSocket.m
"${MEOW:-meow}" build HAmini-ipa
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
unzip -qo build/HAmini.ipa -d "$stage"
app=$stage/Payload/HAmini.app
mkdir -p "$app/Frameworks"
cp build/SocketRocket-0.4.2/LICENSE "$app/LICENSE-SocketRocket"
cp LICENSE "$app/LICENSE-HAmini"
cp THIRD-PARTY-NOTICES.md "$app/THIRD-PARTY-NOTICES.txt"
cp "$yoko"/{content_shell.pak,icudtl.dat,LICENSE,LICENSE-Chromium,Chromium-credits.html,NOTICE} "$app/"
lib=$app/Frameworks/libyoko.dylib
lipo "$yoko/libyoko.dylib" -thin armv7 -output "$lib"
chmod 755 "$lib"
ldid -S "$lib"
python3 - "$app/Info.plist" "$stage/access.plist" <<'PY'
import plistlib,sys
with open(sys.argv[1],"rb") as src:
    bundle=plistlib.load(src)["CFBundleIdentifier"]
with open(sys.argv[2],"wb") as dst:
    plistlib.dump({"application-identifier":bundle,"keychain-access-groups":[bundle]},dst)
PY
ldid -S"$stage/access.plist" "$app/HAmini"
ldid -e "$app/HAmini" > "$stage/signed.plist"
python3 - "$stage/access.plist" "$stage/signed.plist" <<'PY'
import plistlib,sys
with open(sys.argv[1],"rb") as a,open(sys.argv[2],"rb") as b:
    assert plistlib.load(a)==plistlib.load(b), "Keychain entitlements mismatch"
PY
(cd "$stage" && python3 -m zipfile -c complete.ipa Payload)
mv "$stage/complete.ipa" build/HAmini.ipa
python3 tests/check.py
