import Foundation

/// `~/.claude/history.jsonl`을 파싱해 sessionId별 첫 프롬프트·마지막 입력 시각을 제공한다.
/// 파일 크기가 그대로면 재파싱하지 않는다(매 스캔 1MB 재파싱 방지).
final class HistoryIndex {
    struct Entry {
        var firstDisplay: String
        var firstTimestamp: Int64
        var lastTimestamp: Int64
    }

    static let shared = HistoryIndex()

    private let url = URL(fileURLWithPath: NSString(string: "~/.claude/history.jsonl").expandingTildeInPath)
    private var cachedSize: UInt64 = .max
    private var cache: [String: Entry] = [:]

    /// sessionId → (첫 프롬프트, 마지막 입력 시각)
    func index() -> [String: Entry] {
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? UInt64) ?? nil ?? 0
        if size == cachedSize { return cache }

        guard let data = try? Data(contentsOf: url),
              let text = String(data: data, encoding: .utf8) else {
            return cache
        }

        var result: [String: Entry] = [:]
        for line in text.split(separator: "\n", omittingEmptySubsequences: true) {
            guard let lineData = line.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
                  let sid = obj["sessionId"] as? String else { continue }
            let ts = Self.parseTimestamp(obj["timestamp"])
            let display = (obj["display"] as? String) ?? ""
            if var e = result[sid] {
                if ts < e.firstTimestamp, !display.isEmpty { e.firstDisplay = display; e.firstTimestamp = ts }
                if ts > e.lastTimestamp { e.lastTimestamp = ts }
                result[sid] = e
            } else {
                result[sid] = Entry(firstDisplay: display, firstTimestamp: ts, lastTimestamp: ts)
            }
        }

        cache = result
        cachedSize = size
        return result
    }

    private static func parseTimestamp(_ value: Any?) -> Int64 {
        if let s = value as? String, let n = Int64(s) { return n }
        if let n = value as? Int64 { return n }
        if let d = value as? Double { return Int64(d) }
        return 0
    }
}
