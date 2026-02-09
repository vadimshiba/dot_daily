import SwiftUI

struct AddTaskSheet: View {
    @Environment(\.dismiss) private var dismiss

    // Form fields
    @State private var title: String = ""
    @State private var date: Date
    @State private var notes: String = ""
    @State private var isImportant: Bool = false
    @FocusState private var titleFocused: Bool

    // Save callback
    let onSave: (String, Date, String?, Bool) -> Void

    // Initializer with default date
    init(defaultDate: Date, onSave: @escaping (String, Date, String?, Bool) -> Void) {
        self._date = State(initialValue: defaultDate)
        self.onSave = onSave
    }

    var body: some View {
#if os(iOS)
        NavigationStack {
            ZStack {
                DiaryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        DiaryFormSection(title: "Название") {
                            TextField("Что нужно сделать", text: $title)
                                .font(AppTheme.title(18))
                                .foregroundStyle(AppTheme.ink)
                                .textInputAutocapitalization(.sentences)
                                .focused($titleFocused)
                        }

                        DiaryFormSection(title: "Дата и время") {
                            DatePicker("Когда", selection: $date, displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(.compact)
                        }

                        DiaryFormSection(title: "Заметки") {
                            ZStack(alignment: .topLeading) {
                                if notes.isEmpty {
                                    Text("Необязательно")
                                        .font(AppTheme.body(14))
                                        .foregroundStyle(AppTheme.ink.opacity(0.4))
                                        .padding(.top, 8)
                                        .padding(.leading, 4)
                                }
                                TextEditor(text: $notes)
                                    .font(AppTheme.body(15))
                                    .foregroundStyle(AppTheme.ink)
                                    .frame(minHeight: 120)
                                    .scrollContentBackground(.hidden)
                            }
                        }

                        DiaryFormSection(title: "Важность") {
                            Toggle("Отметить как важное", isOn: $isImportant)
                                .tint(AppTheme.accentWarm)
                        }

                        DiaryFormSection(title: "Быстрые варианты времени") {
                            HStack(spacing: 8) {
                                quickTimeButton(title: "Утро", hour: 9)
                                quickTimeButton(title: "День", hour: 13)
                                quickTimeButton(title: "Вечер", hour: 18)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Новая запись")
            .navigationBarTitleDisplayMode(.inline)
            .tint(AppTheme.accent)
            .onAppear { titleFocused = true }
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
#else
        VStack(spacing: 0) {
            formContent
            HStack {
                Button("Отмена") { dismiss() }
                Spacer()
                Button("Сохранить") { save() }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .frame(minWidth: 420, minHeight: 360)
#endif
    }

    private var formContent: some View {
        Form {
            Section("Название") {
                TextField("Введите название", text: $title)
                    .textInputAutocapitalization(.sentences)
            }
            Section("Дата и время") {
                DatePicker("Когда", selection: $date, displayedComponents: [.date, .hourAndMinute])
            }
            Section("Заметки") {
                TextField("Необязательно", text: $notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }
#if os(iOS)
            Section("Быстрые варианты времени") {
                HStack(spacing: 8) {
                    quickTimeButton(title: "Утро", hour: 9)
                    quickTimeButton(title: "День", hour: 13)
                    quickTimeButton(title: "Вечер", hour: 18)
                }
            }
#endif
        }
    }

    private func quickTimeButton(title: String, hour: Int) -> some View {
        Button(title) {
            let cal = Calendar.current
            let day = cal.startOfDay(for: date)
            if let newDate = cal.date(bySettingHour: hour, minute: 0, second: 0, of: day) {
                date = newDate
            }
        }
        .buttonStyle(.plain)
        .padding(.vertical, 6)
        .padding(.horizontal, 12)
        .background(
            Capsule()
                .fill(AppTheme.accent.opacity(0.12))
        )
        .foregroundStyle(AppTheme.accent)
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed, date, notes.isEmpty ? nil : notes, isImportant)
        dismiss()
    }

    private var reminderText: String { "" }
}

#Preview {
    AddTaskSheet(defaultDate: Date()) { _,_,_,_ in }
}
