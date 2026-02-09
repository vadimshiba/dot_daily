import SwiftUI
import SwiftData

struct WeeklyScheduleView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor<RecurringItem>(\.weekday, order: .forward)])
    private var recurringItems: [RecurringItem]

    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var showingRecurringSheet = false
    @State private var editingRecurring: RecurringItem? = nil

    @AppStorage("notificationsEnabled")
    private var notificationsEnabled: Bool = true


    private var selectedWeekStart: Date {
        let cal = Calendar.current
        return cal.date(
            from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate)
        ) ?? cal.startOfDay(for: selectedDate)
    }

    private var weekDays: [Date] {
        let cal = Calendar.current
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: selectedWeekStart) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DiaryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        WeekHeaderView(
                            selectedWeekStart: selectedWeekStart,
                            selectedDate: selectedDate,
                            weekDays: weekDays,
                            onPrevWeek: moveToPreviousWeek,
                            onNextWeek: moveToNextWeek,
                            onSelectDay: { selectedDate = Calendar.current.startOfDay(for: $0) },
                            hasItems: { day in
                                let weekday = Calendar.current.component(.weekday, from: day)
                                return recurringItems.contains { $0.weekday == weekday }
                            },
                            onToday: goToToday
                        )

                        ForEach(weekDays, id: \.self) { day in
                            let dayRecurring = recurringFor(day: day)
                            DayScheduleCard(
                                day: day,
                                recurring: dayRecurring,
                                onEditRecurring: { editingRecurring = $0; showingRecurringSheet = true },
                                onToggleRecurring: toggleRecurring(_:),
                                onDeleteRecurring: deleteRecurring(_:)
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 120)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        editingRecurring = nil
                        showingRecurringSheet = true
                    } label: {
                        Label("Постоянная запись", systemImage: "plus")
                    }
                }
            }
            .tint(AppTheme.accent)
#if os(iOS)
            .toolbarBackground(.hidden, for: .navigationBar)
#endif
        }
        .sheet(isPresented: $showingRecurringSheet) {
            RecurringTaskSheet(item: editingRecurring) { payload in
                saveRecurring(payload)
            }
        }
    }

    private func recurringFor(day: Date) -> [RecurringItem] {
        let weekday = Calendar.current.component(.weekday, from: day)
        return recurringItems
            .filter { $0.weekday == weekday }
            .sorted {
                if $0.hour != $1.hour { return $0.hour < $1.hour }
                return $0.minute < $1.minute
            }
    }

    private func goToToday() {
        selectedDate = Calendar.current.startOfDay(for: Date())
    }

    private func moveToPreviousWeek() {
        if let prev = Calendar.current.date(byAdding: .day, value: -7, to: selectedWeekStart) {
            selectedDate = Calendar.current.startOfDay(for: prev)
        }
    }

    private func moveToNextWeek() {
        if let next = Calendar.current.date(byAdding: .day, value: 7, to: selectedWeekStart) {
            selectedDate = Calendar.current.startOfDay(for: next)
        }
    }

    private func saveRecurring(_ payload: RecurringPayload) {
        if let item = payload.editing {
            item.title = payload.title
            item.notes = payload.notes
            item.weekday = payload.weekday
            item.hour = payload.hour
            item.minute = payload.minute
            item.isImportant = payload.isImportant
            item.isEnabled = payload.isEnabled
            updateRecurringNotification(for: item)
        } else {
            let newItem = RecurringItem(
                title: payload.title,
                notes: payload.notes,
                weekday: payload.weekday,
                hour: payload.hour,
                minute: payload.minute,
                isEnabled: payload.isEnabled,
                isImportant: payload.isImportant
            )
            modelContext.insert(newItem)
            updateRecurringNotification(for: newItem)
        }
    }

    private func deleteRecurring(_ item: RecurringItem) {
        if let id = item.notificationID {
            NotificationManager.shared.cancel(identifier: id)
            item.notificationID = nil
        }
        if let context = item.modelContext {
            context.delete(item)
        }
    }

    private func toggleRecurring(_ item: RecurringItem) {
        item.isEnabled.toggle()
        updateRecurringNotification(for: item)
    }

    private func updateRecurringNotification(for item: RecurringItem) {
        guard notificationsEnabled else { return }
        if !item.isEnabled {
            if let id = item.notificationID {
                NotificationManager.shared.cancel(identifier: id)
                item.notificationID = nil
            }
            return
        }
        Task { @MainActor in
            await NotificationManager.shared.requestAuthorizationIfNeeded()
            do {
                if let id = item.notificationID {
                    NotificationManager.shared.cancel(identifier: id)
                    item.notificationID = nil
                }
                let id = try await NotificationManager.shared.scheduleWeekly(
                    title: item.title,
                    body: item.notes,
                    weekday: item.weekday,
                    hour: item.hour,
                    minute: item.minute
                )
                item.notificationID = id
            } catch {
                print("Failed to schedule recurring notification: \(error)")
            }
        }
    }
}

