// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "attribio_sdk",
  platforms: [
    .iOS("12.0"),
  ],
  products: [
    .library(name: "attribio-sdk", targets: ["attribio_sdk"]),
  ],
  dependencies: [
    .package(url: "https://github.com/yektanet/ios_sdk.git", exact: "5.8.0"),
  ],
  targets: [
    .target(
      name: "attribio_sdk",
      dependencies: [
        .product(name: "AttribioSdk", package: "ios_sdk"),
      ],
      cSettings: [
        .headerSearchPath("include/attribio_sdk"),
      ]
    ),
  ]
)
