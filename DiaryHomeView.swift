import SwiftUI
import SwiftData

struct DiaryHomeView: View {

    // MARK: - SwiftData
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor<Item>(\.dueDate, order: .forward)])
    private var items: [Item]
    @Query(sort: [SortDescriptor<RecurringItem>(\.weekday, order: .forward)])
    private var recurringItems: [RecurringItem]

    // MARK: - UI State
    @State private var showingAddSheet = false
    @State private var pendingAddDate: Date? = nil
    @State private var showingSettings = false
    @State private var showOnboarding = false
    @State private var searchText: String = ""
    @State private var filter: DayFilter = .all

    // MARK: - Persistent State
    @AppStorage("hasCompletedOnboarding")
    private var hasCompletedOnboarding: Bool = false

    @AppStorage("selectedDateTimestamp")
    private var selectedDateTimestamp: Double = Date().timeIntervalSince1970

    @AppStorage("notificationsEnabled")
    private var notificationsEnabled: Bool = true

    @AppStorage("defaultReminderMinutes")
    private var defaultReminderMinutes: Int = 0

    @AppStorage("use24hTime")
    private var use24hTime: Bool = true

    @AppStorage("streakReminderID")
    private var streakReminderID: String = ""

    @AppStorage("streakSupportEnabled")
    private var streakSupportEnabled: Bool = true

    @AppStorage("streakReminderMinutes")
    private var streakReminderMinutes: Int = 1200

    // MARK: - Computed Dates
    private var selectedDate: Date {
        get { Calendar.current.startOfDay(for: Date(timeIntervalSince1970: selectedDateTimestamp)) }
        set { selectedDateTimestamp = newValue.timeIntervalSince1970 }
    }

    private var selectedWeekStart: Date {
        let cal = Calendar.current
        return cal.date(
            from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate)
        ) ?? cal.startOfDay(for: selectedDate)
    }

    private var currentWeekDays: [Date] {
        let cal = Calendar.current
        return (0..<7).compactMap {
            cal.date(byAdding: .day, value: $0, to: selectedWeekStart)
        }
    }

    private var recurringForSelectedDay: [RecurringItem] {
        let weekday = Calendar.current.component(.weekday, from: selectedDate)
        return recurringItems
            .filter { $0.weekday == weekday }
            .sorted {
                if $0.hour != $1.hour { return $0.hour < $1.hour }
                return $0.minute < $1.minute
            }
    }

    private var baseDayItems: [Item] {
        let cal = Calendar.current
        return items
            .filter { cal.isDate($0.dueDate, inSameDayAs: selectedDate) }
            .sorted {
                if $0.isCompleted != $1.isCompleted {
                    return !$0.isCompleted
                }
                return $0.dueDate < $1.dueDate
            }
    }

    private var dayItems: [Item] {
        return baseDayItems
            .filter { item in
                guard !searchText.isEmpty else { return true }
                let query = searchText.lowercased()
                return item.title.lowercased().contains(query)
                    || (item.notes?.lowercased().contains(query) ?? false)
            }
            .filter { item in
                switch filter {
                case .all:
                    return true
                case .important:
                    return item.isImportant
                case .completed:
                    return item.isCompleted
                }
            }
    }

    private var completedCount: Int {
        baseDayItems.filter { $0.isCompleted }.count
    }

    // MARK: - Body
    var body: some View {
        NavigationStack {
            ZStack {
                DiaryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        DiaryHeroView(
                            dateTitle: dayTitle(selectedDate),
                            dateSubtitle: daySubtitle(selectedDate),
                            total: baseDayItems.count,
                            completed: completedCount
                        )

                        FilterChips(selected: $filter)

                        WeekHeaderView(
                            selectedWeekStart: selectedWeekStart,
                            selectedDate: selectedDate,
                            weekDays: currentWeekDays,
                            onPrevWeek: moveToPreviousWeek,
                            onNextWeek: moveToNextWeek,
                            onSelectDay: selectDay(_:),
                            hasItems: { day in
                                items.contains {
                                    Calendar.current.isDate($0.dueDate, inSameDayAs: day)
                                }
                            },
                            onToday: goToToday
                        )

                        DayTaskListView(
                            items: dayItems,
                            recurringItems: recurringForSelectedDay,
                            day: selectedDate,
                            toggleCompletion: toggleCompletion(_:),
                            delete: delete(_:),
                            toggleImportant: toggleImportant(_:),
                            timeString: timeString(_:)
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 120)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .overlay(alignment: .bottomTrailing) { addButton }
            .tint(AppTheme.accent)
#if os(iOS)
            .toolbarBackground(.hidden, for: .navigationBar)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Поиск по записям")
#endif
        }

        // MARK: - Add Task Sheet
        .sheet(isPresented: $showingAddSheet, onDismiss: {
            pendingAddDate = nil
        }) {
            AddTaskSheet(defaultDate: pendingAddDate ?? selectedDate) {
                title, date, notes, isImportant in
                addItem(title: title, dueDate: date, notes: notes, isImportant: isImportant)
            }
#if os(iOS)
            .presentationDetents([.medium, .large])
#endif
        }

        // MARK: - Settings
        .sheet(isPresented: $showingSettings) {
            SettingsView()
#if os(iOS)
                .presentationDetents([.medium, .large])
#endif
        }

        // MARK: - Onboarding
        .onAppear(perform: presentOnboardingIfNeeded)
        .onAppear(perform: updateStreakReminder)
        .onChange(of: completedCount) { _, _ in updateStreakReminder() }
        .onChange(of: baseDayItems.count) { _, _ in updateStreakReminder() }

#if os(iOS)
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView()
                .onChange(of: hasCompletedOnboarding) { _, done in
                    if done { showOnboarding = false }
                }
        }
#else
        .sheet(isPresented: $showOnboarding) {
            OnboardingView()
                .onChange(of: hasCompletedOnboarding) { _, done in
                    if done { showOnboarding = false }
                }
        }
#endif
    }

    // MARK: - Toolbar
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
#if os(iOS)
        ToolbarItem(placement: .navigationBarLeading) {
            Button {
                showingSettings = true
            } label: {
                Label("Настройки", systemImage: "gear")
            }
        }
