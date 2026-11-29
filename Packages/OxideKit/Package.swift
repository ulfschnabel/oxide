// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "OxideKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "OxideKit", targets: ["OxideKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-protobuf.git", exact: "1.41.0"),
    ],
    targets: [
        .target(
            name: "OxideKit",
            dependencies: ["CZstd", .product(name: "SwiftProtobuf", package: "swift-protobuf")]
        ),
        // zstd's decompressor (BSD): RustDesk hosts compress clipboard text with it.
        .target(
            name: "CZstd",
            exclude: ["README.md", "LICENSE"],
            cSettings: [
                .headerSearchPath("lib"),
                .headerSearchPath("lib/common"),
                .define("ZSTD_DISABLE_ASM"),
                .define("ZSTD_LEGACY_SUPPORT", to: "0"),
                .define("XXH_NAMESPACE", to: "OXIDE_ZSTD_"),
            ]
        ),
        .testTarget(
            name: "OxideKitTests",
            dependencies: ["OxideKit"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
