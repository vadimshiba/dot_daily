import Foundation
import UserNotifications
#if os(iOS)
import UIKit
#endif
#if os(macOS)
import AppKit
#endif

enum NotificationPermissionStatus {
    case authorized
    case provisional
    case ephemeral
    case denied
    case notDetermined
}

struct NotificationPermissionHelper {
    static func getStatus(completion: @escaping (NotificationPermissionStatus) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let status: NotificationPermissionStatus
            switch settings.authorizationStatus {
            case .authorized: status = .authorized
            case .provisional: status = .provisional
            case .ephemeral: status = .ephemeral
            case .denied: status = .denied
            case .notDetermined: status = .notDetermined
            @unknown default: status = .authorized
            }
            completion(status)
        }
    }

    static func requestAuthorization(completion: @escaping (NotificationPermissionStatus) -> Void) {
        Task { @MainActor in
            await NotificationManager.shared.requestAuthorizationIfNeeded()
            getStatus { status in
                completion(status)
            }
        }
    }

    static func openSystemSettings() {
#if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
#elseif os(macOS)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
            NSWorkspace.shared.open(url)
        }
#endif
    }
}
