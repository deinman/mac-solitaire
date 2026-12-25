#!/bin/bash
#
# Builds, signs, notarizes, and packages a release, then uploads it to GitHub as a draft.
# See MAINTAINING.md for setup and the rules releases have to follow.
#
#   scripts/release.sh 0.2             Make a draft release
#   scripts/release.sh 0.2 --dry-run   Do everything except upload it to GitHub

set -euo pipefail

REPO="deinman/mac-solitaire"
FEED_URL="https://github.com/$REPO/releases/latest/download/appcast.xml"
KEY_ACCOUNT="com.deinman.Solitaire"
NOTARY_PROFILE="solitaire-notary"

step() { printf '\n==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
fail() { printf 'error: %s\n' "$*" >&2; exit 1; }

# Commands without their own message still say where the script stopped.
trap 'printf "error: Stopped at line %s of release.sh\n" "$LINENO" >&2' ERR

# MARK: Arguments

VERSION="${1:-}"
DRY_RUN=false
case "${2:-}" in
    "") ;;
    --dry-run) DRY_RUN=true ;;
    *) fail "Unknown option: $2" ;;
esac
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || fail "Usage: scripts/release.sh <version, like 0.2 or 0.2.1> [--dry-run]"
TAG="v$VERSION"

cd "$(dirname "$0")/.."
COMMIT=$(git rev-parse HEAD)
# Updates are offered by comparing build numbers, so they have to keep going up.
BUILD=$(git rev-list --count HEAD)
OUT="$PWD/build/release-$VERSION-$(date +%Y%m%d-%H%M%S)"
PACKAGES="$PWD/build/SourcePackages"
SPARKLE="$PACKAGES/artifacts/sparkle/Sparkle/bin"

# MARK: Checks

step "Checking that $VERSION (build $BUILD) can be released"

IDENTITY=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -1)
CAN_NOTARIZE=false
if [[ -n "$IDENTITY" ]] && xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null 2>&1; then
    CAN_NOTARIZE=true
fi

if $DRY_RUN; then
    [[ -z "$(git status --porcelain)" ]] || warn "There are uncommitted changes"
    [[ -n "$IDENTITY" ]] || warn "No Developer ID certificate, so this build is only good for testing"
    $CAN_NOTARIZE || warn "This build won't be notarized"
else
    [[ "$(git branch --show-current)" == main ]] || fail "Switch to the main branch first"
    [[ -z "$(git status --porcelain)" ]] || fail "Commit or discard your changes first"
    git fetch --quiet origin main
    [[ "$COMMIT" == "$(git rev-parse origin/main)" ]] || fail "main and origin/main are different. Push or pull first."
    [[ -n "$IDENTITY" ]] || fail "No Developer ID Application certificate. See Setup in MAINTAINING.md."
    $CAN_NOTARIZE || fail "Can't sign in to Apple's notary service as '$NOTARY_PROFILE'. See Setup in MAINTAINING.md."

    RELEASES=$(gh release list --repo "$REPO" --limit 100 --json tagName --jq '.[].tagName') || fail "Can't reach GitHub"
    if grep -qxF "$TAG" <<<"$RELEASES"; then fail "$TAG already exists on GitHub, possibly as a draft"; fi

    # Drafts don't count here, since the feed only exists once a release is published.
    PUBLISHED=$(gh release list --repo "$REPO" --limit 1 --exclude-drafts --exclude-pre-releases --json tagName --jq '.[].tagName') \
        || fail "Can't reach GitHub"
    if [[ -n "$PUBLISHED" ]]; then
        LIVE_BUILD=$(curl -fsSL "$FEED_URL" | sed -n 's:.*<sparkle\:version>\([0-9]*\)</sparkle\:version>.*:\1:p' | head -1) \
            || fail "Can't read the current feed at $FEED_URL"
        [[ -n "$LIVE_BUILD" ]] || fail "The current feed has no build number"
        (( BUILD > LIVE_BUILD )) || fail "Build $BUILD isn't newer than the released build $LIVE_BUILD"
    fi
fi

# MARK: Build

mkdir -p "$OUT/feed" "$OUT/dmg"

