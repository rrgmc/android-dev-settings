import Foundation
import Observation

/// Starts and stops keep-screen-on sessions.
///
/// iOS lets an app hold the screen on only while the app is visible. The session keeps its end time
/// while the app is in the background, and holds the screen on again when the app comes back. It is
/// stored, because iOS may end a background app at any time.
@MainActor
@Observable
final class KeepScreenOnModel {
    private(set) var session: KeepScreenOnSession?
    private(set) var selected: KeepScreenOnDuration

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let holdScreenOn: (Bool) -> Void
    @ObservationIgnored private var expiry: Task<Void, Never>?

    private static let sessionKey = "session"
    private static let selectedKey = "selectedDuration"

    init(
        defaults: UserDefaults = .standard,
        now: @escaping () -> Date = Date.init,
        holdScreenOn: @escaping (Bool) -> Void
    ) {
        self.defaults = defaults
        self.now = now
        self.holdScreenOn = holdScreenOn
        selected = defaults.string(forKey: Self.selectedKey).flatMap(KeepScreenOnDuration.init) ?? .min15
        session = defaults.data(forKey: Self.sessionKey)
            .flatMap { try? JSONDecoder().decode(KeepScreenOnSession.self, from: $0) }
        refresh()
    }

    /// Picks a duration. While a session runs, this restarts the countdown with it.
    func select(_ duration: KeepScreenOnDuration) {
        selected = duration
        defaults.set(duration.rawValue, forKey: Self.selectedKey)
        if session != nil { start() }
    }

    /// Starts a session with the selected duration. The countdown starts now.
    func start() {
        setSession(KeepScreenOnSession(duration: selected, startingAt: now()))
    }

    func stop() {
        setSession(nil)
    }

    /// Ends the session if its time is over, and holds the screen on if it is not. Call it whenever
    /// the app becomes active, because timers do not run in the background.
    func refresh() {
        setSession(session.flatMap { $0.hasEnded(at: now()) ? nil : $0 })
    }

    private func setSession(_ new: KeepScreenOnSession?) {
        if session != new { session = new }
        defaults.set(new.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.sessionKey)
        holdScreenOn(new != nil)

        expiry?.cancel()
        expiry = nil
        if let remaining = new?.remaining(at: now()) {
            expiry = Task { [weak self] in
                try? await Task.sleep(for: .seconds(remaining))
                if !Task.isCancelled { self?.refresh() }
            }
        }
    }
}
