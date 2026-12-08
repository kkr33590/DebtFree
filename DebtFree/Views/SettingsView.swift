import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    /// Same key that BeamBorder reads.
    @AppStorage("borderBeamEnabled") private var beamEnabled = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Border beam", isOn: $beamEnabled)
                } header: {
                    Text("Effects")
                } footer: {
                    Text("Animated glowing border on the Next up card, result cards and the box you are typing in. Turn it off to save battery.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Theme.brand)
        .presentationDetents([.medium])
    }
}