// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "wellMean",
    // This package uses system-installed SDL2 and SDL2_ttf. Install them with your distro package manager.
    targets: [
        // system library targets that forward to the system SDL2 and SDL2_ttf
        .systemLibrary(
            name: "CSDL2",
            pkgConfig: "sdl2",
            providers: [.apt(["libsdl2-dev"]), .brew(["sdl2"])]
        ),
        .systemLibrary(
            name: "CSDL2_ttf",
            pkgConfig: "SDL2_ttf",
            providers: [.apt(["libsdl2-ttf-dev"]), .brew(["sdl2_ttf"])]
        ),
        .executableTarget(
            name: "MyCLI",
            dependencies: ["CSDL2", "CSDL2_ttf"]
        ),
    ]
)
