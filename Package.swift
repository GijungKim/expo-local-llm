// swift-tools-version: 6.2
import PackageDescription

// Expo's SwiftPM autolinker resolves this dependency relative to the package's
// generated symlink, next to the generated ExpoModulesCoreHeaders package.
let package = Package(
  name: "expo-local-llm",
  platforms: [.iOS("16.4")],
  products: [.library(name: "ExpoLocalLlm", targets: ["ExpoLocalLlm"])],
  dependencies: [.package(path: "../ExpoModulesCoreHeaders")],
  targets: [
    .target(
      name: "ExpoLocalLlm",
      dependencies: [.product(name: "ExpoModulesCoreHeaders", package: "ExpoModulesCoreHeaders")],
      path: "ios",
      exclude: ["ExpoLocalLlm.podspec"]
    )
  ],
  swiftLanguageModes: [.v5]
)
