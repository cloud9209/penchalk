import Foundation

/// 화면 문구. 시스템 언어가 한국어면 한국어로, 아니면 영어로 보여 준다.
enum L10n {
    static let isKorean = Locale.preferredLanguages.first?.hasPrefix("ko") == true

    static func text(_ english: String, _ korean: String) -> String {
        isKorean ? korean : english
    }
}
