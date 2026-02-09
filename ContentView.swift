import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            DiaryHomeView()
                .tabItem {
                    Label("Дневник", systemImage: "book.closed")
                }

            WeeklyScheduleView()
                .tabItem {
                    Label("Неделя", systemImage: "calendar")
                }

            StatsProfileView()
                .tabItem {
                    Label("Профиль", systemImage: "person.crop.circle")
                }
        }
        .tint(AppTheme.accent)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Item.self, RecurringItem.self], inMemory: true)
}
