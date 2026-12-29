#!/usr/bin/env bash
# Run from the repository root on Apple silicon with the macOS 27 SDK.
set -euo pipefail

[[ $(uname -m) == arm64 && $(sw_vers -productVersion | cut -d. -f1) -ge 27 ]] || {
    echo 'Packaging requires Apple silicon and macOS 27 or later.' >&2
    exit 1
}

swift build -c release --disable-automatic-resolution
bin=$(swift build -c release --show-bin-path)
version=$("$bin/oam" --version)
[[ $version =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || {
    echo "Unexpected oam version: $version" >&2
    exit 1
}
if [[ ${GITHUB_REF_TYPE:-} == tag && $GITHUB_REF_NAME != "v$version" ]]; then
    echo "Tag $GITHUB_REF_NAME does not match oam v$version" >&2
    exit 1
fi
notes="docs/releases/v$version.md"
test -s "$notes"
for product in oam libOpenAppleModelsFFI.dylib; do
    lipo "$bin/$product" -verify_arch arm64
done

name="open-apple-models-$version-macos-arm64"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/$name" .build/dist
cp "$bin/oam" "$bin/libOpenAppleModelsFFI.dylib" LICENSE "$stage/$name/"
cp .build/checkouts/swift-argument-parser/LICENSE.txt "$stage/$name/LICENSE-swift-argument-parser.txt"
cp "$notes" "$stage/$name/README.md"
git archive HEAD bindings docs/CLI.md docs/SERVER.md docs/PROTOCOL.md | tar -xf - -C "$stage/$name"
COPYFILE_DISABLE=1 tar -czf ".build/dist/$name.tar.gz" -C "$stage" "$name"
(cd .build/dist && shasum -a 256 "$name.tar.gz" > "$name.tar.gz.sha256")

# Exercise the extracted files, including the executable bit and dylib loading.
mkdir "$stage/check"
tar -xzf ".build/dist/$name.tar.gz" -C "$stage/check"
root="$stage/check/$name"
OAM_SKIP_LIVE=1 OAM_BIN="$root/oam" bash scripts/smoke-test.sh
OAM_LIBRARY="$root/libOpenAppleModelsFFI.dylib" python3 -m unittest discover -s "$root/bindings/python" -v
