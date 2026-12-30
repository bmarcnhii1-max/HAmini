#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
cc -Wall -Werror tests/core.c -o build/core-test
build/core-test
"${MEOW:-meow}" build HAmini-ipa
python3 tests/check.py
