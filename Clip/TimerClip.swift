import ActivityKit
import SwiftUI

@main
struct TimerClip: App {
    var body: some Scene {
        WindowGroup { TimerView() }
    }
}

struct TimerView: View {
    typealias Session = Activity<TimerAttributes>
    @State private var session = Session.activities.first
    @State private var tokenSize = Session.pushToStartToken?.count
    @State private var error: String?

    var body: some View {
        VStack(spacing: 24) {
            Label("Live Timer", systemImage: "timer").font(.headline)
            Spacer()
            Text(session?.attributes.title ?? "Тренировка")
                .font(.title.bold())
            if let session {
                Text(timerInterval: session.attributes.start...session.content.state.end)
                    .monospacedDigit()
                    .font(.system(size: 66, weight: .medium))
                Button("Завершить") {
                    Task {
                        await session.end(nil, dismissalPolicy: .immediate)
                        self.session = nil
                        error = nil
                    }
                }
            } else {
                Button("Начать  ·  15 мин") { start(title: "Тренировка", end: Date().addingTimeInterval(900)) }
            }
            if let error { Text(error).foregroundStyle(.red) }
            Spacer()
            GroupBox("ActivityKit") {
                LabeledContent("Live Activity", value: session?.activityState == .active ? "Активна" : "Нет")
                LabeledContent("pushToStartToken", value: tokenSize.map { "Получен, \($0) Б" } ?? "Ожидание")
            }
            .font(.subheadline)
        }
        .padding(24)
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(.mint)
        .preferredColorScheme(.dark)
        .task {
            for await token in Session.pushToStartTokenUpdates {
                tokenSize = token.count
            }
        }
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
            if let url = activity.webpageURL { handle(url) }
        }
        #if DEBUG
        .onAppear {
            let arguments = ProcessInfo.processInfo.arguments
            if let flag = arguments.firstIndex(of: "-testURL"),
               let value = arguments.dropFirst(flag + 1).first,
               let url = URL(string: value) {
                handle(url)
            }
        }
        #endif
    }

    private func handle(_ url: URL) {
        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let value = items.first(where: { $0.name == "seconds" })?.value,
              let seconds = Int(value), (1...28800).contains(seconds) else {
            error = "Укажи длительность от 1 до 28 800 секунд."
            return
        }
        let title = items.first(where: { $0.name == "title" })?.value ?? "Тренировка"
        let now = Date()
        var end = now.addingTimeInterval(Double(seconds))
        if let item = items.first(where: { $0.name == "endsAt" }) {
            guard let raw = item.value, let milliseconds = Int64(raw) else {
                error = "Некорректное время окончания."
                return
            }
            end = Date(timeIntervalSince1970: Double(milliseconds) / 1000)
            guard end > now, end.timeIntervalSince(now) <= Double(seconds) + 1 else {
                error = "Проверь время окончания таймера."
                return
            }
        }
        start(title: String(title.prefix(40)), end: end)
    }

    private func start(title: String, end: Date) {
        if let session, session.content.state.end <= Date() {
            Task { await session.end(nil, dismissalPolicy: .immediate) }
        } else if let session, session.activityState == .active {
            error = "Уже запущен таймер. Сначала заверши его."
            return
        }
        let now = Date()
        guard end > now else { return }
        let state = TimerAttributes.ContentState(end: end)
        do {
            session = try Session.request(
                attributes: TimerAttributes(title: title, start: now),
                content: ActivityContent(state: state, staleDate: state.end)
            )
            error = nil
        } catch {
            self.error = String(describing: error)
        }
    }
}
