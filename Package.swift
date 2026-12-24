// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "MorphingAttachmentPicker",
    platforms: [
        .iOS(.v26),
    ],
    products: [
        .library(
            name: "MorphingAttachmentPicker",
            targets: ["MorphingAttachmentPicker"]
        ),
    ],
    targets: [
        .target(
            name: "MorphingAttachmentPicker",
            path: ".",
            exclude: [
                "LICENSE",
                "README.md",
                "MorphingAttachmentPicker.xcodeproj",
                "Sources",
                "assets",
                "demo.mp4",
                "project.yml",
                "skills",
            ],
            sources: ["MorphingAttachmentPicker.swift"]
        ),
    ]
)
