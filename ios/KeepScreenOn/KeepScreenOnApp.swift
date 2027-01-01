import SwiftUI

@main
struct KeepScreenOnApp: App {
    @State private var model = KeepScreenOnModel { UIApplication.shared.isIdleTimerDisabled = $0 }
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.refresh() }
        }
    }
}
