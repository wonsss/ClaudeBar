import Foundation

/// Ghostty 탭(표시·점프 기준)에 history 엔트리의 "마지막 입력 시각"을 보강한다.
///
/// 세션↔탭을 묶는 안정적 키가 없어, 같은 작업 디렉터리 안에서
/// **탭 제목(Claude 요약) ↔ 첫 프롬프트의 키워드 겹침**으로 best-effort 매칭한다.
/// 매칭 실패 시 시각은 nil(표시 생략). 제목·상태·점프는 항상 탭 기준이라 정확하다.
enum Matcher {
    static func merge(tabs: [GhosttyScanner.GTab], entries: [SessionRegistry.Entry]) -> [Session] {
        // 작업 디렉터리별로 엔트리를 모은다.
        var byCwd: [String: [SessionRegistry.Entry]] = [:]
        for e in entries { byCwd[e.cwd, default: []].append(e) }

        // (cwd, tabIndexInTabsArray) → 매칭된 시각
        var matchedTime: [Int: Date?] = [:]

        // cwd 그룹별 그리디 매칭
        let tabsByCwd = Dictionary(grouping: tabs.indices, by: { tabs[$0].workingDirectory })
        for (cwd, tabIdxs) in tabsByCwd {
            let candidates = byCwd[cwd] ?? []
            // (점수, 탭인덱스, 후보인덱스) 전부 계산 후 높은 순으로 그리디 배정
            var scored: [(score: Int, tab: Int, cand: Int)] = []
            for ti in tabIdxs {
                let tabTokens = tokens(tabs[ti].title)
                for (ci, cand) in candidates.enumerated() {
                    let s = overlap(tabTokens, tokens(cand.firstPrompt))
                    if s > 0 { scored.append((s, ti, ci)) }
                }
            }
            scored.sort { $0.score > $1.score }
            var usedTab = Set<Int>(), usedCand = Set<Int>()
            for item in scored {
                if usedTab.contains(item.tab) || usedCand.contains(item.cand) { continue }
                usedTab.insert(item.tab); usedCand.insert(item.cand)
                matchedTime[item.tab] = candidates[item.cand].lastInputAt
            }
        }

        return tabs.indices.map { i in
            let t = tabs[i]
            let project = t.workingDirectory.split(separator: "/").last.map(String.init) ?? t.workingDirectory
            return Session(
                id: "\(t.windowID)#\(t.tabIndex)",
                windowID: t.windowID,
                tabIndex: t.tabIndex,
                title: t.title.isEmpty ? project : t.title,
                project: project,
                workingDirectory: t.workingDirectory,
                state: t.state,
                lastInputAt: matchedTime[i] ?? nil
            )
        }
    }

    /// 2글자 이상 토큰 집합(소문자, 공백·구두점 분리). 한글·영문 모두 처리.
    private static func tokens(_ s: String) -> Set<String> {
        let lowered = s.lowercased()
        let parts = lowered.components(separatedBy: CharacterSet.alphanumerics.inverted)
        return Set(parts.filter { $0.count >= 2 })
    }

    private static func overlap(_ a: Set<String>, _ b: Set<String>) -> Int {
        a.intersection(b).count
    }
}
