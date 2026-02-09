import Foundation
import SwiftData

@Model
final class RecurringItem {
    var title: String
    var notes: String?
    var weekday: Int // 1...7 (Calendar)
    var hour: Int
    var minute: Int
    var isEnabled: Bool
    var isImportant: Bool
    var notificationID: String?

    init(
        title: String,
        notes: String? = nil,
        weekday: Int,
        hour: Int,
        minute: Int,
        isEnabled: Bool = true,
        isImportant: Bool = false,
        notificationID: String? = nil
    ) {
        self.title = title
        self.notes = notes
        self.weekday = weekday
        self.hour = hour
        self.minute = minute
        self.isEnabled = isEnabled
        self.isImportant = isImportant
        self.notificationID = notificationID
    }
}