#else
        ToolbarItem {
            Button {
                showingSettings = true
            } label: {
                Label("Настройки", systemImage: "gear")
            }
        }
#endif
    }

    // MARK: - Floating Add Button
    private var addButton: some View {
        Menu {
            quickAddButton("Сегодня вечером", "sun.max") {
                pendingAddDate = Calendar.current.date(
                    bySettingHour: 18, minute: 0, second: 0, of: Date()
                )
                showingAddSheet = true
            }

            quickAddButton("Завтра утром", "sunrise") {
                let cal = Calendar.current
                let base = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: Date()))
                pendingAddDate = cal.date(bySettingHour: 9, minute: 0, second: 0, of: base ?? Date())
                showingAddSheet = true
            }

            quickAddButton("Новая запись", "plus") {
                pendingAddDate = selectedDate
                showingAddSheet = true
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .bold))
                .padding(18)
                .background(
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.accent, AppTheme.accentWarm],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.6), lineWidth: 1)
                )
                .foregroundStyle(.white)
                .shadow(color: AppTheme.shadow, radius: 18, x: 0, y: 12)
        }
        .padding(20)
    }

    // MARK: - Actions
    private func toggleCompletion(_ item: Item) {
        withAnimation {
            item.isCompleted.toggle()
            if item.isCompleted {
                if let id = item.notificationID {
                    NotificationManager.shared.cancel(identifier: id)
                    item.notificationID = nil
                }
            } else {
                scheduleNotificationIfNeeded(for: item)
            }
        }
    }

    private func toggleImportant(_ item: Item) {
        withAnimation {
            item.isImportant.toggle()
        }
    }

    private func addItem(title: String, dueDate: Date, notes: String?, isImportant: Bool) {
        withAnimation {
            let newItem = Item(title: title, dueDate: dueDate, notes: notes, isImportant: isImportant)
            modelContext.insert(newItem)

            scheduleNotificationIfNeeded(for: newItem)
        }
    }

    private func delete(_ item: Item) {
        withAnimation {
            if let id = item.notificationID {
                NotificationManager.shared.cancel(identifier: id)
            }
            modelContext.delete(item)
        }
    }

    // MARK: - Helpers
    private func timeString(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        if use24hTime {
            fmt.dateFormat = "HH:mm"
        } else {
            fmt.dateFormat = "h:mm a"
        }
        return fmt.string(from: date)
    }

    private func dayTitle(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        fmt.dateFormat = "EEEE"
        return fmt.string(from: date).capitalized
    }

    private func daySubtitle(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        fmt.dateFormat = "d MMMM yyyy"
        return fmt.string(from: date)
    }

    private func selectDay(_ day: Date) {
        selectedDateTimestamp = Calendar.current.startOfDay(for: day).timeIntervalSince1970
    }

    private func goToToday() {
        selectedDateTimestamp = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
    }

    private func moveToPreviousWeek() {
        if let prev = Calendar.current.date(byAdding: .day, value: -7, to: selectedWeekStart) {
            selectedDateTimestamp = Calendar.current.startOfDay(for: prev).timeIntervalSince1970
        }
    }

    private func moveToNextWeek() {
        if let next = Calendar.current.date(byAdding: .day, value: 7, to: selectedWeekStart) {
            selectedDateTimestamp = Calendar.current.startOfDay(for: next).timeIntervalSince1970
        }
    }

    private func presentOnboardingIfNeeded() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            if !hasCompletedOnboarding && !showingAddSheet && !showingSettings {
                showOnboarding = true
            }
        }
    }

    private func quickAddButton(
        _ title: String,
        _ icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
        }
    }

    private func scheduleNotificationIfNeeded(for item: Item) {
        guard notificationsEnabled else { return }
        guard let triggerDate = preferredNotificationDate(for: item.dueDate) else { return }
        Task { @MainActor in
            await NotificationManager.shared.requestAuthorizationIfNeeded()
            do {
                if let id = item.notificationID {
                    NotificationManager.shared.cancel(identifier: id)
                    item.notificationID = nil
                }
                let id = try await NotificationManager.shared.schedule(
                    title: item.title,
                    body: item.notes,
                    date: triggerDate
                )
                item.notificationID = id
            } catch {
                print("Failed to schedule notification: \(error)")
            }
        }
    }

    private func preferredNotificationDate(for dueDate: Date) -> Date? {
        let now = Date()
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

    private func updateStreakReminder() {
        guard notificationsEnabled, streakSupportEnabled else {
            if !streakReminderID.isEmpty {
                NotificationManager.shared.cancel(identifier: streakReminderID)
                streakReminderID = ""
            }
            return
        }

        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let hasCompletionToday = baseDayItems.contains { $0.isCompleted }

        if hasCompletionToday {
            if !streakReminderID.isEmpty {
                NotificationManager.shared.cancel(identifier: streakReminderID)
                streakReminderID = ""
            }
            return
        }

        let hour = streakReminderMinutes / 60
        let minute = streakReminderMinutes % 60
        let target = cal.date(bySettingHour: hour, minute: minute, second: 0, of: today) ?? Date()
        guard target > Date() else { return }

        Task { @MainActor in
            await NotificationManager.shared.requestAuthorizationIfNeeded()
            do {
                if !streakReminderID.isEmpty {
                    NotificationManager.shared.cancel(identifier: streakReminderID)
                }
                let message = streakMessages()[Int(Date().timeIntervalSince1970) % streakMessages().count]
                let id = try await NotificationManager.shared.schedule(
                    title: "Не потеряй серию",
                    body: message,
                    date: target
                )
                streakReminderID = id
            } catch {
                print("Failed to schedule streak reminder: \(error)")
            }
        }
    }

    private func streakMessages() -> [String] {
        [
            "Серия под угрозой. Закрой одну задачу — и день спасен.",
            "Чуть-чуть осталось до сохранения серии. Сделай один шаг.",
            "Серия держится на одном действии. Ты справишься.",
            "Пара минут — и серия остается с тобой.",
            "Не дай серии прерваться сегодня."
        ]
    }
}

