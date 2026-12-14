// swift-tools-version:6.0
import PackageDescription

// Release manifest. Each release's tag points this at that release's archive and
// checksum (on a commit that sits on no branch), so depend on a version tag, not on
// a branch.
let package = Package(
    name: "Core-FCEUX",
    platforms: [.iOS(.v17), .tvOS(.v17), .macOS(.v14), .macCatalyst(.v17), .visionOS(.v1), .watchOS(.v9)],
    products: [.library(name: "libfceux", targets: ["libfceux"])],
    targets: [
        .binaryTarget(
            name: "libfceux",
            url: "https://github.com/Provenance-Emu/Core-FCEUX/releases/download/v0.1.0/libfceux.xcframework.zip",
            checksum: "dc7811a976e32cab7f70e7e3b8a22065aa35f722e2be3801200a6ebf0b206ad4"
        )
    ]
)
