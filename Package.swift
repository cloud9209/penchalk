// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PenChalk",
    platforms: [.macOS(.v13)],
    dependencies: [
        // 자동 업데이트.
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0")
    ],
    targets: [
        .executableTarget(
            name: "PenChalk",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            path: "Sources/PenChalk",
            linkerSettings: [
                // 앱 번들 안의 Contents/Frameworks/Sparkle.framework를 찾게 한다.
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])
            ]
        )
    ]
)
