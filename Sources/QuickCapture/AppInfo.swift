import Foundation

enum AppInfo {
    /// 앱 스토어판인지(Package.swift 의 STORE)
    #if APPSTORE
    static let isStore = true
    #else
    static let isStore = false
    #endif
    /// 화면에 보이는 앱 이름. 한국어 Mac 에서는 퀵캡처, 그 밖에는 QuickCapture (scripts/make-app.sh 의 InfoPlist.strings).
    static let name = Bundle.main.localizedInfoDictionary?["CFBundleDisplayName"] as? String ?? "QuickCapture"
    /// 저장하는 파일 이름의 앞부분. 언어가 바뀌어도 녹화 목록이 찾을 수 있게 영어로 고정한다.
    static let filePrefix = "QuickCapture "
}