#Preview {
    DiaryHomeView()
        .modelContainer(for: Item.self, inMemory: true)
}

private enum DayFilter: String, CaseIterable, Identifiable {
    case all = "Все"
    case important = "Важные"
    case completed = "Выполнено"

    var id: String { rawValue }
}

private struct FilterChips: View {
    @Binding var selected: DayFilter

    var body: some View {
        HStack(spacing: 8) {
            ForEach(DayFilter.allCases) { filter in
                Button {
                    selected = filter
                } label: {
                    Text(filter.rawValue)
                        .font(AppTheme.body(12))
                        .padding(.vertical, 6)
                        .padding(.horizontal, 12)
                        .background(
                            Capsule()
                                .fill(selected == filter ? AppTheme.accent.opacity(0.18) : AppTheme.cardTop.opacity(0.7))
                        )
                        .overlay(
                            Capsule()
                                .stroke(selected == filter ? AppTheme.accent : AppTheme.cardStroke, lineWidth: 1)
                        )
                        .foregroundStyle(selected == filter ? AppTheme.accent : AppTheme.ink.opacity(0.7))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .paperCard(cornerRadius: 18)
    }
}

private struct DiaryHeroView: View {
    let dateTitle: String
    let dateSubtitle: String
    let total: Int
    let completed: Int

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(dateTitle)
                    .font(AppTheme.display(28))
                    .foregroundStyle(AppTheme.ink)
                Text(dateSubtitle)
                    .font(AppTheme.body(15))
                    .foregroundStyle(AppTheme.ink.opacity(0.6))
                HStack(spacing: 12) {
                    Label("\(total) записей", systemImage: "book.closed")
                    Label("\(completed) выполнено", systemImage: "checkmark.seal")
                }
                .font(AppTheme.body(13))
                .foregroundStyle(AppTheme.ink.opacity(0.6))
            }
            Spacer()

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.accent.opacity(0.2), AppTheme.accentWarm.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 68, height: 68)
                Image(systemName: "book.pages")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
            }
        }
        .paperCard(cornerRadius: 22)
    }
}
