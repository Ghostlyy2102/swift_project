//
//  user_settings_screen.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//

import Foundation

struct UserSettings: Codable {
    let userId: UUID

    var privacyLastSeen: String
    var privacyOnlineStatus: String
    var privacyProfilePhoto: String
    var privacyReadReceipts: Bool

    var pushNotificationsEnabled: Bool
    var notificationSoundEnabled: Bool
    var messagePreviewsEnabled: Bool
    var inAppHapticsEnabled: Bool

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"

        case privacyLastSeen = "privacy_last_seen"
        case privacyOnlineStatus = "privacy_online_status"
        case privacyProfilePhoto = "privacy_profile_photo"
        case privacyReadReceipts = "privacy_read_receipts"

        case pushNotificationsEnabled = "push_notifications_enabled"
        case notificationSoundEnabled = "notification_sound_enabled"
        case messagePreviewsEnabled = "message_previews_enabled"
        case inAppHapticsEnabled = "in_app_haptics_enabled"
    }
}
