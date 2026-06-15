import Foundation

/// 한 개의 Claude Code 세션 = Ghostty 탭 하나.
/// 제목·상태·탭 위치는 Ghostty에서(정확), 마지막 입력 시각은 history 매칭으로 보강(근사).
struct Session: Identifiable, Equatable {
    enum State {
        case processing   // 점자 스피너 글리프(⠋⠙⠹…)
        case idle         // ✳ 글리프

        var label: String {
            switch self {
            case .processing: return "처리 중"
            case .idle: return "대기"
            }
        }
    }

    let id: String                 // windowID#tabIndex (안정적 고유 키)
    let windowID: String
    let tabIndex: Int
    let title: String              // Ghostty 탭 제목(Claude 생성 요약)
    let project: String
    let workingDirectory: String
    let state: State
    let lastInputAt: Date?         // 매칭된 history 세션의 마지막 입력 시각(없으면 nil)
}
