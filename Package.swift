// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Aside", platforms: [.macOS(.v14)], products: [.executable(name: "Aside", targets: ["Aside"])], targets: [.target(name: "AsideCore"), .executableTarget(name: "Aside", dependencies: ["AsideCore"]), .testTarget(name: "AsideCoreTests", dependencies: ["AsideCore", "Aside"])])
