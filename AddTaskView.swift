import SwiftUI

struct AddTaskView: View {
    var onSave: (String, Date, String?) -> Void

    var body: some View {
        AddTaskSheet(
            defaultDate: Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
        ) { title, date, notes, _ in
            onSave(title, date, notes)
        }
    }
}

#Preview {
    AddTaskView { _, _, _ in }
}
