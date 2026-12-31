// swift-tools-version:5.9
import Foundation
import PackageDescription

// 앱 스토어용(scripts/make-store.sh)은 STORE=1 로 빌드한다. 자체 업데이트·자동 스크롤처럼 스토어 규칙에 맞지 않는 코드가 빠진다.
// STORE=test 는 같은 코드에 자체 테스트만 남긴 것이다.
let store = ProcessInfo.processInfo.environment["STORE"]
let tests = ((try? FileManager.default.contentsOfDirectory(atPath: Context.packageDirectory + "/Sources/QuickCapture")) ?? [])
    .filter { $0.hasSuffix("SelfTest.swift") || $0 == "CaptureBench.swift" }

let package = Package(
    name: "QuickCapture",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "QuickCapture",
            path: "Sources/QuickCapture",
            exclude: store == nil || store == "test" ? [] : tests,
            swiftSettings: store == nil ? [] : [.define("APPSTORE")] + (store == "test" ? [.define("STORETEST")] : []),
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ScreenCaptureKit"),
            ]
        )
    ]
)
