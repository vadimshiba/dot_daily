import Foundation
import UserNotifications

@MainActor
final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}
    
    func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return
        default:
            break
        }
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            if !granted {
                print("Notifications not granted")
            }
        } catch {
            print("Failed to request authorization: \(error)")
        }
    }
    
    func schedule(title: String, body: String?, date: Date, identifier: String = UUID().uuidString) async throws -> String {
        let content = UNMutableNotificationContent()
        content.title = title
        if let body = body, !body.isEmpty { content.body = body }
        content.sound = .default
        
        let triggerDate = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: false)
        
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        try await UNUserNotificationCenter.current().add(request)
        return identifier
    }

    func scheduleWeekly(
        title: String,
        body: String?,
        weekday: Int,
        hour: Int,
        minute: Int,
        identifier: String = UUID().uuidString
    ) async throws -> String {
        let content = UNMutableNotificationContent()
        content.title = title
        if let body = body, !body.isEmpty { content.body = body }
        content.sound = .default

        var date = DateComponents()
        date.weekday = weekday
        date.hour = hour
        date.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)

        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        try await UNUserNotificationCenter.current().add(request)
        return identifier
    }
    
    func cancel(identifier: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