step "Getting Sparkle"
PROJECT=(-project Solitaire.xcodeproj -scheme Solitaire -clonedSourcePackagesDirPath "$PACKAGES")
xcodebuild -resolvePackageDependencies "${PROJECT[@]}" >"$OUT/packages.log" 2>&1 || fail "See $OUT/packages.log"

SETTINGS=$(xcodebuild "${PROJECT[@]}" -configuration Release -showBuildSettings 2>"$OUT/settings.log") \
    || fail "Can't read the project's settings. See $OUT/settings.log"
APP_KEY=$(sed -n 's/^ *SPARKLE_PUBLIC_KEY = //p' <<<"$SETTINGS" | head -1)
MY_KEY=$("$SPARKLE/generate_keys" --account "$KEY_ACCOUNT" -p) || fail "The update signing key isn't in this Mac's keychain"
[[ "$APP_KEY" == "$MY_KEY" ]] || fail "The signing key in the keychain doesn't match SPARKLE_PUBLIC_KEY in the project"

step "Running tests"
swift test --package-path KlondikeEngine >"$OUT/engine-tests.log" 2>&1 || fail "Tests failed. See $OUT/engine-tests.log"
xcodebuild test "${PROJECT[@]}" -only-testing:SolitaireTests -derivedDataPath "$OUT/TestData" \
    >"$OUT/app-tests.log" 2>&1 || fail "Tests failed. See $OUT/app-tests.log"

step "Building"
if [[ -n "$IDENTITY" ]]; then
    TEAM=$(sed -n 's/.*(\([A-Z0-9]*\))$/\1/p' <<<"$IDENTITY")
    SIGNING=(CODE_SIGN_STYLE=Manual "CODE_SIGN_IDENTITY=$IDENTITY" "DEVELOPMENT_TEAM=$TEAM")
else
    # Without a team, the hardened runtime would refuse to load Sparkle.
    SIGNING=(CODE_SIGN_IDENTITY=- ENABLE_HARDENED_RUNTIME=NO)
fi
xcodebuild archive "${PROJECT[@]}" \
    -configuration Release -destination "generic/platform=macOS" \
    -derivedDataPath "$OUT/DerivedData" -archivePath "$OUT/Solitaire.xcarchive" \
    ARCHS=arm64 "MARKETING_VERSION=$VERSION" "CURRENT_PROJECT_VERSION=$BUILD" "SPARKLE_FEED_URL=$FEED_URL" \
    "${SIGNING[@]}" >"$OUT/build.log" 2>&1 || fail "The build failed. See $OUT/build.log"

if [[ -n "$IDENTITY" ]]; then
    # Exporting also signs the helper tools inside Sparkle, which building doesn't.
    plutil -create xml1 "$OUT/export.plist"
    plutil -insert method -string developer-id "$OUT/export.plist"
    plutil -insert signingStyle -string manual "$OUT/export.plist"
    plutil -insert signingCertificate -string "Developer ID Application" "$OUT/export.plist"
    plutil -insert teamID -string "$TEAM" "$OUT/export.plist"
    xcodebuild -exportArchive -archivePath "$OUT/Solitaire.xcarchive" -exportPath "$OUT/dmg" \
        -exportOptionsPlist "$OUT/export.plist" >"$OUT/export.log" 2>&1 || fail "Export failed. See $OUT/export.log"
    # Exporting leaves reports next to the app that don't belong in the disk image.
    mkdir -p "$OUT/reports"
    find "$OUT/dmg" -mindepth 1 -maxdepth 1 ! -name Solitaire.app -exec mv {} "$OUT/reports/" \;
else
    ditto "$OUT/Solitaire.xcarchive/Products/Applications/Solitaire.app" "$OUT/dmg/Solitaire.app"
fi

