import Foundation
import Testing
@testable import KeepScreenOn

@MainActor
struct KeepScreenOnTests {
    /// A model with a clock that the test moves, and a record of what it asked of the screen.
    final class Fixture {
        var now = Date(timeIntervalSinceReferenceDate: 0)
        var screenHeld = false
        let defaults: UserDefaults

        init() {
            let suite = "KeepScreenOnTests-\(UUID().uuidString)"
            defaults = UserDefaults(suiteName: suite)!
            defaults.removePersistentDomain(forName: suite)
        }

        @MainActor func makeModel() -> KeepScreenOnModel {
            KeepScreenOnModel(defaults: defaults, now: { self.now }, holdScreenOn: { self.screenHeld = $0 })
        }
    }

    let fixture = Fixture()

    @Test func offersTheDurationsOfTheAndroidApp() {
        #expect(KeepScreenOnDuration.allCases.map(\.seconds) == [300, 900, 1800, 3600, nil])
    }

    @Test func formatsRemainingTime() {
        #expect(formatRemaining(300) == "5:00")
        #expect(formatRemaining(0.001) == "0:01")
        #expect(formatRemaining(3600) == "1:00:00")
        #expect(formatRemaining(899) == "14:59")
        #expect(formatRemaining(0) == "0:00")
    }

    @Test func remainingTimeIsNeverNegative() {
        let session = KeepScreenOnSession(duration: .min5, startingAt: fixture.now)
        #expect(session.remaining(at: fixture.now + 100) == 200)
        #expect(session.remaining(at: fixture.now + 1000) == 0)
        #expect(KeepScreenOnSession(duration: .indefinite, startingAt: fixture.now).remaining(at: fixture.now) == nil)
    }

    @Test func isOffWith15MinutesSelectedAtFirst() {
        let model = fixture.makeModel()
        #expect(model.session == nil)
        #expect(model.selected == .min15)
        #expect(!fixture.screenHeld)
    }

    @Test func startsAndStops() {
        let model = fixture.makeModel()
        model.start()
        #expect(model.session?.endsAt == fixture.now + 900)
        #expect(fixture.screenHeld)
        model.stop()
        #expect(model.session == nil)
        #expect(!fixture.screenHeld)
    }

    @Test func selectingStartsNothingWhileOff() {
        let model = fixture.makeModel()
        model.select(.hour1)
        #expect(model.session == nil)
        #expect(!fixture.screenHeld)
    }

    @Test func selectingWhileOnRestartsTheCountdown() {
        let model = fixture.makeModel()
        model.start()
        fixture.now += 600
        model.select(.min5)
        #expect(model.session?.endsAt == fixture.now + 300)
        #expect(fixture.screenHeld)
    }

    @Test func endsWhenTheTimeIsOver() {
        let model = fixture.makeModel()
        model.start()
        fixture.now += 899
        model.refresh()
        #expect(fixture.screenHeld)
        fixture.now += 1
        model.refresh()
        #expect(model.session == nil)
        #expect(!fixture.screenHeld)
    }

    @Test func untilStoppedDoesNotEnd() {
        let model = fixture.makeModel()
        model.select(.indefinite)
        model.start()
        fixture.now += 1_000_000
        model.refresh()
        #expect(fixture.screenHeld)
    }

    @Test func aRunningSessionSurvivesARestartOfTheApp() {
        let model = fixture.makeModel()
        model.select(.min30)
        model.start()
        fixture.now += 60
        fixture.screenHeld = false
        let restarted = fixture.makeModel()
        #expect(restarted.session == model.session)
        #expect(restarted.selected == .min30)
        #expect(fixture.screenHeld)
    }

    @Test func aSessionThatEndedMeanwhileDoesNotComeBack() {
        fixture.makeModel().start()
        fixture.now += 900
        fixture.screenHeld = false
        #expect(fixture.makeModel().session == nil)
        #expect(!fixture.screenHeld)
    }
}
