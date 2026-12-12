import ActivityKit
import SwiftUI
import WidgetKit

@main
struct TimerWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerAttributes.self) { context in
            HStack {
                Label(context.attributes.title, systemImage: "timer")
                    .font(.headline)
                Spacer()
                countdown(context)
                    .font(.title.bold())
                    .frame(width: 110)
            }
            .padding(22)
            .foregroundStyle(.white)
            .activityBackgroundTint(.black)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.title, systemImage: "timer")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    countdown(context).frame(width: 90)
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(.mint)
            } compactTrailing: {
                countdown(context).frame(width: 58)
            } minimal: {
                Image(systemName: "timer")
            }
        }
    }

    private func countdown(_ context: ActivityViewContext<TimerAttributes>) -> some View {
        Text(timerInterval: context.attributes.start...context.state.end, countsDown: true)
            .monospacedDigit()
            .multilineTextAlignment(.trailing)
            .foregroundStyle(.mint)
    }
}
