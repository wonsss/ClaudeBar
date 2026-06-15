import Foundation
import Combine

/// 주기적으로 Ghostty를 스캔해 세션 상태를 발행한다.
///
/// 스캔(Apple Event)은 `AppleScriptRunner`의 전용 스레드에서 일어난다. 여기서는
/// 백그라운드로 던지고 결과만 메인에서 발행하므로, 권한 프롬프트 대기 중에도
/// 메뉴바 UI가 멈추지 않는다.
@MainActor
final class SessionStore: ObservableObject {
    @Published private(set) var sessions: [Session] = []
    @Published private(set) var processCount: Int = 0
    @Published private(set) var lastScan: Date = .distantPast

    /// 폴링 간격(초). 탭 열거(AppleScript)가 ~2초 걸려 너무 짧으면 백로그가 쌓인다.
    var interval: TimeInterval = 2.5

    private var timer: Timer?
    private var scanning = false

    var processingCount: Int { sessions.filter { $0.state == .processing }.count }
    var openCount: Int { sessions.count }

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        guard !scanning else { return }   // 이전 스캔(프롬프트 대기 등)이 끝날 때까지 중복 방지
        scanning = true
        Task.detached(priority: .utility) { [weak self] in
            let tabs = GhosttyScanner.enumerateTabs()
            let entries = SessionRegistry.entries()
            let merged = Matcher.merge(tabs: tabs, entries: entries)
            await self?.apply(merged)
        }
    }

    private func apply(_ merged: [Session]) {
        sessions = Self.sorted(merged)
        processCount = merged.count
        lastScan = Date()
        scanning = false
    }

    func jump(to session: Session) {
        let windowID = session.windowID
        let tabIndex = session.tabIndex
        Task.detached(priority: .userInitiated) {
            GhosttyScanner.jump(windowID: windowID, tabIndex: tabIndex)
        }
    }

    /// 처리 중 → 대기 순, 그 안에서 마지막 입력이 최근인 순.
    private static func sorted(_ s: [Session]) -> [Session] {
        s.sorted { a, b in
            if a.state != b.state {
                return a.state == .processing
            }
            let ta = a.lastInputAt ?? .distantPast
            let tb = b.lastInputAt ?? .distantPast
            return ta > tb
        }
    }
}
