import SwiftUI

struct PreferencesWindowView: View {
    @ObservedObject var coordinator: AppCoordinator

    var body: some View {
        TabView {
            GeneralPreferencesView(coordinator: coordinator)
                .tabItem {
                    Label("General", systemImage: "gearshape")
                }

            EyeBreakPreferencesView(coordinator: coordinator)
                .tabItem {
                    Label("Eye Breaks", systemImage: "eye")
                }

            MascotPreferencesView(coordinator: coordinator)
                .tabItem {
                    Label("Mascots", systemImage: "face.smiling")
                }

            TrackpadPreferencesView(coordinator: coordinator)
                .tabItem {
                    Label("Trackpad", systemImage: "hand.draw")
                }

            PermissionsGuideView(coordinator: coordinator)
                .tabItem {
                    Label("Permissions", systemImage: "lock.shield")
                }
        }
        .frame(width: 620, height: 500)
    }
}
