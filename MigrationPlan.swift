import SwiftData
import Foundation

enum DotDailySchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { .init(1, 0, 0) }
    static var models: [any PersistentModel.Type] { [ItemV1.self] }

    @Model
    final class ItemV1 {
        var title: String
        var dueDate: Date
        var notes: String?
        var isCompleted: Bool
        var notificationID: String?

        init(title: String, dueDate: Date, notes: String? = nil, isCompleted: Bool = false, notificationID: String? = nil) {
            self.title = title
            self.dueDate = dueDate
            self.notes = notes
            self.isCompleted = isCompleted
            self.notificationID = notificationID
        }
    }
}

enum DotDailySchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { .init(2, 0, 0) }
    static var models: [any PersistentModel.Type] { [Item.self] }
}

enum DotDailySchemaV3: VersionedSchema {
    static var versionIdentifier: Schema.Version { .init(3, 0, 0) }
    static var models: [any PersistentModel.Type] { [Item.self, RecurringItemV3.self] }

    @Model
    final class RecurringItemV3 {
        var title: String
        var notes: String?
        var weekday: Int
        var hour: Int
        var minute: Int
        var isEnabled: Bool
        var isImportant: Bool

        init(
            title: String,
            notes: String? = nil,
            weekday: Int,
            hour: Int,
            minute: Int,
            isEnabled: Bool = true,
            isImportant: Bool = false
        ) {
            self.title = title
            self.notes = notes
            self.weekday = weekday
            self.hour = hour
            self.minute = minute
            self.isEnabled = isEnabled
            self.isImportant = isImportant
        }
    }
}

enum DotDailySchemaV4: VersionedSchema {
    static var versionIdentifier: Schema.Version { .init(4, 0, 0) }
    static var models: [any PersistentModel.Type] { [Item.self, RecurringItem.self] }
}

enum DotDailyMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [DotDailySchemaV1.self, DotDailySchemaV2.self, DotDailySchemaV3.self, DotDailySchemaV4.self]
    }

    static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: DotDailySchemaV1.self, toVersion: DotDailySchemaV2.self),
            .lightweight(fromVersion: DotDailySchemaV2.self, toVersion: DotDailySchemaV3.self),
            .lightweight(fromVersion: DotDailySchemaV3.self, toVersion: DotDailySchemaV4.self)
        ]
    }
}
