#!/usr/bin/env bash
# Builds the store AAB and IPA against the production API and refuses a build that still points at localhost.
set -euo pipefail
cd "$(dirname "$0")/../app"

api=https://commandvibe-api-889388170734.europe-central2.run.app
version=$(sed -n 's/^version: //p' pubspec.yaml)
out="$(cd .. && pwd)/../commandvibe-releases/$version"
mkdir -p "$out"

flutter build appbundle --release --dart-define=API="$api"
# `flutter build ipa` exits 0 even when the export fails, so an IPA left from an earlier build must not survive.
rm -f build/ios/ipa/*.ipa
flutter build ipa --release --dart-define=API="$api"
ls build/ios/ipa/*.ipa >/dev/null 2>&1 || { echo "FAIL: the IPA was not exported (signing account or certificate?)" >&2; exit 1; }

for artifact in build/app/outputs/bundle/release/app-release.aab build/ios/ipa/*.ipa; do
  check=$(mktemp -d)
  case "$artifact" in
    *.aab) unzip -q "$artifact" 'base/lib/arm64-v8a/libapp.so' -d "$check"; binary="$check/base/lib/arm64-v8a/libapp.so" ;;
    *) unzip -q "$artifact" 'Payload/Runner.app/Frameworks/App.framework/App' -d "$check"; binary="$check/Payload/Runner.app/Frameworks/App.framework/App" ;;
  esac
  # Read into a file first: `grep -q` closing the pipe early would fail the pipeline under pipefail.
  strings "$binary" > "$check/strings.txt"
  if grep -q 'localhost:3000' "$check/strings.txt"; then echo "FAIL: $artifact points at localhost" >&2; exit 1; fi
  if ! grep -q "$api" "$check/strings.txt"; then echo "FAIL: $artifact lacks the production API" >&2; exit 1; fi
done

cp build/app/outputs/bundle/release/app-release.aab "$out/commandvibe-$version.aab"
cp build/ios/ipa/*.ipa "$out/commandvibe-$version.ipa"
(cd "$out" && shasum -a 256 "commandvibe-$version.aab" > "commandvibe-$version.aab.sha256" && shasum -a 256 "commandvibe-$version.ipa" > "commandvibe-$version.ipa.sha256")
echo "built $version in $out"
