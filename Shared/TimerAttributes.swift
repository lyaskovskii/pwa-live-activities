import ActivityKit
import Foundation

struct TimerAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let end: Date
    }

    let title: String
    let start: Date
}
