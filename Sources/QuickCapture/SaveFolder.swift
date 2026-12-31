import Foundation

/// 캡처와 녹화를 파일로 남기는 폴더. 처음 값은 바탕화면이고 설정의 저장 탭에서 바꾼다.
enum SaveFolder {
    static let changed = Notification.Name("QuickCaptureSaveFolderChanged")

    static var desktop: URL { FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first! }

    /// 고른 폴더가 없어졌어도 그대로 돌려준다. 바탕화면에 몰래 저장하지 않고 저장하는 쪽에서 알린다.
    static var current: URL { Settings.shared.saveFolder.map { URL(fileURLWithPath: $0, isDirectory: true) } ?? desktop }

    static func same(_ a: URL, _ b: URL) -> Bool { a.standardizedFileURL.path == b.standardizedFileURL.path }

    /// 알림과 단추에 쓰는 이름: "바탕화면", "다운로드 폴더". 뒤에 "에 저장" 이 붙는다.
    static func place(_ folder: URL = current) -> String {
        if same(folder, desktop) { return "바탕화면" }
        let name = FileManager.default.displayName(atPath: folder.path)
        return (name.count > 10 ? name.prefix(9).trimmingCharacters(in: .whitespaces) + "…" : name) + " 폴더"
    }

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
        exists(folder) ? "시스템 설정 → 파일 및 폴더에서 \(place(folder)) 접근을 확인해 주세요" : "설정의 저장 탭에서 폴더를 확인해 주세요"
    }
}
