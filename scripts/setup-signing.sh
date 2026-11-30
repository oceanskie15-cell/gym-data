#!/usr/bin/env bash
# One-time helper: creates YOUR private signing key and a v3 "rotation lineage" so people who already
# installed the app (signed with the public debug.keystore) can still update to the new key.
#
# Needs: Java (keytool) and Android build-tools (apksigner, 33+). Run from the repo root:
#     bash scripts/setup-signing.sh
# Output goes to ./signing-secrets/ (git-ignored). Paste the values into GitHub > Settings > Secrets
# and variables > Actions, then DELETE the folder. Keep an offline backup of gymdata-release.jks:
# if you lose it you can never ship an update to existing installs.
set -euo pipefail

APKSIGNER="${APKSIGNER:-$(command -v apksigner || true)}"
if [ -z "$APKSIGNER" ] && [ -n "${ANDROID_HOME:-}" ]; then
  APKSIGNER="$(ls -d "$ANDROID_HOME"/build-tools/*/apksigner | sort -V | tail -1)"
fi
[ -x "$APKSIGNER" ] || { echo "apksigner not found. Install Android build-tools or set APKSIGNER=/path/to/apksigner"; exit 1; }
[ -f debug.keystore ] || { echo "Run this from the repo root (debug.keystore not found)."; exit 1; }

OUT=signing-secrets
[ -e "$OUT" ] && { echo "$OUT already exists - move or delete it first."; exit 1; }
mkdir -m 700 "$OUT"

read -r -s -p "Choose a strong password for the new key: " PW; echo
read -r -s -p "Repeat it: " PW2; echo
[ "$PW" = "$PW2" ] && [ "${#PW}" -ge 12 ] || { echo "Passwords differ or are shorter than 12 characters."; rm -rf "$OUT"; exit 1; }
export PW

keytool -genkeypair -keystore "$OUT/gymdata-release.jks" -storetype PKCS12 -alias gymdata \
  -keyalg RSA -keysize 4096 -validity 36500 -dname "CN=Gym Data, O=Gym Data, C=IN" \
  -storepass:env PW -keypass:env PW

# old key (public debug key) -> new key. The old key is trusted only to hand over to the new one.
export OLD_PW=android
"$APKSIGNER" rotate --out "$OUT/signing.lineage" \
  --old-signer --ks debug.keystore --ks-key-alias androiddebugkey --ks-pass env:OLD_PW \
  --new-signer --ks "$OUT/gymdata-release.jks" --ks-key-alias gymdata --ks-pass env:PW

b64() { base64 -w0 "$1" 2>/dev/null || base64 "$1" | tr -d '\n'; }
b64 "$OUT/gymdata-release.jks" > "$OUT/ANDROID_KEYSTORE_BASE64.txt"
b64 "$OUT/signing.lineage"     > "$OUT/ANDROID_SIGNING_LINEAGE_BASE64.txt"
printf '%s' "$PW"      > "$OUT/ANDROID_KEYSTORE_PASSWORD.txt"
printf '%s' "$PW"      > "$OUT/ANDROID_KEY_PASSWORD.txt"
printf '%s' "gymdata"  > "$OUT/ANDROID_KEY_ALIAS.txt"

echo
echo "New key SHA-1 (add it in Firebase console > Project settings > your Android app > Add fingerprint):"
keytool -list -v -keystore "$OUT/gymdata-release.jks" -alias gymdata -storepass:env PW | grep 'SHA1:' | sed 's/^ *//'
echo
echo "Now create 5 GitHub Actions secrets named exactly like the files in $OUT/ (file contents = secret value)."
echo "Then delete $OUT/ after backing up gymdata-release.jks somewhere offline."
