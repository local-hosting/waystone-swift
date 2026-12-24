// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Waystone",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .tvOS(.v17),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "WaystoneCore", targets: ["WaystoneCore"]),
        .library(name: "WaystoneContract", targets: ["WaystoneContract"]),
        .library(name: "WaystoneUI", targets: ["WaystoneUI"]),
        .library(name: "WaystoneUIMapbox", targets: ["WaystoneUIMapbox"]),
        .library(name: "Waystone", type: .dynamic, targets: ["Waystone"]),
    ],
    dependencies: [
        .package(url: "https://github.com/mapbox/mapbox-maps-ios.git", exact: "11.26.0"),
        .package(url: "https://github.com/mapbox/turf-swift.git", from: "4.0.0"),
    ],
    targets: [
        // Uber H3 (v4.4.1) as a prebuilt binary so no C source target is compiled —
        // avoids the Xcode 26 explicit-clang-modules failure for SPM C targets.
        // Target name is unique in graphs that also pull SwiftyH3, whose C target is `Ch3`.
        .binaryTarget(
            name: "WaystoneH3FFI",
            path: "Vendor/Ch3.xcframework"
        ),
        .target(
            name: "WaystoneCore",
            dependencies: [
                .target(name: "WaystoneH3FFI", condition: .when(platforms: [.iOS, .macOS])),
                .product(name: "Turf", package: "turf-swift"),
            ]
        ),
        .target(
            name: "WaystoneContract"
        ),
        .target(
            name: "WaystoneUI",
            dependencies: [
                .target(name: "WaystoneContract"),
                .target(name: "WaystoneCore"),
            ]
        ),
        .target(
            name: "WaystoneUIMapbox",
            dependencies: [
                .target(name: "WaystoneContract"),
                .target(name: "WaystoneUI"),
                .product(name: "MapboxMaps", package: "mapbox-maps-ios", condition: .when(platforms: [.iOS, .visionOS])),
            ]
        ),
        .target(
            name: "Waystone",
            dependencies: [
                "WaystoneCore",
                "WaystoneContract",
                "WaystoneUI",
                .target(name: "WaystoneUIMapbox", condition: .when(platforms: [.iOS, .visionOS])),
            ]
        ),
        .testTarget(
            name: "WaystoneCoreTests",
            dependencies: ["WaystoneCore", "WaystoneContract"],
            resources: [.process("Fixtures")]
        ),
        .testTarget(
            name: "WaystoneContractTests",
            dependencies: ["WaystoneContract"]
        ),
        .testTarget(
            name: "WaystoneUITests",
            dependencies: ["WaystoneUI", "WaystoneContract"],
            resources: [.process("Fixtures")]
        ),
        .testTarget(
            name: "WaystoneUIMapboxTests",
            dependencies: [
                "WaystoneContract",
                "WaystoneUI",
                "WaystoneUIMapbox",
                .product(name: "MapboxMaps", package: "mapbox-maps-ios", condition: .when(platforms: [.iOS, .visionOS])),
            ]
        ),
    ]
)
