//
//  notification_service.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import UserNotifications

struct NotificationService {

    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()

        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true

        case .notDetermined:
            do {
                return try await center.requestAuthorization(
                    options: [.alert, .sound, .badge]
                )
            } catch {
                return false
            }

        case .denied:
            return false

        @unknown default:
            return false
        }
    }
    
    static func scheduleMessageNotification(
        sender: String,
        message: String
    ) {
        let defaults = UserDefaults.standard

        guard defaults.object(forKey: "pushNotificationsEnabled") as? Bool ?? false else {
            return
        }

        let showPreview = defaults.object(
            forKey: "messagePreviewsEnabled"
        ) as? Bool ?? true

        let soundEnabled = defaults.object(
            forKey: "notificationSoundEnabled"
        ) as? Bool ?? true

        let content = UNMutableNotificationContent()
        content.title = sender
        content.body = showPreview ? message : "You have a new message"
        content.sound = soundEnabled ? .default : nil

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: 1,
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }
}
