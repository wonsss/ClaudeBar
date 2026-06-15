import Foundation

/// `NSAppleScript`를 자체 run loop를 가진 전용 백그라운드 스레드에서 실행한다.
///
/// - 메인 스레드를 막지 않아 **권한 프롬프트 대기 중에도 메뉴바 UI가 멈추지 않는다.**
/// - `NSAppleScript`는 Apple Event 응답을 호출 스레드의 run loop로 받으므로,
///   run loop가 도는 전용 스레드가 필요하다(글로벌 큐 스레드는 run loop가 없어 데드락).
final class AppleScriptRunner {
    static let shared = AppleScriptRunner()

    private var loop: CFRunLoop!
    private let ready = DispatchSemaphore(value: 0)

    private init() {
        let thread = Thread { [weak self] in
            self?.loop = CFRunLoopGetCurrent()
            self?.ready.signal()
            // run loop를 영구히 살려두기 위한 더미 소스.
            RunLoop.current.add(NSMachPort(), forMode: .common)
            CFRunLoopRun()
        }
        thread.name = "claudebar.applescript"
        thread.start()
        ready.wait()
    }

    /// 스크립트 스레드에서 동기 실행한다. **호출 스레드(반드시 메인이 아닌 곳)** 는
    /// 완료까지 블록되지만, 실제 Apple Event 왕복은 스크립트 스레드에서 일어난다.
    @discardableResult
    func run(_ source: String) -> String? {
        var out: String?
        let done = DispatchSemaphore(value: 0)
        CFRunLoopPerformBlock(loop, CFRunLoopMode.commonModes.rawValue) {
            defer { done.signal() }
            guard let script = NSAppleScript(source: source) else { return }
            var err: NSDictionary?
            let result = script.executeAndReturnError(&err)
            if let err { NSLog("[ClaudeBar] AppleScript error: %@", err) }
            out = result.stringValue
        }
        CFRunLoopWakeUp(loop)
        if done.wait(timeout: .now() + 8) == .timedOut {
            NSLog("[ClaudeBar] AppleScript timeout")
        }
        return out
    }
}
