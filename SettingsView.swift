import SwiftUI
import SwiftData
import UIKit

struct SettingsView: View {
    @Query(sort: [SortDescriptor<Item>(\.dueDate, order: .forward)])
    private var items: [Item]
    @Query(sort: [SortDescriptor<RecurringItem>(\.weekday, order: .forward)])
    private var recurringItems: [RecurringItem]

    @AppStorage("notificationsEnabled") private var notificationsEnabled: Bool = true
    @AppStorage("defaultReminderMinutes") private var defaultReminderMinutes: Int = 0
    @AppStorage("use24hTime") private var use24hTime: Bool = true
    @AppStorage("streakSupportEnabled") private var streakSupportEnabled: Bool = true
    @AppStorage("streakReminderMinutes") private var streakReminderMinutes: Int = 1200

    @State private var tapsOnCredit: Int = 0
    @State private var showEasterEgg: Bool = false

    var body: some View {
        NavigationStack {
            List {
                Section("Уведомления") {
                    Toggle("Включить уведомления", isOn: $notificationsEnabled)
                        .onChange(of: notificationsEnabled) { _, newValue in
                            Task { @MainActor in
                                if newValue {
                                    await NotificationManager.shared.requestAuthorizationIfNeeded()
                                    await rescheduleNotifications()
                                } else {
                                    cancelAllNotifications()
                                }
                            }
                        }

                    Stepper(value: $defaultReminderMinutes, in: 0...180, step: 5) {
                        HStack {
                            Text("Напоминание за")
                            Spacer()
                            Text("\(defaultReminderMinutes) мин")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onChange(of: defaultReminderMinutes) { _, _ in
                        guard notificationsEnabled else { return }
                        Task { @MainActor in
                            await rescheduleNotifications()
                        }
                    }

                    Button {
                        Task { @MainActor in
                            await NotificationManager.shared.requestAuthorizationIfNeeded()
                        }
                    } label: {
                        Label("Запросить доступ к уведомлениям", systemImage: "bell.badge")
                    }

                    Toggle("Напоминать о серии", isOn: $streakSupportEnabled)
                        .onChange(of: streakSupportEnabled) { _, newValue in
                            if !newValue {
                                cancelStreakReminder()
                            }
                        }

                    if streakSupportEnabled {
                        DatePicker(
                            "Время напоминания о серии",
                            selection: streakTimeBinding,
                            displayedComponents: [.hourAndMinute]
                        )
                        .onChange(of: streakReminderMinutes) { _, _ in
                            rescheduleStreakReminder()
                        }
                    }
                }

                Section("Внешний вид") {
                    Toggle("24-часовой формат времени", isOn: $use24hTime)
                }

                Section("О приложении") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Мой Дневник")
                            .font(.headline)
                        Text("Made by Vadim Shiba")
                            .foregroundStyle(.secondary)
                            .onTapGesture {
                                tapsOnCredit += 1
                                if tapsOnCredit >= 7 {
                                    withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                                        showEasterEgg = true
                                    }
                                }
                            }

                        if showEasterEgg {
                            EasterEggCard(versionText: appVersion)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
#if os(iOS)
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
#else
            .listStyle(.inset)
#endif
            .background(DiaryBackground())
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .tint(AppTheme.accent)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Готово") {
                        dismiss()
                    }
                }
            }
        }
    }

    @Environment(\.dismiss) private var dismiss

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    @MainActor
    private func cancelAllNotifications() {
        for item in items {
            if let id = item.notificationID {
                NotificationManager.shared.cancel(identifier: id)
                item.notificationID = nil
            }
        }
        for item in recurringItems {
            if let id = item.notificationID {
                NotificationManager.shared.cancel(identifier: id)
                item.notificationID = nil
            }
        }
        cancelStreakReminder()
    }

    private func cancelStreakReminder() {
        let id = UserDefaults.standard.string(forKey: "streakReminderID") ?? ""
        if !id.isEmpty {
            NotificationManager.shared.cancel(identifier: id)
            UserDefaults.standard.set("", forKey: "streakReminderID")
        }
    }

