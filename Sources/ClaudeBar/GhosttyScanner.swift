import Foundation
import AppKit

/// Ghostty 탭을 열거(제목·작업디렉터리·상태·탭 위치)하고, 특정 탭으로 점프한다.
/// Apple Event는 전용 run loop 스레드(`AppleScriptRunner`)에서 실행하므로
/// **메인이 아닌 백그라운드 스레드에서** 호출해야 한다.
enum GhosttyScanner {
    struct GTab {
        let windowID: String
        let tabIndex: Int
        let title: String              // 글리프 제거한 제목
        let workingDirectory: String
        let state: Session.State
    }

    /// 글리프로 상태 판별 + 제목 정리. 점자 스피너=처리 중, ✳=대기, 그 외=Claude 탭 아님(nil).
    private static func classify(_ raw: String) -> (Session.State, String)? {
        guard let first = raw.unicodeScalars.first else { return nil }
        let state: Session.State
        switch first.value {
        case 0x2800...0x28FF: state = .processing
        case 0x2733: state = .idle
        default: return nil
        }
        let title = String(raw.unicodeScalars.dropFirst()).trimmingCharacters(in: .whitespaces)
        return (state, title)
    }

    static func enumerateTabs() -> [GTab] {
        let script = """
        tell application "Ghostty"
            set fieldSep to (ASCII character 9)
            set rowSep to linefeed
            set out to ""
            repeat with w in windows
                set wid to id of w
                repeat with theTab in tabs of w
                    set tname to ""
                    try
                        set tname to name of theTab
                    end try
                    set wd to ""
                    try
                        set wd to working directory of (focused terminal of theTab)
                    end try
                    set out to out & wid & fieldSep & (index of theTab) & fieldSep & tname & fieldSep & wd & rowSep
                end repeat
            end repeat
            return out
        end tell
        """
        guard let raw = AppleScriptRunner.shared.run(script) else { return [] }

        var tabs: [GTab] = []
        for line in raw.split(separator: "\n", omittingEmptySubsequences: true) {
            let cols = line.components(separatedBy: "\t")
            guard cols.count >= 4 else { continue }
            guard let (state, title) = classify(cols[2]) else { continue }
            tabs.append(GTab(
                windowID: cols[0],
                tabIndex: Int(cols[1]) ?? 1,
                title: title,
                workingDirectory: cols[3],
                state: state
            ))
        }
        return tabs
    }

    /// windowID/tabIndex로 해당 탭을 선택·포커스하고 Ghostty를 전면화한다.
    ///
    /// **서브프로세스 `osascript`** 로 실행한다. accessory(LSUIElement) 앱은 in-process
    /// AppleScript의 `activate`로 다른 앱을 전면화하지 못하지만, 별도 프로세스인
    /// osascript는 일반 프로세스라 `activate`가 동작한다.
    static func jump(windowID: String, tabIndex: Int) {
        // 방어적 검증: Ghostty windowID는 "tab-group-<hex>" 형태. AppleScript 인젝션을
        // 막기 위해 안전 문자(영숫자·하이픈)만 허용하고, tabIndex는 양수로 제한한다.
        guard windowID.range(of: #"^[A-Za-z0-9-]+$"#, options: .regularExpression) != nil,
              tabIndex > 0 else { return }
        let script = """
        tell application "Ghostty"
            activate
            set w to (first window whose id is "\(windowID)")
            focus (focused terminal of (tab \(tabIndex) of w))
        end tell
        """
        runOsascript(script)
        // Spaces 전환 보강(AppKit).
        DispatchQueue.main.async {
            NSRunningApplication
                .runningApplications(withBundleIdentifier: "com.mitchellh.ghostty")
                .first?
                .activate(options: [.activateAllWindows])
        }
    }

    private static func runOsascript(_ source: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        let inPipe = Pipe()
        proc.standardInput = inPipe
        proc.standardOutput = Pipe()
        proc.standardError = Pipe()
        guard (try? proc.run()) != nil else { return }
        inPipe.fileHandleForWriting.write(Data(source.utf8))
        inPipe.fileHandleForWriting.closeFile()
        proc.waitUntilExit()
    }
}
