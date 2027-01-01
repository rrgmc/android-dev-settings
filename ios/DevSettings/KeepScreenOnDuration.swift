import Foundation

/// The fixed durations offered, the same as in the Android app.
enum KeepScreenOnDuration: String, CaseIterable, Codable, Identifiable {
    case min5, min15, min30, hour1, indefinite

    var id: Self { self }

    /// Nil for "until stopped".
    var seconds: TimeInterval? {
        switch self {
        case .min5: 5 * 60
        case .min15: 15 * 60
        case .min30: 30 * 60
        case .hour1: 60 * 60
        case .indefinite: nil
        }
    }

    var label: LocalizedStringResource {
        switch self {
        case .min5: "5 min"
        case .min15: "15 min"
        case .min30: "30 min"
        case .hour1: "1 hour"
        case .indefinite: "Until stopped"
        }
    }
}

/// A running keep-screen-on session. `endsAt` is nil when it runs until stopped.
struct KeepScreenOnSession: Codable, Equatable {
    let duration: KeepScreenOnDuration
    let endsAt: Date?

    init(duration: KeepScreenOnDuration, startingAt now: Date) {
        self.duration = duration
        endsAt = duration.seconds.map(now.addingTimeInterval)
    }

    func hasEnded(at now: Date) -> Bool {
        endsAt.map { $0 <= now } ?? false
    }

    /// Never negative. Nil when the session runs until stopped.
    func remaining(at now: Date) -> TimeInterval? {
        endsAt.map { max(0, $0.timeIntervalSince(now)) }
    }
}

/// Formats a remaining time as `h:mm:ss` or `m:ss`, rounded up to the next second.
func formatRemaining(_ interval: TimeInterval) -> String {
    let total = Int(interval.rounded(.up))
    let (hours, minutes, seconds) = (total / 3600, total % 3600 / 60, total % 60)
    return hours > 0
        ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
        : String(format: "%d:%02d", minutes, seconds)
}
