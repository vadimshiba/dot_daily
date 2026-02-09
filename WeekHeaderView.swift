import SwiftUI

struct WeekHeaderView: View {
    let selectedWeekStart: Date
    let selectedDate: Date
    let weekDays: [Date]
    let onPrevWeek: () -> Void
    let onNextWeek: () -> Void
    let onSelectDay: (Date) -> Void
    var hasItems: ((Date) -> Bool)? = nil
    var onToday: (() -> Void)? = nil

    private var weekTitle: String {
        let start = weekDays.first ?? selectedWeekStart
        let end = weekDays.last ?? selectedWeekStart
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        fmt.dateFormat = "d MMM"
        let startStr = fmt.string(from: start)
        let endStr = fmt.string(from: end)
        return "\(startStr) — \(endStr)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Button(action: onPrevWeek) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Неделя")
                        .font(AppTheme.body(12))
                        .foregroundStyle(AppTheme.ink.opacity(0.5))
                    Text(weekTitle)
                        .font(AppTheme.title(18))
                        .foregroundStyle(AppTheme.ink)
                }
                Spacer()

                if let onToday {
#if os(iOS)
                    Button(action: onToday) {
                        Label("Сегодня", systemImage: "calendar")
                            .font(AppTheme.body(12))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .background(
                        Capsule()
                            .fill(AppTheme.accent.opacity(0.14))
                    )
                    .foregroundStyle(AppTheme.accent)
#else
                    Button("Сегодня", action: onToday)
                        .buttonStyle(.bordered)
                        .font(.subheadline)
#endif
                }

                Button(action: onNextWeek) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(weekDays, id: \.self) { day in
                        let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDate)
                        let isToday = Calendar.current.isDateInToday(day)
                        VStack(spacing: 6) {
                            Text(shortWeekday(for: day))
                                .font(AppTheme.body(12))
                                .foregroundStyle(AppTheme.ink.opacity(0.55))
                            Text(dayNumber(for: day))
                                .font(AppTheme.title(18))
                                .foregroundStyle(isSelected ? AppTheme.accent : AppTheme.ink)
                            if (hasItems?(day) ?? false) {
                                Circle()
                                    .fill(AppTheme.accent)
                                    .frame(width: 6, height: 6)
                            } else {
                                Circle()
                                    .fill(Color.clear)
                                    .frame(width: 6, height: 6)
                            }
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .frame(minWidth: 54)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? AppTheme.accent.opacity(0.18) : AppTheme.cardTop.opacity(0.7))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(isToday ? AppTheme.accent : AppTheme.cardStroke, lineWidth: isToday ? 1.5 : 1)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture { onSelectDay(day) }
                    }
                }
                .padding(.horizontal, 2)
            }
        }
        .paperCard(cornerRadius: 20)
    }

    private func shortWeekday(for date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        fmt.dateFormat = "EE"
        return fmt.string(from: date).capitalized
    }

    private func dayNumber(for date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        fmt.dateFormat = "d"
        return fmt.string(from: date)
    }
}

#Preview {
    WeekHeaderView(selectedWeekStart: Date(), selectedDate: Date(), weekDays: (0..<7).map { Calendar.current.date(byAdding: .day, value: $0, to: Date())! }, onPrevWeek: {}, onNextWeek: {}, onSelectDay: { _ in })
}
