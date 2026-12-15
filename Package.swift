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
            url: "https://github.com/Provenance-Emu/Core-FCEUX/releases/download/v0.1.2/libfceux.xcframework.zip",
            checksum: "b5dff0aa2bbe3739e318484cf85bf7d453dd740f7f000e5d1a463965795f858d"
        )
    ]
)
