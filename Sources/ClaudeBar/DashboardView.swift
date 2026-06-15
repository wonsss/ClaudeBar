import SwiftUI

// MARK: - 메뉴바 팝오버 (요약 + 큰 창 열기)

/// 메뉴바 아이콘 클릭 시 뜨는 작은 요약 패널.
struct PopoverView: View {
    @ObservedObject var store: SessionStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                StatBadge(count: store.processingCount, label: "처리 중", color: .green, pulsing: store.processingCount > 0)
                StatBadge(count: store.openCount, label: "열린 세션", color: .secondary, pulsing: false)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            Button {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "dashboard")
            } label: {
                HStack {
                    Image(systemName: "macwindow")
                    Text("대시보드 열기")
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.accentColor.opacity(0.15)))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)

            Divider().padding(.top, 10)

            HStack(spacing: 12) {
                Text("claude 프로세스 \(store.processCount)개")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer()
                Toggle("로그인 시 시작", isOn: Binding(
                    get: { LoginItem.isEnabled },
                    set: { LoginItem.setEnabled($0) }
                ))
                .toggleStyle(.switch)
                .controlSize(.mini)
                .font(.caption2)
                Button("종료") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.plain)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .frame(width: 280)
    }
}

// MARK: - 큰 대시보드 창

/// 별도 창에서 세션을 카드 그리드로 한눈에 보여준다.
struct DashboardWindowView: View {
    @ObservedObject var store: SessionStore

    private let columns = [GridItem(.adaptive(minimum: 240), spacing: 12)]

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if store.sessions.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        let processing = store.sessions.filter { $0.state == .processing }
                        let idle = store.sessions.filter { $0.state == .idle }
                        if !processing.isEmpty {
                            SectionLabel(title: "처리 중", count: processing.count)
                            grid(processing)
                        }
                        if !idle.isEmpty {
                            SectionLabel(title: "대기", count: idle.count)
                            grid(idle)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(minWidth: 560, minHeight: 400)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func grid(_ sessions: [Session]) -> some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
            ForEach(sessions) { session in
                SessionCard(session: session) { store.jump(to: session) }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            StatBadge(count: store.processingCount, label: "처리 중", color: .green, pulsing: store.processingCount > 0)
            StatBadge(count: store.openCount, label: "열린 세션", color: .secondary, pulsing: false)
            Spacer()
            Text("claude 프로세스 \(store.processCount)개")
                .font(.caption)
                .foregroundStyle(.tertiary)
            Button(action: { store.refresh() }) {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.plain)
            .help("새로고침")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "moon.zzz").font(.largeTitle).foregroundStyle(.secondary)
            Text("열린 Claude Code 세션이 없습니다").font(.title3).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 구성 요소

/// 목록 구역 헤더 (처리 중 / 대기).
private struct SectionLabel: View {
    let title: String
    let count: Int

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.primary)
            Text("\(count)")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.08)))
            Spacer()
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
    }
}

/// 헤더의 카운트 배지.
private struct StatBadge: View {
    let count: Int
    let label: String
    let color: Color
    let pulsing: Bool
    @State private var animate = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
                .opacity(pulsing && animate ? 0.35 : 1)
                .animation(pulsing ? .easeInOut(duration: 0.7).repeatForever(autoreverses: true) : .default, value: animate)
            Text("\(count)")
                .font(.system(.title2, design: .rounded).weight(.semibold))
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .onAppear { animate = pulsing }
        .onChange(of: pulsing) { animate = $0 }
    }
}

/// 큰 창의 세션 카드. 클릭하면 해당 터미널로 점프.
private struct SessionCard: View {
    let session: Session
    let onTap: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 10) {
                StatusDot(state: session.state)
                    .padding(.top, 3)
                VStack(alignment: .leading, spacing: 3) {
                    Text(session.title)
                        .font(.body)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Text(session.project)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        if let last = session.lastInputAt {
                            Text("·").font(.caption).foregroundStyle(.tertiary)
                            Label(RelativeTime.string(from: last), systemImage: "clock")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .labelStyle(.titleAndIcon)
                                .help("마지막 입력: \(last.formatted(date: .abbreviated, time: .shortened))")
                        }
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "arrow.up.right.square")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .opacity(hovering ? 1 : 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(hovering ? Color.primary.opacity(0.10) : Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(session.state == .processing ? Color.green.opacity(0.4) : Color.clear, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help("클릭하면 이 세션의 터미널로 이동합니다")
    }
}

private struct StatusDot: View {
    let state: Session.State
    @State private var animate = false

    var body: some View {
        Circle()
            .fill(state == .processing ? Color.green : Color.secondary.opacity(0.5))
            .frame(width: 10, height: 10)
            .scaleEffect(state == .processing && animate ? 1.25 : 1)
            .animation(
                state == .processing ? .easeInOut(duration: 0.6).repeatForever(autoreverses: true) : .default,
                value: animate
            )
            .onAppear { animate = state == .processing }
            .onChange(of: state) { animate = $0 == .processing }
    }
}
