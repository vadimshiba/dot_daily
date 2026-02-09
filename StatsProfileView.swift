import SwiftUI
import SwiftData
import UIKit

struct StatsProfileView: View {
    @Query(sort: [SortDescriptor<Item>(\.dueDate, order: .forward)])
    private var items: [Item]

    @AppStorage("profileName") private var profileName: String = "Вадим"
    @AppStorage("dailyGoal") private var dailyGoal: Int = 3
    @AppStorage("profileAvatar") private var profileAvatar: String = "person.fill"
    @AppStorage("profileAvatarColor") private var profileAvatarColor: String = "accent"
    @AppStorage("profileAvatarImage") private var profileAvatarImage: Data?

    @State private var showingProfileSettings = false

    private var completedItems: [Item] {
        items.filter { $0.isCompleted }
    }

    private var completionRate: Double {
        guard !items.isEmpty else { return 0 }
        return Double(completedItems.count) / Double(items.count)
    }

    private var currentStreak: Int {
        let cal = Calendar.current
        let completedDays = Set(completedItems.map { cal.startOfDay(for: $0.dueDate) })
        var streak = 0
        var day = cal.startOfDay(for: Date())
        while completedDays.contains(day) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return streak
    }

    private var level: Int {
        (completedItems.count / 10) + 1
    }

    private var levelProgress: Double {
        Double(completedItems.count % 10) / 10.0
    }

    private var importantCount: Int {
        items.filter { $0.isImportant }.count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DiaryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        profileCard
                        statsGrid
                        streakCard
                        weeklyProgressCard
                        badgesCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 120)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingProfileSettings = true
                    } label: {
                        Label("Настройки профиля", systemImage: "slider.horizontal.3")
                    }
                }
            }
            .tint(AppTheme.accent)
#if os(iOS)
            .toolbarBackground(.hidden, for: .navigationBar)
