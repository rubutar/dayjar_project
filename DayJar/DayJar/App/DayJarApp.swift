import SwiftUI

@main
struct DayJarApp: App {
    @StateObject private var store = MomentStore.sample()
    @AppStorage("appearance") private var appearance: Appearance = .system
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .preferredColorScheme(appearance.colorScheme)
                .tint(Theme.accent)
                .onAppear { store.cleanupStalePhotos() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { store.cleanupStalePhotos() }
                }
        }
    }
}

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