private struct DayScheduleCard: View {
    let day: Date
    let recurring: [RecurringItem]
    let onEditRecurring: (RecurringItem) -> Void
    let onToggleRecurring: (RecurringItem) -> Void
    let onDeleteRecurring: (RecurringItem) -> Void

    private var dayTitle: String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        fmt.dateFormat = "EEEE, d MMMM"
        return fmt.string(from: day).capitalized
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(dayTitle)
                    .font(AppTheme.title(18))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                if Calendar.current.isDateInToday(day) {
                    Text("Сегодня")
                        .font(AppTheme.body(11))
                        .padding(.vertical, 4)
                        .padding(.horizontal, 8)
                        .background(
                            Capsule()
                                .fill(AppTheme.accent.opacity(0.18))
                        )
                        .foregroundStyle(AppTheme.accent)
                }
            }

            if recurring.isEmpty {
                Text("Нет постоянных")
                    .font(AppTheme.body(13))
                    .foregroundStyle(AppTheme.ink.opacity(0.55))
            } else {
                if !recurring.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(recurring) { item in
                            HStack(spacing: 10) {
                                Text(recurringTime(item))
                                    .font(AppTheme.body(12))
                                    .monospacedDigit()
                                    .padding(.vertical, 4)
                                    .padding(.horizontal, 8)
                                    .background(
                                        Capsule()
                                            .fill(AppTheme.accentWarm.opacity(0.18))
                                    )
                                    .foregroundStyle(AppTheme.accentWarm)

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text(item.title)
                                            .font(AppTheme.body(14))
                                            .foregroundStyle(AppTheme.ink)
                                        if item.isImportant {
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(AppTheme.accentWarm)
                                        }
                                    }
                                    if let notes = item.notes, !notes.isEmpty {
                                        Text(notes)
                                            .font(AppTheme.body(12))
                                            .foregroundStyle(AppTheme.ink.opacity(0.55))
                                    }
                                }
                                Spacer()
                                Button {
                                    onToggleRecurring(item)
                                } label: {
                                    Image(systemName: item.isEnabled ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(item.isEnabled ? AppTheme.accentFresh : AppTheme.ink.opacity(0.4))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 6)
                            .opacity(item.isEnabled ? 1.0 : 0.5)
                            .contentShape(Rectangle())
                            .contextMenu {
                                Button("Редактировать") { onEditRecurring(item) }
                                Button(role: .destructive) { onDeleteRecurring(item) } label: { Label("Удалить", systemImage: "trash") }
                            }
                        }
                    }
                }
            }
        }
        .paperCard(cornerRadius: 20)
    }

    private func recurringTime(_ item: RecurringItem) -> String {
        String(format: "%02d:%02d", item.hour, item.minute)
    }
}

#Preview {
    WeeklyScheduleView()
        .modelContainer(for: [Item.self, RecurringItem.self], inMemory: true)
}
