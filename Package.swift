// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
	name: "pyan-testing",
	platforms: [
		.iOS(.v18),
		.macOS(.v15),
		.macCatalyst(.v18),
		.tvOS(.v18),
		.watchOS(.v11),
		.visionOS(.v2)
	],
	products: [
		.library(
			name: "PyanMocking",
			targets: ["PyanMocking"]
		),
		.library(
			name: "PyanTesting",
			targets: ["PyanTesting"]
		)
	],
	targets: [
		.target(
			name: "PyanTesting",
			dependencies: ["PyanMocking"]
		),
		.target(
			name: "PyanMocking",
			dependencies: []
		),
		.testTarget(
			name: "PyanTestingTests",
			dependencies: ["PyanTesting"]
		)
	]
)
