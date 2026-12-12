//
//  phone_service.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//


import Foundation
import Supabase

private struct UserPhone: Codable {
    let userId: UUID
    let phone: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case phone
    }
}

struct PhoneService {

    func fetchPhone() async throws -> String {
        let user = try await supabase.auth.session.user

        let phones: [UserPhone] = try await supabase
            .from("user_phones")
            .select()
            .eq("user_id", value: user.id)
            .execute()
            .value

        return phones.first?.phone ?? ""
    }

    func savePhone(_ phone: String) async throws {
        let user = try await supabase.auth.session.user

        if phone.isEmpty {
            try await supabase
                .from("user_phones")
                .delete()
                .eq("user_id", value: user.id)
                .execute()

            return
        }

        let record = UserPhone(
            userId: user.id,
            phone: phone
        )

        let existingPhone = try await fetchPhone()

        if existingPhone.isEmpty {
            try await supabase
                .from("user_phones")
                .insert(record)
                .execute()
        } else {
            try await supabase
                .from("user_phones")
                .update(record)
                .eq("user_id", value: user.id)
                .execute()
        }
    }
}
