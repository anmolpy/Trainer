// swift-tools-version: 6.0
import PackageDescription
var targets: [Target] = [.target(name: "TrainerCore"), .testTarget(name: "TrainerCoreTests", dependencies: ["TrainerCore"])]
// The manifest runs on Linux even when cross-compiling. TRAINER_IOS selects the UI target.
import Foundation
let ios = ProcessInfo.processInfo.environment["TRAINER_IOS"] == "1"
if ios { targets.append(.target(name: "Trainer", dependencies: ["TrainerCore"])) }
let package = Package(name: "Trainer", platforms: [.iOS(.v17)], products: ios ? [.library(name: "Trainer", targets: ["Trainer"])] : [.library(name: "Trainer", targets: ["TrainerCore"])], targets: targets)
