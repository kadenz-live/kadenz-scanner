// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "kadenz_chip_reader",
  platforms: [
    .iOS("15.0")
  ],
  products: [
    .library(name: "kadenz-chip-reader", targets: ["kadenz_chip_reader"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "kadenz_chip_reader",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ]
    )
  ]
)