step "Checking the app"
APP="$OUT/dmg/Solitaire.app"
info() { plutil -extract "$1" raw "$APP/Contents/Info.plist"; }
codesign --verify --deep --strict "$APP" || fail "The app's signature isn't valid"
[[ "$(info CFBundleShortVersionString)" == "$VERSION" ]] || fail "The app has the wrong version"
[[ "$(info CFBundleVersion)" == "$BUILD" ]] || fail "The app has the wrong build number"
[[ "$(info CFBundleIdentifier)" == "$KEY_ACCOUNT" ]] || fail "The bundle ID changed, which would lose saved games"
[[ "$(info SUFeedURL)" == "$FEED_URL" ]] || fail "The app has the wrong feed address"
[[ "$(info SUPublicEDKey)" == "$MY_KEY" ]] || fail "The app has the wrong update key"
ENTITLEMENTS=$(codesign -d --entitlements - --xml "$APP" 2>/dev/null)
[[ "$ENTITLEMENTS" == *com.apple.security.app-sandbox* ]] || fail "The app isn't sandboxed"
if [[ -n "$IDENTITY" && "$ENTITLEMENTS" == *get-task-allow* ]]; then fail "The app is signed for debugging"; fi

# Crash reports can only be read with the symbols from this exact build.
uuid() { dwarfdump --uuid "$1" | awk '{ print $2 }'; }
APP_UUID=$(uuid "$APP/Contents/MacOS/Solitaire")
[[ -n "$APP_UUID" && "$APP_UUID" == "$(uuid "$OUT/Solitaire.xcarchive/dSYMs/Solitaire.app.dSYM")" ]] \
    || fail "The debug symbols don't match the app"

# MARK: Package

step "Making the disk image"
DMG="$OUT/feed/Solitaire-$VERSION.dmg"
ln -s /Applications "$OUT/dmg/Applications"
hdiutil create -quiet -volname Solitaire -srcfolder "$OUT/dmg" -fs APFS -format ULFO "$DMG"
if [[ -n "$IDENTITY" ]]; then codesign --sign "$IDENTITY" --timestamp "$DMG"; fi

if $CAN_NOTARIZE; then
    step "Notarizing (this can take a few minutes)"
    xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait --output-format json \
        >"$OUT/notary.json" || fail "Couldn't submit to Apple. See $OUT/notary.json"
    if [[ "$(plutil -extract status raw "$OUT/notary.json")" != Accepted ]]; then
        fail "Apple didn't accept it. To see why, run:
  xcrun notarytool log $(plutil -extract id raw "$OUT/notary.json") --keychain-profile $NOTARY_PROFILE"
    fi
    xcrun stapler staple -q "$DMG"
    spctl --assess --type open --context context:primary-signature "$DMG" || fail "Gatekeeper would block the disk image"
    spctl --assess --type execute "$APP" || fail "Gatekeeper would block the app"
fi

# This signs the disk image, so nothing can change it after this point.
step "Making the update feed"
"$SPARKLE/generate_appcast" --account "$KEY_ACCOUNT" \
    --download-url-prefix "https://github.com/$REPO/releases/download/$TAG/" "$OUT/feed" >"$OUT/appcast.log" 2>&1 \
    || fail "See $OUT/appcast.log"
APPCAST="$OUT/feed/appcast.xml"
grep -qF "releases/download/$TAG/Solitaire-$VERSION.dmg" "$APPCAST" || fail "The feed has the wrong download address"
grep -qF "<sparkle:version>$BUILD</sparkle:version>" "$APPCAST" || fail "The feed has the wrong build number"
grep -qF "sparkle:edSignature=" "$APPCAST" || fail "The feed isn't signed"

# MARK: Upload

if $DRY_RUN; then
    step "Dry run finished. Nothing was uploaded to GitHub."
    echo "$DMG"
    echo "$APPCAST"
    exit
fi

step "Saving the debug symbols"
ARCHIVE="$HOME/Library/Developer/Xcode/Archives/$(date +%Y-%m-%d)/Solitaire $VERSION ($BUILD) $(date +%H.%M.%S).xcarchive"
mkdir -p "$(dirname "$ARCHIVE")"
ditto "$OUT/Solitaire.xcarchive" "$ARCHIVE"
echo "$ARCHIVE"

step "Uploading a draft to GitHub"
gh release create "$TAG" "$DMG" "$APPCAST" --repo "$REPO" --draft --target "$COMMIT" \
    --title "Solitaire $VERSION" --notes "What's new in this version:"
step "Done. Nobody can see it until you publish it. Next steps are in MAINTAINING.md."
