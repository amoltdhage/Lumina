import SwiftUI

@main
struct LuminaApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            LuminaRootView()
                .environmentObject(appState)
                .environmentObject(appState.store)
                .preferredColorScheme(appState.appearance.colorScheme)
                .tint(.axonBlue)
        }

        #if os(visionOS)
        ImmersiveSpace(id: "GraphVolume") {
            GraphVolume()
                .environmentObject(appState)
                .environmentObject(appState.store)
        }
        .immersionStyle(selection: .constant(.mixed), in: .mixed)
        #endif
    }
}

struct LuminaRootView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("lumina.hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            GraphCanvas()
                .tabItem {
                    Label(LuminaTab.nexus.rawValue, systemImage: LuminaTab.nexus.icon)
                }
                .tag(LuminaTab.nexus)

            ChatView()
                .tabItem {
                    Label(LuminaTab.chat.rawValue, systemImage: LuminaTab.chat.icon)
                }
                .tag(LuminaTab.chat)

            CaptureView()
                .tabItem {
                    Label(LuminaTab.capture.rawValue, systemImage: LuminaTab.capture.icon)
                }
                .tag(LuminaTab.capture)

            TemporalLobeView()
                .tabItem {
                    Label(LuminaTab.temporal.rawValue, systemImage: LuminaTab.temporal.icon)
                }
                .tag(LuminaTab.temporal)

            SyncView()
                .tabItem {
                    Label(LuminaTab.sync.rawValue, systemImage: LuminaTab.sync.icon)
                }
                .tag(LuminaTab.sync)
        }
        .background(Color.voidCanvas)
        .sheet(isPresented: $appState.showSearchSheet) {
            SearchView()
                .environmentObject(appState)
                .environmentObject(appState.store)
        }
        .sheet(isPresented: $appState.showSettingsSheet) {
            LuminaSettingsSheet()
                .environmentObject(appState)
                .environmentObject(appState.store)
        }
        .fullScreenCover(isPresented: Binding(
            get: { !hasCompletedOnboarding },
            set: { if !$0 { hasCompletedOnboarding = true } }
        )) {
            OnboardingView {
                hasCompletedOnboarding = true
            }
        }
    }
}
