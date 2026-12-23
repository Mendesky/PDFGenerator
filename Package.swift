// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "PDFGenerator",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "PDFGenerator",
            targets: ["PDFGenerator", "QuotationHTML", "HandoverDocumentHTML", "PDFToImage", "ReviewMemoHTML"]),
    ],
    dependencies: [
        .package(url: "https://github.com/SwiftPackageIndex/Plot.git", from: "0.14.0"),
        .package(url: "https://github.com/apple/swift-log.git", from: "1.6.2"),
        // swift-markdown — supplementaryNote 富文字 markdown → HTML 渲染用（presentation 歸 PDFGenerator）
        .package(url: "https://github.com/swiftlang/swift-markdown.git", from: "0.6.0"),
        // 純 Swift QR 產生器（無系統相依，Linux 相容）— 訪談紀錄 header QR code 用
        .package(url: "https://github.com/fwcd/swift-qrcode-generator.git", from: "2.0.0")
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "QuotationHTML",
            dependencies: [
                .product(name: "Plot", package: "plot"),
                .product(name: "Markdown", package: "swift-markdown")
            ], resources: [
                .copy("Resources/header/quotation-header-01020314.png"),
                .copy("Resources/footer/quotation-footer-01020314.png"),
                .copy("Resources/header/quotation-header-41171816.png"),
                .copy("Resources/footer/quotation-footer-41171816.png"),
                .copy("Resources/header/quotation-header-47575385.png"),
                .copy("Resources/footer/quotation-footer-47575385.png"),
                .copy("Resources/header/quotation-header-47779732.png"),
                .copy("Resources/footer/quotation-footer-47779732.png"),
                .copy("Resources/header/quotation-header-82576039.png"),
                .copy("Resources/footer/quotation-footer-82576039.png"),
                .copy("Resources/header/quotation-header-88183980.png"),
                .copy("Resources/footer/quotation-footer-88183980.png"),
                .copy("Resources/header/quotation-header-34873876.png"),
                .copy("Resources/footer/quotation-footer-34873876.png")
              ]),
        .target(
            name: "HandoverDocumentHTML",
            dependencies: [
                .product(name: "Plot", package: "plot"),
                .product(name: "QRCodeGenerator", package: "swift-qrcode-generator"),
                .product(name: "Markdown", package: "swift-markdown")
            ],
            resources: [
                .copy("Resources/header_logo.png")
            ]),
        // 報價或調整公費審核單（A4 橫式）。只新增：不依賴、也不改其他範本（2026-12-23）
        .target(
            name: "ReviewMemoHTML",
            dependencies: [
                .product(name: "Plot", package: "plot")
            ]),
        .testTarget(
            name: "PDFGeneratorTests",
            dependencies: ["QuotationHTML", "HandoverDocumentHTML", "PDFGenerator", "ReviewMemoHTML"]
        ),
        .target(
            name: "PDFGenerator",
            dependencies: [
                .product(name: "Plot", package: "plot"),
                .product(name: "Logging", package: "swift-log")
            ],
            resources: [
                .copy("Python/pdf_generator.py")
            ]),
        .target(
            name: "PDFToImage",
            dependencies: [
                .product(name: "Logging", package: "swift-log")
            ],
            resources: [
                .copy("Python/pdf_to_image.py")
            ]),
        .executableTarget(name: "Main",
                          dependencies: [
                            "QuotationHTML",
                            "HandoverDocumentHTML",
                            "PDFGenerator",
                            "PDFToImage"
                          ])
    ]
)
