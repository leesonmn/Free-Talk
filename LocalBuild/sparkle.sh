#!/bin/bash
# Download the upstream SwiftPM artifact into the ignored build directory.
# SHA-256 from https://github.com/sparkle-project/Sparkle/blob/ac2def288cbff5cfc7df3ffef6abdf45b72bcb0a/Package.swift
set -euo pipefail
cd "$(dirname "$0")/.."
version='2.9.6'
digest='8d5fb41d960b43f4a68aa14126bf62b098544ec8d191cdcc73eb14e63a8e7606'
url="https://github.com/sparkle-project/Sparkle/releases/download/$version/Sparkle-for-Swift-Package-Manager.zip"
cache="$PWD/.build/FreeTalkDependencies"
target="$cache/Sparkle-$version"
mkdir -p "$cache"
if [[ ! -x "$target/Sparkle.framework/Sparkle" || ! -f "$target/LICENSE" ||
      ! -f "$target/sha256" || "$(cat "$target/sha256")" != "$digest" ]]; then
    stage="$(mktemp -d "$cache/.sparkle.XXXXXXXX")"
    trap 'rm -rf "$stage"' EXIT
    echo "Fetching Sparkle ${version}..." >&2
    curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
         --retry 3 --connect-timeout 15 --max-time 180 --output "$stage/Sparkle.zip" "$url"
    if [[ "$(shasum -a 256 "$stage/Sparkle.zip" | awk '{print $1}')" != "$digest" ]]; then
        echo "Sparkle $version archive failed SHA-256 verification." >&2
        exit 1
    fi
    ditto -x -k --norsrc --noextattr --noqtn --noacl "$stage/Sparkle.zip" "$stage/unpacked"
    mkdir "$stage/ready"
    mv "$stage/unpacked/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework" "$stage/ready/"
    mv "$stage/unpacked/LICENSE" "$stage/ready/"
    test -x "$stage/ready/Sparkle.framework/Sparkle"
    test -s "$stage/ready/LICENSE"
    printf '%s\n' "$digest" > "$stage/ready/sha256"
    if [[ -e "$target" ]]; then mv "$target" "$stage/old"; fi
    mv "$stage/ready" "$target"
fi
printf '%s\n' "$target"
