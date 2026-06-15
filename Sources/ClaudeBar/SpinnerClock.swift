import SwiftUI

/// 점자 스피너 프레임 인덱스를 주기적으로 증가시킨다.
/// 메뉴바 라벨만 이 객체를 관찰하므로(대시보드는 store만 관찰) 회전 갱신이
/// 대시보드 리렌더를 유발하지 않는다. 라벨은 단순 Text라 클릭은 정상 동작한다.
@MainActor
final class SpinnerClock: ObservableObject {
    static let frames = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"]

    @Published private(set) var index = 0
    private var timer: Timer?

    init() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.index = (self.index + 1) % SpinnerClock.frames.count
            }
        }
    }

    var frame: String { SpinnerClock.frames[index] }
}
