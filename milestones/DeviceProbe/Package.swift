// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "DeviceProbe", platforms: [.iOS(.v17)], products: [.library(name: "DeviceProbe", targets: ["DeviceProbe"])], targets: [.target(name: "DeviceProbe")])
