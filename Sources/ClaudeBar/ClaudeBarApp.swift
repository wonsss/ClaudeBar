import SwiftUI

@main
struct ClaudeBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            PopoverView(store: appDelegate.store)
        } label: {
            MenuBarLabel(store: appDelegate.store, clock: appDelegate.clock)
        }
        .menuBarExtraStyle(.window)

        Window("ClaudeBar 대시보드", id: "dashboard") {
            DashboardWindowView(store: appDelegate.store)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 780, height: 600)
    }
}

/// Dock 아이콘 없이 메뉴바 전용(accessory)으로 동작시키고, 스캔을 시작한다.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SessionStore()
    let clock = SpinnerClock()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        store.start()
    }
}

/// 메뉴바에 표시되는 라벨 — 점자 스피너 + "처리중/전체".
/// 처리 중이면 스피너가 회전, 없으면 정적 글리프. 단순 Text라 클릭은 정상 동작.
private struct MenuBarLabel: View {
    @ObservedObject var store: SessionStore
    @ObservedObject var clock: SpinnerClock

    var body: some View {
        let processing = store.processingCount
        let glyph = processing > 0 ? clock.frame : "⠿"
        // 단일 Text로 합쳐 상태바 렌더링을 안정화(HStack 2개 Text는 숫자가 안 보이는 경우 있음).
        Text("\(glyph) \(processing)/\(store.openCount)")
    }
}
