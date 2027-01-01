import SwiftUI

struct ContentView: View {
    let model: KeepScreenOnModel

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: isOn) {
                        Label {
                            Text("Keep screen on")
                            TimelineView(.periodic(from: .now, by: 1)) { context in
                                Text(state(at: context.date))
                                    .monospacedDigit()
                            }
                        } icon: {
                            Image(systemName: model.session == nil ? "sun.min" : "sun.max.fill")
                        }
                    }
                } footer: {
                    Text("Holds the screen on, charging or not, while this app is open. iOS does not allow it while another app is in front.")
                }

                Section("Duration") {
                    ForEach(KeepScreenOnDuration.allCases) { duration in
                        Button {
                            model.select(duration)
                        } label: {
                            HStack {
                                Text(duration.label)
                                Spacer()
                                if duration == model.selected {
                                    Image(systemName: "checkmark")
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.tint)
                                }
                            }
                            .contentShape(.rect)
                        }
                        .foregroundStyle(.primary)
                        .accessibilityAddTraits(duration == model.selected ? .isSelected : [])
                    }
                }
            }
            .navigationTitle("Keep Screen On")
        }
    }

    private var isOn: Binding<Bool> {
        Binding(
            get: { model.session != nil },
            set: { on in if on { model.start() } else { model.stop() } }
        )
    }

    private func state(at date: Date) -> LocalizedStringResource {
        guard let session = model.session else { return "Off" }
        guard let remaining = session.remaining(at: date) else { return "On until stopped" }
        return "On, \(formatRemaining(remaining)) left"
    }
}

#Preview {
    ContentView(model: KeepScreenOnModel { _ in })
}
