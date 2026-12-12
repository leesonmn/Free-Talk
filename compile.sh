#!/bin/bash
# Usage: ./compile.sh [build | test] [SwiftPM arguments...]
set -euo pipefail
cd "$(dirname "$0")"
if [[ $# -eq 0 ]]; then set -- build; fi
frameworks="$(bash LocalBuild/sparkle.sh)"
maps=()
if [[ "$1" == build ]]; then
    maps=(-Xswiftc -file-prefix-map -Xswiftc "$PWD=FreeTalk" -Xswiftc -debug-prefix-map -Xswiftc "$PWD=FreeTalk")
fi
exec swift "$@" ${maps[@]+"${maps[@]}"} -j "${FREE_TALK_JOBS:-10}" \
    -Xswiftc -F -Xswiftc "$frameworks" \
    -Xlinker -F -Xlinker "$frameworks" \
    -Xlinker -rpath -Xlinker '@executable_path/../Frameworks' \
    -Xlinker -rpath -Xlinker "$frameworks" -Xswiftc -gnone