    @MainActor
    private func rescheduleNotifications() async {
        await NotificationManager.shared.requestAuthorizationIfNeeded()
        let now = Date()
        for item in items {
            if let id = item.notificationID {
                NotificationManager.shared.cancel(identifier: id)
                item.notificationID = nil
            }
            guard !item.isCompleted else { continue }
            guard let triggerDate = notificationDate(for: item.dueDate, now: now) else { continue }
            do {
                let id = try await NotificationManager.shared.schedule(
                    title: item.title,
                    body: item.notes,
                    date: triggerDate
                )
                item.notificationID = id
            } catch {
                print("Failed to reschedule notification: \(error)")
            }
        }

        for item in recurringItems {
            if let id = item.notificationID {
                NotificationManager.shared.cancel(identifier: id)
                item.notificationID = nil
            }
            guard item.isEnabled else { continue }
            do {
                let id = try await NotificationManager.shared.scheduleWeekly(
                    title: item.title,
                    body: item.notes,
                    weekday: item.weekday,
                    hour: item.hour,
                    minute: item.minute
                )
                item.notificationID = id
            } catch {
                print("Failed to reschedule recurring notification: \(error)")
            }
        }
    }

    private func notificationDate(for dueDate: Date, now: Date) -> Date? {
        var target = dueDate
        if defaultReminderMinutes > 0 {
            if let reminder = Calendar.current.date(byAdding: .minute, value: -defaultReminderMinutes, to: dueDate) {
                if reminder > now {
                    target = reminder
                } else if dueDate > now {
                    target = dueDate
                } else {
                    return nil
                }
            }
        } else if dueDate <= now {
            return nil
        }
        return target
    }

    private var streakTimeBinding: Binding<Date> {
        Binding<Date>(
            get: {
                let hour = streakReminderMinutes / 60
                let minute = streakReminderMinutes % 60
                var comps = DateComponents()
                comps.hour = hour
                comps.minute = minute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newValue in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                let h = comps.hour ?? 20
                let m = comps.minute ?? 0
                streakReminderMinutes = h * 60 + m
            }
        )
    }

    private func rescheduleStreakReminder() {
        let id = UserDefaults.standard.string(forKey: "streakReminderID") ?? ""
        if !id.isEmpty {
            NotificationManager.shared.cancel(identifier: id)
            UserDefaults.standard.set("", forKey: "streakReminderID")
        }
    }
}

#Preview {
    SettingsView()
}

private struct EasterEggCard: View {
    let versionText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(AppTheme.accentWarm)
                Text("Секретная страница")
                    .font(AppTheme.title(16))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                Text("v\(versionText)")
                    .font(AppTheme.body(12))
                    .foregroundStyle(AppTheme.ink.opacity(0.6))
            }

            Button {
                if let url = URL(string: "https://t.me/rg_squad") {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "paperplane.fill")
                        .foregroundStyle(AppTheme.accent)
                    Text("t.me/rg_squad")
                        .font(AppTheme.title(15))
                        .foregroundStyle(AppTheme.accent)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .foregroundStyle(AppTheme.ink.opacity(0.5))
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.cardTop)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(AppTheme.cardStroke, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            HStack(spacing: 10) {
                Image(systemName: "hammer.fill")
                    .foregroundStyle(AppTheme.accent)
                VStack(alignment: .leading, spacing: 4) {
                    Text("./dot - studio")
                        .font(AppTheme.title(15))
                        .foregroundStyle(AppTheme.ink)
                    Text("студия разработки")
                        .font(AppTheme.body(12))
                        .foregroundStyle(AppTheme.ink.opacity(0.6))
                }
                Spacer()
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.cardTop)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppTheme.cardStroke, lineWidth: 1)
            )
        }
        .paperCard(cornerRadius: 18)
    }
}
