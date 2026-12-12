#!/usr/bin/env bash
# Creates the Google Play upload key and android/key.properties.
# Run it yourself: the password is typed here and never stored outside those two files.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STORE="${1:-$HOME/keys/vehicle-logbook-upload.jks}"
PROPS="$ROOT/android/key.properties"

if [[ -e "$STORE" || -e "$PROPS" ]]; then
  echo "Refusing to overwrite an existing key: $STORE or $PROPS" >&2
  exit 1
fi

read -rsp "New keystore password (6+ characters): " KS_PASS; echo
read -rsp "Repeat it: " REPEAT; echo
[[ "$KS_PASS" == "$REPEAT" ]] || { echo "Passwords do not match." >&2; exit 1; }
[[ ${#KS_PASS} -ge 6 ]] || { echo "Password is too short." >&2; exit 1; }
[[ "$KS_PASS" != *\\* ]] || { echo "Do not use a backslash." >&2; exit 1; }

export KS_PASS
umask 077
mkdir -p "$(dirname "$STORE")"
keytool -genkeypair -keystore "$STORE" -alias upload -keyalg RSA -keysize 2048 \
  -validity 10000 -dname "CN=Vehicle Logbook" \
  -storepass:env KS_PASS -keypass:env KS_PASS

printf 'storeFile=%s\nstorePassword=%s\nkeyAlias=upload\nkeyPassword=%s\n' \
  "$STORE" "$KS_PASS" "$KS_PASS" > "$PROPS"

echo "Created $STORE and $PROPS."
echo "Back up both the keystore file and the password somewhere safe."
