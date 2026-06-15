import Foundation

/// "방금 / 3분 전 / 2시간 전" 형태의 한국어 상대 시각 문자열.
enum RelativeTime {
    private static let formatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.unitsStyle = .short
        return f
    }()

    static func string(from date: Date) -> String {
        let seconds = Date().timeIntervalSince(date)
        if seconds < 10 { return "방금" }
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
