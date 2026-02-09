import SwiftUI

struct DayTaskListView: View {
    let items: [Item]
    let recurringItems: [RecurringItem]
    let day: Date
    let toggleCompletion: (Item) -> Void
    let delete: (Item) -> Void
    let toggleImportant: (Item) -> Void
    let timeString: (Date) -> String

    var body: some View {
        LazyVStack(spacing: 14) {
            if items.isEmpty && recurringItems.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                    Text("Нет записей на \(dayCaption(day))")
                        .font(AppTheme.title(16))
                        .foregroundStyle(AppTheme.ink.opacity(0.65))
                    Text("Добавьте урок, задачу или заметку — всё будет аккуратно разложено по времени.")
                        .font(AppTheme.body(13))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(AppTheme.ink.opacity(0.5))
                        .padding(.horizontal, 16)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 36)
                .paperCard(cornerRadius: 20)
            } else {
                if !recurringItems.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "repeat")
                                .foregroundStyle(AppTheme.accentWarm)
                            Text("Постоянные")
                                .font(AppTheme.title(16))
                                .foregroundStyle(AppTheme.ink)
                        }

                        ForEach(recurringItems) { item in
                            HStack(spacing: 12) {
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
                                            .font(AppTheme.title(16))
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
                                Image(systemName: item.isEnabled ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(item.isEnabled ? AppTheme.accentFresh : AppTheme.ink.opacity(0.4))
                            }
                            .padding(.vertical, 4)
                            .opacity(item.isEnabled ? 1.0 : 0.5)
                        }
                    }
                    .paperCard(cornerRadius: 20)
                }

                ForEach(items) { item in
                    let accent = itemAccentColor(for: item)
                    HStack(alignment: .top, spacing: 12) {
                        Button {
                            toggleCompletion(item)
                        } label: {
                            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(item.isCompleted ? AppTheme.accentFresh : accent)
                                .shadow(color: accent.opacity(0.25), radius: 6, x: 0, y: 4)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Text(timeString(item.dueDate))
                                    .font(AppTheme.body(12))
                                    .monospacedDigit()
                                    .padding(.vertical, 4)
                                    .padding(.horizontal, 8)
                                    .background(
                                        Capsule()
                                            .fill(accent.opacity(0.14))
                                    )
                                    .foregroundStyle(accent)

                                Button {
                                    toggleImportant(item)
                                } label: {
                                    Image(systemName: item.isImportant ? "star.fill" : "star")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(item.isImportant ? AppTheme.accentWarm : AppTheme.ink.opacity(0.5))
                                }
                                .buttonStyle(.plain)

                                if item.isCompleted {
                                    Text("Сделано")
                                        .font(AppTheme.body(11))
                                        .padding(.vertical, 3)
                                        .padding(.horizontal, 8)
                                        .background(
                                            Capsule()
                                                .fill(AppTheme.accentFresh.opacity(0.18))
                                        )
                                        .foregroundStyle(AppTheme.accentFresh)
                                }

                                Spacer()
                            }

                            Text(item.title)
                                .font(AppTheme.title(18))
                                .foregroundStyle(AppTheme.ink)
                                .strikethrough(item.isCompleted, color: AppTheme.ink.opacity(0.4))

                            if let notes = item.notes, !notes.isEmpty {
                                Text(notes)
                                    .font(AppTheme.body(14))
                                    .foregroundStyle(AppTheme.ink.opacity(0.65))
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.cardTop, AppTheme.cardBottom],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(AppTheme.cardStroke, lineWidth: 1)
                    )
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(accent)
                            .frame(width: 4)
                            .padding(.leading, 6)
                            .padding(.vertical, 12)
                    }
                    .shadow(color: AppTheme.shadow, radius: 14, x: 0, y: 10)
                    .contentShape(Rectangle())
                    .opacity(item.isCompleted ? 0.78 : 1.0)
                    .contextMenu {
                        Button(role: .destructive) { delete(item) } label: { Label("Удалить", systemImage: "trash") }
                    }
#if os(iOS)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) { delete(item) } label: { Label("Удалить", systemImage: "trash") }
                    }
#endif
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: items.count)
    }
}

#Preview {
    DayTaskListView(items: [], recurringItems: [], day: Date(), toggleCompletion: { _ in }, delete: { _ in }, toggleImportant: { _ in }, timeString: { _ in "10:00" })
}

private func itemAccentColor(for item: Item) -> Color {
    let palette: [Color] = [
        AppTheme.accent,
        AppTheme.accentWarm,
        AppTheme.accentFresh,
        .teal,
        .pink,
        .indigo
    ]
    let hash = item.title.unicodeScalars.reduce(0) { partial, scalar in
        partial + Int(scalar.value)
    }
    return palette[hash % palette.count]
}

private func dayCaption(_ date: Date) -> String {
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "ru_RU")
    fmt.dateFormat = "d MMMM"
    return fmt.string(from: date)
}

private func recurringTime(_ item: RecurringItem) -> String {
    String(format: "%02d:%02d", item.hour, item.minute)
}
