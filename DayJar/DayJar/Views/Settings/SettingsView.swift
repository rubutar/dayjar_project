import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @AppStorage("dailyNudge") private var dailyNudge = false
    @AppStorage("nudgeTime") private var nudgeTimeInterval: Double = Date().timeIntervalSince1970
    @AppStorage("appearance") private var appearance: Appearance = .system
    @AppStorage("faceIDLock") private var faceIDLock = false

    private var nudgeTime: Binding<Date> {
        Binding(
            get: { Date(timeIntervalSince1970: nudgeTimeInterval) },
            set: { nudgeTimeInterval = $0.timeIntervalSince1970 }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Notifications") {
                    Toggle("Daily nudge", isOn: $dailyNudge)
                    if dailyNudge {
                        DatePicker("Time", selection: nudgeTime, displayedComponents: .hourAndMinute)
                    }
                }

                Section("Appearance") {
                    Picker("Theme", selection: $appearance) {
                        ForEach(Appearance.allCases) { a in
                            Text(a.label).tag(a)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Privacy") {
                    Toggle("Face ID lock", isOn: $faceIDLock)
                }

                Section("Data") {
                    Button("Export all (JSON + media)") {}
                    Button("Delete everything", role: .destructive) {}
                }

                Section {
                    HStack {
                        Text("Version").foregroundStyle(Theme.textMuted(scheme))
                        Spacer()
                        Text("0.1").foregroundStyle(Theme.textMuted(scheme))
                    }
                    Link("Privacy policy", destination: URL(string: "https://dayjar.app/privacy")!)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.base(scheme))
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.accent)
                }
            }
        }
    }
}
