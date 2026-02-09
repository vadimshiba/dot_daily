//
//  Item.swift
//  dot - daily
//
//  Created by Vadim on 04.02.2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var title: String
    var dueDate: Date
    var notes: String?
    var isCompleted: Bool
    var isImportant: Bool
    var notificationID: String?
    
    init(title: String, dueDate: Date, notes: String? = nil, isCompleted: Bool = false, isImportant: Bool = false, notificationID: String? = nil) {
        self.title = title
        self.dueDate = dueDate
        self.notes = notes
        self.isCompleted = isCompleted
        self.isImportant = isImportant
        self.notificationID = notificationID
    }
}
