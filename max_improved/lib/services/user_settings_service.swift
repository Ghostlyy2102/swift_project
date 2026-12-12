//
//  user_settings_service.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//

import Foundation
import Supabase

struct UserSettingsService {

    func fetchSettings() async throws -> UserSettings {
        let user = try await supabase.auth.session.user

        let settings: UserSettings = try await supabase
            .from("user_settings")
            .select()
            .eq("user_id", value: user.id)
            .single()
            .execute()
            .value

        return settings
    }

    func updateSettings(_ settings: UserSettings) async throws {
        try await supabase
            .from("user_settings")
            .update(settings)
            .eq("user_id", value: settings.userId)
            .execute()
    }
}
