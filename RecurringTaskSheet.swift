import SwiftUI

struct RecurringPayload {
    var title: String
    var notes: String?
    var weekday: Int
    var hour: Int
    var minute: Int
    var isEnabled: Bool
    var isImportant: Bool
    var editing: RecurringItem?
}

struct RecurringTaskSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var weekday: Int = Calendar.current.component(.weekday, from: Date())
    @State private var time: Date = Date()
    @State private var isEnabled: Bool = true
    @State private var isImportant: Bool = false

    private let editing: RecurringItem?
    let onSave: (RecurringPayload) -> Void

    init(item: RecurringItem?, onSave: @escaping (RecurringPayload) -> Void) {
        self.editing = item
        self.onSave = onSave
        if let item {
            _title = State(initialValue: item.title)
            _notes = State(initialValue: item.notes ?? "")
            _weekday = State(initialValue: item.weekday)
            var comps = DateComponents()
            comps.hour = item.hour
            comps.minute = item.minute
            _time = State(initialValue: Calendar.current.date(from: comps) ?? Date())
            _isEnabled = State(initialValue: item.isEnabled)
            _isImportant = State(initialValue: item.isImportant)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DiaryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        DiaryFormSection(title: "Название") {
                            TextField("Например: Математика", text: $title)
                                .font(AppTheme.title(18))
                                .foregroundStyle(AppTheme.ink)
                        }

                        DiaryFormSection(title: "День недели") {
                            Picker("День", selection: $weekday) {
                                ForEach(weekdays(), id: \.value) { day in
                                    Text(day.label).tag(day.value)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        DiaryFormSection(title: "Время") {
                            DatePicker("Когда", selection: $time, displayedComponents: [.hourAndMinute])
                                .datePickerStyle(.compact)
                        }

                        DiaryFormSection(title: "Заметки") {
                            TextEditor(text: $notes)
                                .font(AppTheme.body(15))
                                .foregroundStyle(AppTheme.ink)
                                .frame(minHeight: 100)
                                .scrollContentBackground(.hidden)
                        }

                        DiaryFormSection(title: "Опции") {
                            Toggle("Включено", isOn: $isEnabled)
                            Toggle("Важно", isOn: $isImportant)
                                .tint(AppTheme.accentWarm)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle(editing == nil ? "Постоянная запись" : "Редактировать")
            .navigationBarTitleDisplayMode(.inline)
            .tint(AppTheme.accent)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
        let payload = RecurringPayload(
            title: trimmed,
            notes: notes.isEmpty ? nil : notes,
            weekday: weekday,
            hour: comps.hour ?? 9,
            minute: comps.minute ?? 0,
            isEnabled: isEnabled,
            isImportant: isImportant,
            editing: editing
        )
        onSave(payload)
        dismiss()
    }

    private func weekdays() -> [(label: String, value: Int)] {
        let cal = Calendar.current
        let symbols = cal.shortWeekdaySymbols
        return symbols.enumerated().map { idx, name in
            (name.capitalized, idx + 1)
        }
    }
}

#Preview {
    RecurringTaskSheet(item: nil) { _ in }
}
