import SwiftUI
import GoogleMobileAds

struct RootView: View {
    @StateObject private var appData = AppData()
    @State private var selectedTab: Int = 0

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $selectedTab) {
                HomeTabView(selectedTab: $selectedTab)
                    .environmentObject(appData)
                    .tabItem { Label("ホーム", systemImage: "house.fill") }
                    .tag(0)

                CalendarTabView()
                    .environmentObject(appData)
                    .tabItem { Label("カレンダー", systemImage: "calendar") }
                    .tag(1)

                StatsTabView()
                    .environmentObject(appData)
                    .tabItem { Label("統計", systemImage: "chart.bar.fill") }
                    .tag(2)

                HistoryTabView()
                    .environmentObject(appData)
                    .tabItem { Label("履歴", systemImage: "clock.arrow.circlepath") }
                    .tag(3)

                SettingsView()
                    .environmentObject(appData)
                    .tabItem { Label("設定", systemImage: "gearshape") }
                    .tag(4)
            }
            .tint(appData.theme.primaryColor)
            
            BannerAdView()
                .frame(height: 50)
                .background(Color(uiColor: .systemBackground))
        }
        .onAppear {
            NotificationManager.shared.requestAuthorizationIfNeeded()
        }
    }
}
