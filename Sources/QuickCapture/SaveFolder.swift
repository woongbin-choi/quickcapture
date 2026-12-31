import AppKit

/// 캡처와 녹화를 파일로 남기는 폴더. 처음 값은 바탕화면(앱 스토어판은 다운로드)이고 설정의 저장 탭에서 바꾼다.
enum SaveFolder {
    static let changed = Notification.Name("QuickCaptureSaveFolderChanged")

    #if APPSTORE
    // 샌드박스에서는 앱 전용 폴더 안의 바로가기가 나와 진짜 자리로 바꾼다
    static var desktop: URL { FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first!.resolvingSymlinksInPath() }
    /// 고르지 않았을 때. 샌드박스 앱은 바탕화면에 바로 쓸 수 없어 다운로드 폴더로 한다.
    static var standard: URL { FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!.resolvingSymlinksInPath() }
    #else
    static var desktop: URL { FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first! }
    static var standard: URL { desktop }
    #endif

    /// 고른 폴더가 없어졌어도 그대로 돌려준다. 바탕화면에 몰래 저장하지 않고 저장하는 쪽에서 알린다.
    static var current: URL { Settings.shared.saveFolder.map { URL(fileURLWithPath: $0, isDirectory: true) } ?? standard }

    static func same(_ a: URL, _ b: URL) -> Bool { a.standardizedFileURL.path == b.standardizedFileURL.path }

    /// 알림과 단추에 쓰는 이름: "바탕화면", "다운로드 폴더". 뒤에 "에 저장" 이 붙는다.
    static func place(_ folder: URL = current) -> String {
        if same(folder, desktop) { return "바탕화면" }
        let name = FileManager.default.displayName(atPath: folder.path)
        return (name.count > 10 ? name.prefix(9).trimmingCharacters(in: .whitespaces) + "…" : name) + " 폴더"
    }

    #if APPSTORE
    private static let bookmarkKey = "saveFolderBookmark"
    private static var opened: URL?

    /// 샌드박스 앱은 고른 폴더를 앱을 끄면 다시 쓸 수 없어, 다음에도 열 수 있는 표를 함께 저장한다.
    static func remember(_ path: String?) {
        let mark = path.flatMap { try? URL(fileURLWithPath: $0, isDirectory: true).bookmarkData(options: .withSecurityScope) }
        UserDefaults.standard.set(mark, forKey: bookmarkKey)
    }

    /// 켤 때 지난번에 고른 폴더를 다시 연다. 뽑혀 있던 드라이브는 꽂을 때 다시 해 본다.
    static func restoreAccess() {
        reopen()
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didMountNotification, object: nil, queue: .main) { _ in reopen() }
    }

    private static func reopen() {
        guard opened == nil, let path = Settings.shared.saveFolder, let mark = UserDefaults.standard.data(forKey: bookmarkKey) else { return }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: mark, options: [.withSecurityScope, .withoutMounting, .withoutUI], bookmarkDataIsStale: &stale),
              url.startAccessingSecurityScopedResource() else { return }
        // 폴더를 옮겼거나 휴지통에 버렸으면 따라가지 않는다. 저장할 때 폴더가 없다고 알린다.
        guard same(url, URL(fileURLWithPath: path)) else { url.stopAccessingSecurityScopedResource(); return }
        opened = url
        if stale { remember(path) }
    }
    #else
    static func remember(_ path: String?) {}
    static func restoreAccess() {}
    #endif

    // 아래 셋은 외장·네트워크 드라이브나 macOS 의 접근 확인에서 멈출 수 있어 화면 스레드 밖에서 부른다.

    static func exists(_ folder: URL) -> Bool {
        var dir: ObjCBool = false
        return FileManager.default.fileExists(atPath: folder.path, isDirectory: &dir) && dir.boolValue
    }

    /// 파일을 하나 만들어 보고 지운다
    static func canWrite(_ folder: URL) -> Bool {
        let probe = folder.appendingPathComponent(".\(AppInfo.filePrefix)\(UUID().uuidString).tmp")
        guard (try? Data().write(to: probe, options: .withoutOverwriting)) != nil else { return false }
        try? FileManager.default.removeItem(at: probe)
        return true
    }

    /// 저장하지 못했을 때 어디를 볼지
    static func failureHint(_ folder: URL) -> String {
        if AppInfo.isStore { return "설정의 저장 탭에서 폴더를 다시 골라 주세요" }
        return exists(folder) ? "시스템 설정 → 파일 및 폴더에서 \(place(folder)) 접근을 확인해 주세요" : "설정의 저장 탭에서 폴더를 확인해 주세요"
    }
}
