#!/usr/bin/env bash
# Builds DUSKHOLLOW.apk, the Meta Quest app, on GitHub's own servers (they come with Java and Android's build tools).
# The app opens https://duskhollowoffical.github.io in VR. A new signing key is made for every build: its fingerprint is
# added to .well-known/assetlinks.json (the Quest checks that file before it lets the app open the site), and the key
# itself is thrown away when the build ends, so nothing secret is ever stored in this public repository.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
site="$(dirname "$here")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [ -z "$sdk" ]; then echo "Android's build tools were not found (ANDROID_HOME is not set)."; exit 1; fi

pw="$(openssl rand -hex 16)"
keytool -genkeypair -keystore "$work/app.keystore" -storetype PKCS12 -alias duskhollow -keyalg RSA -keysize 2048 \
  -validity 10000 -storepass "$pw" -keypass "$pw" -dname "CN=DUSKHOLLOW, O=DuskHollowOffical" -noprompt
fp="$(keytool -list -v -keystore "$work/app.keystore" -alias duskhollow -storepass "$pw" | sed -n 's/^[[:space:]]*SHA256: //p' | head -1)"
if ! [[ "$fp" =~ ^([0-9A-F]{2}:){31}[0-9A-F]{2}$ ]]; then echo "Could not read the new key's fingerprint."; exit 1; fi
echo "This build's signing key: $fp"
FP="$fp" node -e '
  const fs = require("fs"), file = process.argv[1], fp = process.env.FP;
  const links = JSON.parse(fs.readFileSync(file, "utf8")), prints = links[0].target.sha256_cert_fingerprints;
  if (!prints.includes(fp)) prints.push(fp);
  fs.writeFileSync(file, JSON.stringify(links, null, 2) + "\n");
' "$site/.well-known/assetlinks.json"

cd "$here/project"
chmod +x gradlew
./gradlew --no-daemon --stacktrace assembleRelease

bt="$(ls -d "$sdk"/build-tools/* | sort -V | tail -1)"
"$bt/zipalign" -p -f 4 app/build/outputs/apk/release/app-release-unsigned.apk "$work/aligned.apk"
"$bt/apksigner" sign --ks "$work/app.keystore" --ks-key-alias duskhollow --ks-pass "pass:$pw" --key-pass "pass:$pw" \
  --out "$site/DUSKHOLLOW.apk" "$work/aligned.apk"
"$bt/apksigner" verify --print-certs "$site/DUSKHOLLOW.apk"
echo "Built $site/DUSKHOLLOW.apk"