#endif
        }
        .sheet(isPresented: $showingProfileSettings) {
            ProfileSettingsView()
        }
    }

    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.accent.opacity(0.3), AppTheme.accentWarm.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)
                    if let data = profileAvatarImage, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 56, height: 56)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(AppTheme.cardStroke, lineWidth: 1))
                    } else {
                        Image(systemName: profileAvatar)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(avatarColor)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(profileName)
                        .font(AppTheme.title(20))
                        .foregroundStyle(AppTheme.ink)
                    Text("Уровень \(level)")
                        .font(AppTheme.body(12))
                        .foregroundStyle(AppTheme.ink.opacity(0.6))
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Прогресс уровня")
                    .font(AppTheme.body(12))
                    .foregroundStyle(AppTheme.ink.opacity(0.6))
                LevelProgressBar(progress: levelProgress)
            }

            Text("Цель: \(dailyGoal) задач в день")
                .font(AppTheme.body(12))
                .foregroundStyle(AppTheme.ink.opacity(0.6))
        }
        .paperCard(cornerRadius: 22)
    }

    private var statsGrid: some View {
        LazyVGrid(columns: Array(repeating: .init(.flexible(), spacing: 12), count: 3), spacing: 12) {
            StatPill(title: "Всего", value: "\(items.count)", icon: "list.bullet")
            StatPill(title: "Выполнено", value: "\(completedItems.count)", icon: "checkmark.seal")
            StatPill(title: "Важные", value: "\(importantCount)", icon: "star.fill")
        }
        .frame(maxWidth: .infinity)
    }

    private var streakCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "flame.fill")
                    .foregroundStyle(AppTheme.accentWarm)
                Text("Серия")
                    .font(AppTheme.title(16))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                Text("\(currentStreak) дней")
                    .font(AppTheme.title(16))
                    .foregroundStyle(AppTheme.ink)
            }
            Text("Поддерживайте серию: выполните хотя бы одну запись сегодня.")
                .font(AppTheme.body(12))
                .foregroundStyle(AppTheme.ink.opacity(0.6))
        }
        .paperCard(cornerRadius: 20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var weeklyProgressCard: some View {
        let days = last7Days()
        return VStack(alignment: .leading, spacing: 12) {
            Text("Неделя")
                .font(AppTheme.title(16))
                .foregroundStyle(AppTheme.ink)
            GeometryReader { geo in
                let totalWidth = geo.size.width
                let spacing: CGFloat = 8
                let count = CGFloat(days.count)
                let barWidth = max(18, (totalWidth - (count - 1) * spacing) / count)
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(days, id: \.self) { day in
                        let c = completedCount(for: day)
                        let height = CGFloat(max(12, min(92, c * 14)))
                        VStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(c > 0 ? AppTheme.accent : AppTheme.cardStroke)
                                .frame(width: barWidth, height: height)
                            Text(shortWeekday(for: day))
                                .font(AppTheme.body(10))
                                .foregroundStyle(AppTheme.ink.opacity(0.5))
                        }
                        .frame(width: barWidth)
                    }
                }
                .frame(width: totalWidth, height: geo.size.height, alignment: .bottom)
            }
            .frame(height: 130)
            Text("Процент выполнения: \(Int(completionRate * 100))%")
                .font(AppTheme.body(12))
                .foregroundStyle(AppTheme.ink.opacity(0.6))
        }
        .paperCard(cornerRadius: 20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }


    private var avatarColor: Color {
        switch profileAvatarColor {
        case "warm": return AppTheme.accentWarm
        case "fresh": return AppTheme.accentFresh
        case "ink": return AppTheme.ink
        default: return AppTheme.accent
        }
    }

    private var badgesCard: some View {
        let badges = earnedBadges()
        return VStack(alignment: .leading, spacing: 10) {
            Text("Бейджи")
                .font(AppTheme.title(16))
                .foregroundStyle(AppTheme.ink)
            if badges.isEmpty {
                Text("Пока пусто. Выполняйте задачи и собирайте трофеи.")
                    .font(AppTheme.body(12))
                    .foregroundStyle(AppTheme.ink.opacity(0.6))
            } else {
                HStack(spacing: 8) {
                    ForEach(badges, id: \.self) { badge in
                        Text(badge)
                            .font(AppTheme.body(11))
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(
                                Capsule()
                                    .fill(AppTheme.accent.opacity(0.18))
                            )
                            .foregroundStyle(AppTheme.accent)
                    }
                    Spacer()
                }
            }
        }
        .paperCard(cornerRadius: 20)
    }

    private func last7Days() -> [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).compactMap { cal.date(byAdding: .day, value: -6 + $0, to: today) }
    }

    private func completedCount(for day: Date) -> Int {
        let cal = Calendar.current
        return completedItems.filter { cal.isDate($0.dueDate, inSameDayAs: day) }.count
    }

    private func shortWeekday(for date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        fmt.dateFormat = "EE"
        return fmt.string(from: date).capitalized
    }

    private func earnedBadges() -> [String] {
        var badges: [String] = []
        if currentStreak >= 7 { badges.append("Серия 7") }
        if completedItems.count >= 50 { badges.append("50 дел") }
        if importantCount >= 10 { badges.append("10 важных") }
        if completionRate >= 0.8 && items.count >= 10 { badges.append("80%+") }
        return badges
    }

}

private struct StatPill: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppTheme.accent)
            Text(value)
                .font(AppTheme.title(18))
                .foregroundStyle(AppTheme.ink)
            Text(title)
                .font(AppTheme.body(11))
                .foregroundStyle(AppTheme.ink.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.cardTop)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.cardStroke, lineWidth: 1)
        )
        .shadow(color: AppTheme.shadow, radius: 10, x: 0, y: 6)
    }
}

#Preview {
    StatsProfileView()
        .modelContainer(for: Item.self, inMemory: true)
}

private struct LevelProgressBar: View {
    let progress: Double

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AppTheme.cardStroke)
                    .frame(height: 10)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.accentWarm],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(12, width * progress), height: 10)
            }
        }
        .frame(height: 10)
    }
}
