// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "Familienwoche", targets: [
    .target(name: "PlanCore", path: "Core"),
    .testTarget(name: "PlanTests", dependencies: ["PlanCore"], path: "Tests")
])
