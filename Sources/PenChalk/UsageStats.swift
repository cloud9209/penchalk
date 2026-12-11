import AppKit

/// 익명 사용 통계. 몇 번 켜고 무엇을 썼는지 횟수만 PostHog로 보낸다.
///
/// 보내는 것: 앱 실행, 그리기 모드 시작, 그리기 모드 한 번에 도구별로 그린 개수, 키 입력 표시를 켠 일.
/// 함께 보내는 것: 앱 버전, macOS 버전, 이 맥에서 처음 실행할 때 만든 무작위 ID.
/// 보내지 않는 것: 누른 키의 내용, 화면, 그림, 파일, 계정, IP 주소로 찾은 위치.
/// 배포용 빌드에 PostHog 프로젝트 키(PenChalkPostHogKey)가 있고, 사용자가 메뉴에서 끄지 않았을 때만 보낸다.
final class UsageStats {
    static let shared = UsageStats()

    /// 보낼 수 있는 이벤트 이름. 이 목록 밖의 이름은 보내지 않는다.
    enum Event: String, CaseIterable {
        case appOpened = "app_opened"
        case drawingStarted = "drawing_started"
        case drawingEnded = "drawing_ended"
        case keystrokeDisplayTurnedOn = "keystroke_display_turned_on"
    }

    private static let enabledKey = "sendsUsageStats"
    private static let installIDKey = "usageStatsInstallID"

    private let defaults = UserDefaults.standard
    private let projectKey: String?
    private let endpoint: URL?
    /// 그리기 모드 한 번 동안 도구별로 그린 개수. 그리기 모드를 끌 때 한 번에 보낸다.
    private var shapeCounts: [Tool: Int] = [:]

    /// 메뉴의 "익명 사용 통계 보내기". 기본은 켬.
    var isEnabled: Bool {
        get { defaults.object(forKey: Self.enabledKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Self.enabledKey) }
    }

    /// 이 빌드에 프로젝트 키가 있어 보낼 수 있는지. 개발용 빌드에서는 false다.
    var isAvailable: Bool { projectKey != nil && endpoint != nil }

    private init() {
        let info = Bundle.main.infoDictionary ?? [:]
        let environment = ProcessInfo.processInfo.environment
        // 점검할 때만 환경 변수로 키와 주소를 바꿀 수 있다.
        let key = environment["PENCHALK_STATS_KEY"] ?? info["PenChalkPostHogKey"] as? String
        let host = environment["PENCHALK_STATS_HOST"] ?? info["PenChalkPostHogHost"] as? String ?? "https://us.i.posthog.com"
        projectKey = (key?.isEmpty == false) ? key : nil
        endpoint = URL(string: host)?.appendingPathComponent("i/v0/e/")
    }

    // MARK: 이벤트

    func appOpened() { send(.appOpened) }

    func drawingStarted() {
        shapeCounts = [:]
        send(.drawingStarted)
    }

    func shapeAdded(tool: Tool) {
        shapeCounts[tool, default: 0] += 1
    }

    func drawingEnded() {
        var properties: [String: Any] = ["shapes": shapeCounts.values.reduce(0, +)]
        for tool in Tool.allCases { properties["shapes_\(tool.rawValue)"] = shapeCounts[tool, default: 0] }
        shapeCounts = [:]
        send(.drawingEnded, properties: properties)
    }

    func keystrokeDisplayTurnedOn() { send(.keystrokeDisplayTurnedOn) }

    // MARK: 보내기

    /// PostHog에 보낼 본문. 자체 점검에서 무엇이 나가는지 확인할 때도 쓴다.
    func payload(for event: Event, properties extra: [String: Any] = [:]) -> [String: Any] {
        var properties: [String: Any] = [
            "app_version": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev",
            "os_version": ProcessInfo.processInfo.operatingSystemVersionString,
            // 사람 프로필을 만들지 않고 IP로 위치를 찾지 않게 한다.
            "$process_person_profile": false,
            "$geoip_disable": true,
            "$ip": "",
        ]
        extra.forEach { properties[$0.key] = $0.value }
        return ["api_key": projectKey ?? "", "event": event.rawValue, "distinct_id": installID, "properties": properties]
    }

    private func send(_ event: Event, properties: [String: Any] = [:]) {
        guard isEnabled, isAvailable, let endpoint else { return }
        guard let body = try? JSONSerialization.data(withJSONObject: payload(for: event, properties: properties)) else { return }
        var request = URLRequest(url: endpoint, timeoutInterval: 10)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        // 실패해도 다시 보내지 않고 사용자에게 알리지도 않는다.
        URLSession.shared.dataTask(with: request).resume()
    }

    /// 이 맥에서 처음 쓸 때 만든 무작위 ID. 사람이나 기기를 알아낼 수 있는 정보는 들어 있지 않다.
    private var installID: String {
        if let existing = defaults.string(forKey: Self.installIDKey) { return existing }
        let created = UUID().uuidString.lowercased()
        defaults.set(created, forKey: Self.installIDKey)
        return created
    }
}
