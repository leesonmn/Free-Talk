#!/bin/zsh
# Package the local public build. Run ./compile.sh build first.
set -euo pipefail
umask 022
export PATH="/usr/bin:/bin:/usr/sbin:/sbin"
ROOT="${0:A:h}"
APP_NAME='Free Talk'
BUNDLE_ID="${FREE_TALK_BUNDLE_ID:-org.freetalk.remote.macos}"
VERSION='2.0.21-free.2'
[[ "$BUNDLE_ID" =~ '^[a-zA-Z0-9-]+([.][a-zA-Z0-9-]+)+$' ]] || { print -u2 "Invalid FREE_TALK_BUNDLE_ID"; exit 2; }
(( $# <= 1 )) || { print -u2 "Usage: $0 [destination-dir | output.app]"; exit 2; }
DEST="${1:-$ROOT/.build/$APP_NAME.app}"
[[ "$DEST" == *.app ]] || DEST="$DEST/$APP_NAME.app"
DEST="${DEST:a}"
DEPS="$(bash "$ROOT/LocalBuild/sparkle.sh")"
BIN="$ROOT/.build/debug"
if [[ ! -x "$BIN/RemoteMic" ]]; then BIN="$ROOT/.build/out/Products/Debug"; fi
for file in "$BIN/RemoteMic" "$BIN/SayAllMCP" "$DEPS/Sparkle.framework/Sparkle"; do
    [[ -x "$file" ]] || { print -u2 "Missing build dependency: $file"; exit 1; }
    lipo -verify_arch arm64 "$file"
done
if [[ -L "$DEST" || ( -e "$DEST" && "$(plutil -extract CFBundleIdentifier raw -o - "$DEST/Contents/Info.plist" 2>/dev/null || true)" != "$BUNDLE_ID" ) ]]; then
    print -u2 "Refusing to replace a different app or symlink: $DEST"
    exit 1
fi
mkdir -p "${DEST:h}"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/FreeTalk.XXXXXXXX")"
function remove_staging_directory {
    if [[ -d "$STAGE/Previous.app" && ! -e "$DEST" ]]; then
        mv "$STAGE/Previous.app" "$DEST" || { print -u2 "Previous app retained at $STAGE/Previous.app"; return 1; }
    fi
    rm -rf "$STAGE"
}
trap remove_staging_directory EXIT
APP="$STAGE/$APP_NAME.app"
CONTENTS="$APP/Contents"
RES="$CONTENTS/Resources"
SPARKLE="$CONTENTS/Frameworks/Sparkle.framework"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Helpers" "$RES/Onboarding" "$SPARKLE/Versions/B/Resources"

# Only copy the linked framework binary and its bundle metadata. The local
# edition ships no updater app, installer, download service or appcast feed.
if [[ "$(lipo -archs "$DEPS/Sparkle.framework/Sparkle")" == arm64 ]]; then
    install -m 0755 "$DEPS/Sparkle.framework/Sparkle" "$SPARKLE/Versions/B/Sparkle"
else
    lipo "$DEPS/Sparkle.framework/Sparkle" -thin arm64 -output "$SPARKLE/Versions/B/Sparkle"
fi
install -m 0644 "$DEPS/Sparkle.framework/Resources/Info.plist" "$SPARKLE/Versions/B/Resources/Info.plist"
install -m 0644 "$DEPS/LICENSE" "$RES/Sparkle-LICENSE.txt"
ln -s B "$SPARKLE/Versions/Current"
ln -s Versions/Current/Sparkle "$SPARKLE/Sparkle"
ln -s Versions/Current/Resources "$SPARKLE/Resources"

# Do not ship a dependency on the build tree or a particular Xcode installation.
function list_runpaths {
    otool -arch arm64 -l "$1" | awk '/cmd LC_RPATH$/ {getline; getline; sub(/^ *path /,""); sub(/ \(offset [0-9]+\)$/,""); print}'
}
function install_executable {
    local source_binary="$1" binary="$2" runpath
    local -a edits
    local have_frameworks=0
    install -m 0755 "$source_binary" "$binary"
    while IFS= read -r runpath; do
        case "$runpath" in
            '@executable_path/../Frameworks') have_frameworks=1 ;;
            /usr/lib/swift|/System/Library/*) ;;
            /*) edits+=(-delete_rpath "$runpath") ;;
        esac
    done < <(list_runpaths "$binary")
    if (( !have_frameworks )); then edits+=(-add_rpath '@executable_path/../Frameworks'); fi
    if (( ${#edits} )); then install_name_tool "${edits[@]}" "$binary"; fi
    list_runpaths "$binary" | grep -Fxq '@executable_path/../Frameworks'
    if list_runpaths "$binary" | grep -E '^/' | grep -Ev '^(/usr/lib/swift$|/System/Library/)'; then
        print -u2 "Unexpected absolute runpath in $binary"
        exit 1
    fi
}
install_executable "$BIN/RemoteMic" "$CONTENTS/MacOS/RemoteMic"
install_executable "$BIN/SayAllMCP" "$CONTENTS/Helpers/SayAllMCP"

# Allow-list the upstream resources. The original proprietary app icon
# and alternate artwork are deliberately excluded.
for item in "$ROOT"/Resources/{Fonts,RC001-remote-photo.png,RC003-remote-photo.png} \
            "$ROOT"/Resources/{StatusIcon*Template*.png,*.lproj}; do
    ditto --norsrc --noextattr --noqtn --noacl "$item" "$RES/${item:t}"
done
for item in "$ROOT"/Resources/Onboarding/{doubao,feishu,system,vokie,weixin}-*.png(N); do
    install -m 0644 "$item" "$RES/Onboarding/${item:t}"
done
for document in README TECHNICAL TROUBLESHOOTING COPYRIGHT LICENSE LOGO-LICENSE THIRD_PARTY_NOTICES; do
    install -m 0644 "$ROOT/$document.md" "$RES/$document.md"
done
install -m 0644 "$ROOT/Resources/首次安装说明.md" "$RES/FirstInstallGuide.md"
bash "$ROOT/LocalBuild/icon.sh" "$ROOT/LocalBuild/FreeTalk.png" "$RES/FreeTalk.icns"

PLIST="$CONTENTS/Info.plist"
install -m 0644 "$ROOT/Resources/Info.plist" "$PLIST"
for key in CFBundleURLTypes CFBundleDocumentTypes UTExportedTypeDeclarations \
           SUFeedURL SUPublicEDKey SUScheduledCheckInterval HardwareAnnouncementURL; do
    if plutil -extract "$key" xml1 -o - "$PLIST" >/dev/null 2>&1; then
        plutil -remove "$key" "$PLIST"
    fi
done
plutil -replace CFBundleIdentifier -string "$BUNDLE_ID" "$PLIST"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$PLIST"
plutil -replace CFBundleVersion -string "550.5" "$PLIST"
plutil -replace LSMinimumSystemVersion -string '26.0' "$PLIST"
plutil -replace CFBundleIconFile -string FreeTalk "$PLIST"
plutil -replace SUEnableAutomaticChecks -bool false "$PLIST"
plutil -insert SayAllBuildChannel -string public "$PLIST"
for key in AIIncluded CombinationActionsIncluded ButtonProfilesIncluded ButtonProfilesTestAccess \
           PrivateArtifactsIncluded SiriRemoteIncluded ChromecastIncluded; do
    plutil -insert "SayAll$key" -bool false "$PLIST"
done
for info in "$PLIST" "$RES"/*.lproj/InfoPlist.strings; do
    [[ "$info" == "$PLIST" ]] || plutil -convert binary1 "$info"
    plutil -replace CFBundleName -string "$APP_NAME" "$info"
    plutil -replace CFBundleDisplayName -string "$APP_NAME" "$info"
    plutil -lint "$info" >/dev/null
done
plutil -lint "$RES"/*.lproj/Localizable.strings >/dev/null
# Ad-hoc identity for this local edition only. Never reuse the original bundle ID.
xattr -cr "$APP"
codesign --force --sign - --timestamp=none "$SPARKLE"
codesign --force --sign - --timestamp=none --identifier "$BUNDLE_ID.MCP" "$CONTENTS/Helpers/SayAllMCP"
codesign --force --sign - --timestamp=none \
    --requirements "=designated => identifier \"$BUNDLE_ID\"" \
    --entitlements "$ROOT/LocalBuild/app.entitlements" "$APP" || { xattr -lr "$APP" > "$ROOT/.build/failed-attributes.txt"; exit 1; }
codesign --verify --deep --strict "$APP"
if [[ -d "$DEST" ]]; then mv "$DEST" "$STAGE/Previous.app"; fi
mv "$APP" "$DEST"
print -r -- "$DEST"
