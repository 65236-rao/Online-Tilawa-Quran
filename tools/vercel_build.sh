#!/usr/bin/env bash
# Vercel build: installs Flutter (if missing), builds the web app into /app
# and puts the landing page at the site root. Output: public_site/
set -euo pipefail
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.1}"

# Flutter's installer needs these; Vercel's build image may not have them.
for tool in unzip which xz; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    (dnf install -y unzip which xz || yum install -y unzip which xz) >/dev/null 2>&1 || true
    break
  fi
done

if command -v flutter >/dev/null 2>&1; then
  FLUTTER=flutter
else
  if [ ! -x .flutter-sdk/bin/flutter ]; then
    git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git .flutter-sdk
  fi
  FLUTTER="$PWD/.flutter-sdk/bin/flutter"
  "$FLUTTER" config --no-analytics --enable-web >/dev/null
fi

"$FLUTTER" --version
"$FLUTTER" pub get
"$FLUTTER" build web --release --base-href /app/

rm -rf public_site
mkdir -p public_site
cp -r web_landing/. public_site/
cp -r build/web public_site/app
rm -f public_site/app/flutter.js.map
echo "Site ready in public_site/"
