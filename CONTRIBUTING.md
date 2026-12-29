# Building and releasing Open Apple Models

SwiftPM discovers the product targets in [src](src/) and the test targets in [Tests](Tests/). Keep `Package.swift` at the repository root so clients can use the Git URL directly.

## Development

On Linux or macOS with Swift 6.2+, `bash scripts/check-source.sh` verifies SwiftPM source discovery, parses the Swift files and runs the HTTP parser tests in a temporary package. The full suite needs Apple’s frameworks.

Use macOS 27 or later with Xcode 27. The default tests use the scripted model. Run socket tests serially because they use blocking reads.

```sh
swift build
swift test --no-parallel
OAM_SKIP_LIVE=1 scripts/smoke-test.sh
```

For tests against the device model, enable Apple Intelligence, wait for the model download, then run `OAM_LIVE_TESTS=1 swift test --no-parallel`. See [the protocol extension guide](docs/PROTOCOL.md#11-extending-the-protocol-adding-methods) for new bridge methods.

## Release checklist

1. On a branch, update `BridgeVersion.library` in [BridgeConfiguration.swift](src/OpenAppleModelsBridge/BridgeConfiguration.swift). Keep the JSON-RPC protocol version independent. Update the install examples and site metadata, then write `docs/releases/vX.Y.Z.md` with changes, requirements, verification steps and limitations.
2. On Apple silicon, run `bash scripts/package.sh`. It builds the optimized products, bundles both licenses, extracts the archive and runs the scripted CLI and Python bridge tests. The archive and checksum go to `.build/dist/`. GitHub CI also builds the iOS libraries and runs the Swift suite.
3. Merge the reviewed PR after CI passes. Tag the exact merged commit on `main`. Replace `X.Y.Z` with the library version.

```sh
git switch main
git pull --ff-only
git tag -a vX.Y.Z -m "Open Apple Models vX.Y.Z"
git push origin refs/tags/vX.Y.Z
```

[CI](.github/workflows/ci.yml) verifies the CLI version, checks that the tag belongs to `main`, and publishes the tested archive, SHA-256 file and release notes. Check `gh release view vX.Y.Z`, download both files and verify with `shasum -a 256 -c *.sha256` in a fresh directory. Never move a published tag.
