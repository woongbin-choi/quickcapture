#if APPSTORE
import AppKit

/// `QuickCapture --selftest-sandbox` : 앱 스토어판(scripts/make-store.sh test)이 샌드박스 안에서 파일을 저장하는지 진짜 폴더로 확인한다.
enum StoreSelfTest {
    static func run() -> Int32 {
        var failures: Int32 = 0
        func report(_ ok: Bool, _ name: String) {
            if !ok { failures += 1 }
            print("\(ok ? "PASS" : "FAIL") 샌드박스 \(name)")
        }
        let fm = FileManager.default
        let home = String(cString: getpwuid(getuid()).pointee.pw_dir)
        report(NSHomeDirectory() != home, "안에서 돌고 있음")
        report(!SaveFolder.canWrite(URL(fileURLWithPath: home + "/Desktop")), "고르지 않은 바탕화면에는 쓸 수 없음")
        let folder = SaveFolder.standard
        report(folder.path == home + "/Downloads" && SaveFolder.place(folder) == "다운로드 폴더", "처음 폴더는 진짜 다운로드 폴더: \(folder.path)")
        report(SaveFolder.desktop.path == home + "/Desktop", "바탕화면을 진짜 자리로 알아봄")

        let ctx = CGContext(data: nil, width: 40, height: 30, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        // 다른 파일과 섞이지 않게 하위 폴더에서 하고 끝나면 휴지통이 아니라 바로 지운다
        let dir = folder.appendingPathComponent("QuickCapture-test-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: dir) }
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: false)
            let url = try CaptureFile.save(ctx.makeImage()!, pointScale: 1, in: dir)
            report(NSImage(contentsOf: url) != nil, "캡처를 다운로드 폴더에 저장하고 다시 읽음")
            report((try? RecordedClips.list(in: folder)) != nil, "녹화 목록이 다운로드 폴더를 읽음")
            let mark = try dir.bookmarkData(options: .withSecurityScope)
            var stale = false
            let back = try URL(resolvingBookmarkData: mark, options: [.withSecurityScope, .withoutUI], bookmarkDataIsStale: &stale)
            report(SaveFolder.same(back, dir) && back.startAccessingSecurityScopedResource(), "고른 폴더를 다시 열 표를 만들고 읽음")
            back.stopAccessingSecurityScopedResource()
        } catch {
            report(false, "저장: \(error.localizedDescription)")
        }
        return failures
    }
}
#endif
