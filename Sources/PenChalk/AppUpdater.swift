import AppKit
import Sparkle

/// 자동 업데이트(Sparkle). 배포용 빌드에만 업데이트 주소(SUFeedURL)가 들어 있어서 개발용 빌드에서는 꺼져 있다.
final class AppUpdater {
    private let controller: SPUStandardUpdaterController?

    var isAvailable: Bool { controller != nil }

    init() {
        if Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") != nil {
            controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        } else {
            controller = nil
        }
    }

    /// 지금 새 버전이 있는지 확인하고 결과를 창으로 보여 준다.
    @objc func checkForUpdates() {
        controller?.checkForUpdates(nil)
    }
}
