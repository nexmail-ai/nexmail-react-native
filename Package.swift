// swift-tools-version: 6.0
import PackageDescription

// For apps that use React Native's Swift Package Manager support (0.87 and
// later); with CocoaPods the podspec is used. React Native links this folder into
// the app's build folder, and its own two packages are found from there.
let package = Package(
    name: "NexmailReactNative",
    platforms: [.iOS("15.1")],
    products: [
        .library(name: "NexmailReactNative", targets: ["NexmailReactNative"]),
    ],
    dependencies: [
        .package(url: "https://github.com/nexmail-ai/nexmail-ios.git", from: "0.1.0"),
        .package(name: "ReactNative", path: "../../../../xcframeworks"),
        .package(name: "React-GeneratedCode", path: "../../../ios"),
    ],
    targets: [
        .target(
            name: "NexmailReactNativeBridge",
            dependencies: [.product(name: "NexmailPush", package: "nexmail-ios")],
            path: "ios/Bridge"
        ),
        .target(
            name: "NexmailReactNative",
            dependencies: [
                "NexmailReactNativeBridge",
                .product(name: "ReactHeaders", package: "ReactNative"),
                .product(name: "ReactNativeHeaders", package: "ReactNative"),
                .product(name: "ReactNativeDependenciesHeaders", package: "ReactNative"),
                .product(name: "ReactAppHeaders", package: "React-GeneratedCode"),
            ],
            path: "ios/Module",
            publicHeadersPath: ".",
            cxxSettings: [
                .define("DEBUG", .when(configuration: .debug)),
                .define("NDEBUG", .when(configuration: .release)),
            ],
            linkerSettings: [.linkedFramework("UIKit")]
        ),
    ],
    swiftLanguageModes: [.v5],
    cxxLanguageStandard: .cxx20
)
