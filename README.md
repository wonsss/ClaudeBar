# ClaudeBar

맥 메뉴바에서 **[Ghostty](https://ghostty.org) 터미널의 [Claude Code](https://claude.com/claude-code) 세션**을 실시간 모니터링하는 상태바 앱.

- **메뉴바**: 점자 스피너 + `처리중/전체` 실시간 카운트 (예: `⠋ 2/19`)
- **대시보드 창**: 처리 중 / 대기 섹션, 세션별 제목 · 프로젝트 · 마지막 입력 시각("12분 전")
- **카드 클릭 → 해당 Ghostty 탭으로 점프**
- 로그인 시 자동 시작 토글

> 🧪 **베타 (v0.1.0)** · ⚠️ **Ghostty 전용** — iTerm2·Terminal.app·kitty·WezTerm 등 다른 터미널은 지원하지 않는다(아래 "동작 원리" 참고).

<!-- ![ClaudeBar](docs/screenshot.png) -->

## 요구사항

- **macOS 13(Ventura) 이상**
- **[Ghostty](https://ghostty.org)** 터미널
- **[Claude Code](https://claude.com/claude-code)** (Ghostty 탭에서 실행 중인 세션)

## 설치

### DMG (권장)
[Releases](https://github.com/wonsss/ClaudeBar/releases)에서 최신 `ClaudeBar-x.y.z.dmg`를 받아 `ClaudeBar.app`을 `Applications`로 드래그.

서명·노타라이즈되어 있어 Gatekeeper 경고 없이 실행된다. 혹시 막히면 우클릭 → 열기, 또는:
```bash
xattr -dr com.apple.quarantine /Applications/ClaudeBar.app
```

### 소스 빌드
```bash
git clone https://github.com/wonsss/ClaudeBar.git
cd ClaudeBar
./build.sh          # 빌드 + 서명 + /Applications 설치
```

## 권한

최초 실행 시 **"ClaudeBar이(가) Ghostty 제어"** 자동화 권한 프롬프트 → **허용**.
거부했다면 `시스템 설정 > 개인정보 보호 및 보안 > 자동화 > ClaudeBar → Ghostty` 체크.
권한 꼬임 시 리셋: `tccutil reset AppleEvents io.github.wonsss.claudebar`

> 화면 녹화 권한은 **불필요**하다. 탭 제목·작업 디렉터리만 읽고 터미널 내용/스크롤백은 읽지 않으며(Ghostty가 노출 안 함), 네트워크 전송도 없다.

## 동작 원리

| 항목 | 출처 |
|------|------|
| 세션 목록 · 제목 · 상태 · 탭 위치(점프용) | **Ghostty 탭**(AppleScript). 제목 = Claude가 만든 요약 |
| 처리 중 / 대기 판별 | 탭 타이틀 글리프 — 점자 스피너 `⠋⠙⠹…`(U+2800–U+28FF) = **처리 중**, `✳`(U+2733) = **대기** |
| 마지막 입력 시각 | `~/.claude/history.jsonl` (sessionId별 마지막 입력) |
| 살아있는 세션 보강 | `~/.claude/sessions/<pid>.json` + `pgrep -x claude` |

- **점프**: 탭의 windowID/tabIndex로 `focus` + AppKit `NSRunningApplication.activate`(accessory 앱이 다른 앱을 전면화하는 신뢰 경로).
- **시각 매칭**: 세션↔탭을 묶는 안정적 키가 없어, 탭 제목 ↔ history 첫 프롬프트의 **키워드 겹침**으로 best-effort 매칭한다(매칭 실패 시 시각 생략).
- Apple Event 열거는 자체 run loop를 가진 전용 백그라운드 스레드에서 실행해 메뉴바 UI를 막지 않는다.

## ⚠️ 버전 의존성 (중요)

ClaudeBar는 Claude Code와 Ghostty의 **비공식·문서화되지 않은 내부 동작**에 의존한다:

- **Claude Code**: `~/.claude/sessions/<pid>.json`·`~/.claude/history.jsonl`의 파일 포맷, 그리고 탭 타이틀에 써넣는 상태 글리프(점자 스피너 / `✳`).
- **Ghostty**: AppleScript 사전(`window`/`tab`/`terminal`, `focus` 명령), `tab-group-…` windowID.

이들은 공개 API가 아니므로 **두 앱이 업데이트되면 포맷·글리프가 바뀌어 동작이 깨질 수 있다.**

> **검증 기준 버전**: Claude Code **2.1.x**, Ghostty (2026-06 기준 최신).
> 업그레이드 후 목록이 비거나 점프가 안 되면 ClaudeBar 업데이트가 필요할 수 있다(이슈로 알려주세요).

## 보안

| 항목 | 상태 |
|------|------|
| 네트워크 전송 | 없음 — 네트워크 코드 0줄. 모든 데이터 로컬 메모리에만 |
| 파일 쓰기 | 없음 — osascript stdin 외 디스크 쓰기 0 |
| 권한 | 자동화(→Ghostty) **하나만**. 화면 녹화·손쉬운 사용·전체 디스크 **요청 안 함** |
| 서브프로세스 | `/usr/bin/pgrep`·`/usr/bin/osascript` 절대경로·고정 인자 |
| AppleScript 인젝션 | windowID `^[A-Za-z0-9-]+$` 검증 + tabIndex 양의 정수만 보간 |
| 코드 서명 | Developer ID 서명 + 노타라이즈 (Release DMG) |

**유의점:** `history.jsonl`의 프롬프트 텍스트를 읽어 대시보드에 표시한다(본인 데이터·로컬 전용, 외부 전송 없음). 화면 공유/녹화 중엔 노출될 수 있다.

## 한계

- **Ghostty 전용** — 다른 터미널은 빈 목록.
- 시각은 best-effort 매칭 — 같은 프로젝트에 같은 상태 세션이 여럿이면 형제 세션과 시각이 뒤바뀔 수 있다.

## 구조

| 파일 | 역할 |
|------|------|
| `Session.swift` | 세션 모델 |
| `GhosttyScanner.swift` | 탭 열거(제목·상태·작업디렉터리·windowID) + 점프 |
| `SessionRegistry.swift` · `HistoryIndex.swift` | `~/.claude` 레지스트리·history 읽기(시각 보강) |
| `Matcher.swift` | 탭 ↔ history 키워드 매칭으로 시각 부착 |
| `AppleScriptRunner.swift` | 전용 run loop 스레드에서 NSAppleScript 실행 |
| `SpinnerClock.swift` · `RelativeTime.swift` | 메뉴바 스피너 · 상대 시각 |
| `SessionStore.swift` | 폴링 + `@Published` 발행 |
| `DashboardView.swift` | 팝오버 + 대시보드 창 UI |
| `LoginItem.swift` · `ClaudeBarApp.swift` | 로그인 항목 · 앱 진입점 |

## 개발

```bash
swift build           # 디버그 빌드
./build.sh            # 릴리스 빌드 + 서명 + 설치
./notarize.sh --store-credentials   # 노타라이즈 자격증명 1회 등록(TTY)
./create-dmg.sh       # 노타라이즈된 DMG 생성
```
태그 푸시(`git tag v0.1.0 && git push origin v0.1.0`) 시 `.github/workflows/release.yml`이 서명·노타라이즈·DMG·Release를 자동 생성한다(GitHub Secrets 설정 필요 — 워크플로 주석 참고).

## 라이선스

MIT © 2026 Wonseok Jang
