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
"${MEOW:-meow}" build HAmini-ipa
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
unzip -qo build/HAmini.ipa -d "$stage"
app=$stage/Payload/HAmini.app
mkdir -p "$app/Frameworks"
cp "$yoko"/{content_shell.pak,icudtl.dat,LICENSE,LICENSE-Chromium,Chromium-credits.html,NOTICE} "$app/"
lib=$app/Frameworks/libyoko.dylib
lipo "$yoko/libyoko.dylib" -thin armv7 -output "$lib"
chmod 755 "$lib"
ldid -S "$lib"
ldid -S "$app/HAmini"
(cd "$stage" && python3 -m zipfile -c complete.ipa Payload)
mv "$stage/complete.ipa" build/HAmini.ipa
python3 tests/check.py
