#!/bin/bash
# Builds the monitor-rgb program from monitor-rgb.swift.
#   --zip        also packs it into monitor-rgb.zip
#   --notarize   packs it and has Apple notarize it (what a release does)
#
# SIGN_IDENTITY  certificate to sign with, e.g. "Developer ID Application"; without it the program is signed
#                ad hoc, which is enough to run it on this Mac, but it cannot update itself
# NOTARY_KEY, NOTARY_KEY_ID, NOTARY_ISSUER_ID
#                App Store Connect team API key for --notarize: path to the .p8 file, key ID and issuer ID
set -euo pipefail
cd "$(dirname "$0")"

BIN="monitor-rgb"
ZIP="monitor-rgb.zip"
IDENTITY="${SIGN_IDENTITY:--}"
MODE="${1:-}"

if [[ "$MODE" == "--notarize" ]]; then
    [[ "$IDENTITY" != "-" ]] || { echo "--notarize needs SIGN_IDENTITY" >&2; exit 1; }
    : "${NOTARY_KEY:?}" "${NOTARY_KEY_ID:?}" "${NOTARY_ISSUER_ID:?}"
fi

rm -f "$BIN" "$ZIP"
swiftc -O -target arm64-apple-macos13.0 -o "$BIN" monitor-rgb.swift

sign=(--force --options runtime --identifier io.github.thominho.monitor-rgb --sign "$IDENTITY")
[[ "$IDENTITY" == "-" ]] || sign+=(--timestamp)
codesign "${sign[@]}" "$BIN"
codesign --verify --strict "$BIN"
echo "Built: $PWD/$BIN"

if [[ "$MODE" == "--zip" || "$MODE" == "--notarize" ]]; then
    ditto -c -k --norsrc --noextattr --noacl "$BIN" "$ZIP"
    echo "Packed: $PWD/$ZIP"
fi

if [[ "$MODE" == "--notarize" ]]; then
    key=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER_ID")
    result="$(xcrun notarytool submit "$ZIP" "${key[@]}" --wait --timeout 30m --output-format json)" || true
    echo "$result"
    if [[ "$(plutil -extract status raw - <<<"$result")" != "Accepted" ]]; then
        xcrun notarytool log "$(plutil -extract id raw - <<<"$result")" "${key[@]}" >&2 || true
        echo "Apple did not notarize the program" >&2
        exit 1
    fi
fi
