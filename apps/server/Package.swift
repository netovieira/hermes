// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HermesServer",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "HermesServer", targets: ["HermesServer"]),
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "HermesServer",
            path: "Sources/HermesServer",
            cSettings: [
                .headerSearchPath("../../engines/sunshine/src"),
                .headerSearchPath("../../engines/sunshine/build/generated"),
                .headerSearchPath("../../engines/sunshine/third-party/lizardbyte-common/src/include"),
            ],
            linkerSettings: [
                .linkedLibrary("hermes_engine"),
                .librarySearchPath("../../engines/sunshine-build"),
            ]
        ),
    ]
)
