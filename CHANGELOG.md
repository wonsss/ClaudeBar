# Changelog

All notable changes to ClaudeBar are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/).

## [0.1.0] - 2026-06-15

첫 베타 릴리스.

### Added
- 메뉴바에 점자 스피너 + 실시간 `처리중/전체` 세션 카운트.
- 별도 대시보드 창: 처리 중 / 대기 섹션, 세션별 제목·프로젝트·마지막 입력 시각.
- 카드 클릭 시 해당 Ghostty 탭으로 점프.
- 로그인 시 자동 시작 토글(SMAppService).

### Notes
- Ghostty 터미널 전용. Claude Code 세션 레지스트리(`~/.claude/sessions`)·
  `history.jsonl`·Ghostty 탭 타이틀 글리프 등 **비공식 내부 포맷**에 의존한다(README의 "버전 의존성" 참고).
