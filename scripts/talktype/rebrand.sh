#!/usr/bin/env bash
# Applies TalkType branding on top of a clean VoiceInk checkout.
# Build-time only (CI runs it before `make local`). Never commit the result:
# keeping main identical to upstream is what keeps upstream merges conflict-free.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

export APP_NAME="TalkType"
export BUNDLE_ID="com.architgarg.TalkType"
FEED_URL="https://raw.githubusercontent.com/architgarg/TalkType/main/talktype-appcast.xml"
BRAND_DIR="branding/talktype"
PBXPROJ="VoiceInk.xcodeproj/project.pbxproj"
ICONSET="VoiceInk/Assets.xcassets/AppIcon.appiconset"
MENUBAR_ICON="VoiceInk/Assets.xcassets/menuBarIcon.imageset/menuBarIcon.png"
INFO_PLIST="VoiceInk/Info.plist"

fail() { echo "rebrand: $*" >&2; exit 1; }
# Fails loudly when upstream moves something, instead of shipping a half-branded app.
require() { grep -qF -- "$2" "$1" || fail "expected '$2' in $1. Upstream changed; update $0"; }

# Standalone "VoiceInk" word, but not inside URLs, repo ids or dotted ids (/VoiceInk, .VoiceInk).
WORD='(?<![\w.\/])VoiceInk(?!\w)'

echo "1/6 App name"
require "$PBXPROJ" 'INFOPLIST_KEY_CFBundleDisplayName = VoiceInk;'
# Release config of the main target: rename the product, pin the Swift module name so code still compiles.
perl -0pi -e 's/(PRODUCT_BUNDLE_IDENTIFIER = com\.prakashjoshipax\.VoiceInk;\n(\s*)PRODUCT_NAME = )"\$\(TARGET_NAME\)";/$1$ENV{APP_NAME};\n$2PRODUCT_MODULE_NAME = VoiceInk;/' "$PBXPROJ"
require "$PBXPROJ" "PRODUCT_NAME = $APP_NAME;"
perl -pi -e 's/CFBundleDisplayName = VoiceInk;/CFBundleDisplayName = $ENV{APP_NAME};/; s/"VoiceInk Dev"/"$ENV{APP_NAME} Dev"/g' "$PBXPROJ"
# make local copies the app by its file name.
require Makefile 'Release/VoiceInk.app'
perl -pi -e 's/VoiceInk\.app/$ENV{APP_NAME}.app/g' Makefile

echo "2/6 Bundle identifiers"
# Own bundle id: TalkType gets its own permissions, settings and data folder, separate from VoiceInk.
git grep -lI 'com\.prakashjoshipax\.' -- . ':!.github' ':!branding' ':!scripts/talktype' \
  | xargs perl -pi -e 's/com\.prakashjoshipax\.VoiceInk/$ENV{BUNDLE_ID}/g; s/com\.prakashjoshipax\.voiceink/\L$ENV{BUNDLE_ID}/g'
! git grep -qI 'com\.prakashjoshipax\.VoiceInk' -- "$PBXPROJ" || fail "old bundle id still in $PBXPROJ"

echo "3/6 User-visible text"
# Only inside Swift string literals, so type names and the module stay VoiceInk.
git ls-files 'VoiceInk/*.swift' 'Shared/*.swift' 'VoiceInkRefineXPC/*.swift' | xargs perl -pi -e \
  's/("(?:[^"\\\n]|\\.)*")/my $s = $1; $s =~ s{'"$WORD"'}{$ENV{APP_NAME}}g; $s/ge'
# Catalog keys must change the same way as the literals, or lookups miss.
git ls-files '*.xcstrings' | xargs perl -pi -e "s/$WORD/\$ENV{APP_NAME}/g"
perl -pi -e "s/$WORD/\$ENV{APP_NAME}/g" "$INFO_PLIST"

echo "4/6 Updates"
# Upstream's feed is signed with the key baked into the app, so Sparkle would install VoiceInk over TalkType.
require "$INFO_PLIST" 'beingpax.github.io/VoiceInk/appcast.xml'
/usr/libexec/PlistBuddy -c "Set :SUFeedURL $FEED_URL" "$INFO_PLIST"
/usr/libexec/PlistBuddy -c "Delete :SUEnableAutomaticChecks" "$INFO_PLIST" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :SUEnableAutomaticChecks bool false" "$INFO_PLIST"

echo "5/6 App icon"
for size in 16 32 64 128 256 512 1024; do
  require "$ICONSET/Contents.json" "\"$size-mac.png\""
  sips -z "$size" "$size" "$BRAND_DIR/AppIcon-1024.png" --out "$ICONSET/$size-mac.png" >/dev/null
done

echo "6/6 Menu bar icon"
cp "$BRAND_DIR/menuBarIcon.png" "$MENUBAR_ICON"

echo "Branded as $APP_NAME ($BUNDLE_ID). Do not commit these changes."
