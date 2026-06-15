import Foundation

/// `~/.claude/sessions/<pid>.json`(살아있는 대화형) + `history.jsonl`에서
/// 시각 보강용 엔트리를 만든다. 표시는 Ghostty 탭이 기준이고, 이 엔트리는
/// 키워드 매칭으로 "마지막 입력 시각"을 붙이는 데만 쓴다.
enum SessionRegistry {
    struct Entry {
        let sessionId: String
        let cwd: String
        let firstPrompt: String
        let lastInputAt: Date?
    }

    private static let dir = URL(fileURLWithPath: NSString(string: "~/.claude/sessions").expandingTildeInPath)

    static func entries() -> [Entry] {
        guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else {
            return []
        }
        let alive = alivePIDs()
        let history = HistoryIndex.shared.index()

        var result: [Entry] = []
        for file in files where file.pathExtension == "json" {
            guard let data = try? Data(contentsOf: file),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let pid = obj["pid"] as? Int,
                  let sid = obj["sessionId"] as? String else { continue }
            guard alive.contains(pid) else { continue }
            if let kind = obj["kind"] as? String, kind != "interactive" { continue }

            let cwd = (obj["cwd"] as? String) ?? ""
            let hist = history[sid]
            let updatedAt = (obj["updatedAt"] as? Double).map(Int64.init)
            let lastMs = hist?.lastTimestamp ?? updatedAt ?? 0
            let lastInputAt = lastMs > 0 ? Date(timeIntervalSince1970: Double(lastMs) / 1000) : nil

            result.append(Entry(
                sessionId: sid,
                cwd: cwd,
                firstPrompt: hist?.firstDisplay ?? "",
                lastInputAt: lastInputAt
            ))
        }
        return result
    }

    private static func alivePIDs() -> Set<Int> {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        proc.arguments = ["-x", "claude"]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = Pipe()
        guard (try? proc.run()) != nil else { return [] }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        proc.waitUntilExit()
        let out = String(data: data, encoding: .utf8) ?? ""
        return Set(out.split(separator: "\n").compactMap { Int($0) })
    }
}
