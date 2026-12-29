#!/usr/bin/env bash
# Verify what a SwiftPM consumer sees, without loading Apple's frameworks.
set -euo pipefail

swift package resolve --force-resolved-versions
swift package describe --type json | swift -e '
import Foundation
struct Manifest: Decodable {
    struct Target: Decodable { let path: String, sources: [String] }
    let targets: [Target]
}
let package = try JSONDecoder().decode(Manifest.self, from: FileHandle.standardInput.readDataToEndOfFile())
let sources = Set(package.targets.flatMap { target in target.sources.map { file in target.path + "/" + file } })
let expected = Set(try ["src", "Tests"].flatMap { root in
    try FileManager.default.subpathsOfDirectory(atPath: root)
        .filter { file in file.hasSuffix(".swift") }
        .map { file in root + "/" + file }
})
guard !sources.isEmpty, sources == expected else {
    fatalError("SwiftPM source mismatch \(sources.symmetricDifference(expected))")
}
print("Verified \(sources.count) sources in \(package.targets.count) targets.")
'
git ls-files -z 'src/*.swift' 'Tests/*.swift' | xargs -0 swiftc -frontend -parse -swift-version 6 -enable-bare-slash-regex

# Compile the portable HTTP parser and its unmodified tests in isolation.
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
mkdir -p "$fixture/src/OpenAppleModelsServer" "$fixture/Tests/OpenAppleModelsServerTests"
cp src/OpenAppleModelsServer/HTTP/{HTTPHeaders,HTTPRequest,HTTPRequestParser}.swift "$fixture/src/OpenAppleModelsServer/"
cp Tests/OpenAppleModelsServerTests/HTTPParserTests.swift "$fixture/Tests/OpenAppleModelsServerTests/"
cat > "$fixture/Package.swift" <<'SWIFT'
// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "ParserTests", targets: [
    .target(name: "OpenAppleModelsServer"),
    .testTarget(name: "OpenAppleModelsServerTests", dependencies: ["OpenAppleModelsServer"]),
])
SWIFT
swift test --package-path "$fixture"
