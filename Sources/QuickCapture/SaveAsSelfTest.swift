import AppKit

/// `QuickCapture --selftest-saveas <폴더>` : 캡처 화면 위에 진짜 저장 창을 띄워 앞뒤 순서와 키 입력이 돌아오는지 본다.
/// 화면 전체에 막이 5초쯤 뜨므로 기본 셀프테스트와 따로 둔다.
enum SaveAsSelfTest {
    @MainActor
    static func run(dir: String) async -> Int32 {
        setvbuf(stdout, nil, _IONBF, 0)
        // 어디서 멈추더라도 막이 화면을 가린 채 남지 않게 한다
        DispatchQueue.global().asyncAfter(deadline: .now() + 12) { print("FAIL 저장 창 시험이 끝나지 않음"); _exit(1) }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        var failures: Int32 = 0
        func check(_ name: String, _ ok: Bool) {
            if !ok { failures += 1 }
            print("\(ok ? "PASS" : "FAIL") 저장 창 \(name)")
        }
        func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
        let out = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        guard let screen = NSScreen.screens.first,
              let ctx = CGContext(data: nil, width: 800, height: 500, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { print("FAIL 저장 창 화면 없음"); return 1 }
        ctx.setFillColor(CGColor(red: 0.3, green: 0.5, blue: 0.7, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: 800, height: 500))
        let oc = OverlayController(shots: [ScreenShot(screen: screen, image: ctx.makeImage()!)], shape: .rectangle, previousApp: NSWorkspace.shared.frontmostApplication)
        let pb = NSPasteboard(name: NSPasteboard.Name("QuickCaptureSaveAsTest")), before = OverlayController.lastPicked
        defer { pb.releaseGlobally(); OverlayController.lastPicked = before }
        var closed = false
        (oc.pasteboard, oc.history, oc.showsToast, oc.saveFolder) = (pb, nil, false, out)
        oc.onClose = { closed = true }
        oc.show()
        guard let v = oc.viewsForTesting.first, let win = v.window else { print("FAIL 저장 창 막 없음"); return 1 }
        v.preselect(CGPath(rect: CGRect(x: 200, y: 200, width: 400, height: 300), transform: nil), shape: .rectangle)
        await wait(0.5)
        oc.saveAs(from: v)
        await wait(1.5)
        guard let p = oc.savePanel else { print("FAIL 저장 창이 열리지 않음"); oc.close(); return 1 }
        /// 화면에 보이는 우리 창을 앞에 있는 것부터
        let order = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []).compactMap { $0[kCGWindowNumber as String] as? Int }
        let top = order.firstIndex(of: p.windowNumber), under = order.firstIndex(of: win.windowNumber)
        check("막보다 앞에 보임 (순서 \(top ?? -1) < \(under ?? -1), 레벨 \(p.level.rawValue) > \(win.level.rawValue))", top != nil && under != nil && top! < under!)
        check("키 입력을 저장 창이 받고 막은 받지 않음", p.isKeyWindow && !win.isKeyWindow && !win.canBecomeKey)
        check("저장 폴더에서 열리고 이름이 채워짐 (\(p.nameFieldStringValue))", p.directoryURL.map { SaveFolder.same($0, out) } ?? false && p.nameFieldStringValue.hasPrefix(AppInfo.filePrefix))
        let shot = Process()
        shot.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        shot.arguments = ["-x", out.appendingPathComponent("saveas-panel.png").path]
        try? shot.run(); shot.waitUntilExit()
        p.cancel(nil)
        await wait(0.8)
        check("그만두면 캡처 화면이 다시 키를 받음", !closed && !oc.asking && oc.savePanel == nil && win.isKeyWindow && win.firstResponder === v && win.level == .screenSaver)
        oc.saveAs(from: v)
        await wait(1.5)
        // 저장 단추는 macOS 의 다른 프로세스가 그려 코드로 누를 수 없다. 고른 뒤의 일은 기본 셀프테스트의 편집 묶음이 본다.
        let again = oc.savePanel
        oc.close()
        await wait(0.5)
        check("다른 기능이 캡처 화면을 닫으면 저장 창도 함께 닫힘", closed && again != nil && again?.isVisible == false)
        print(failures == 0 ? "ALL PASS" : "FAILED \(failures)")
        return failures
    }
}
