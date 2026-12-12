//
//  profile_service.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//


import Foundation
import Supabase

struct ProfileService {

    func fetchProfile() async throws -> Profile {
        let user = try await supabase.auth.session.user

        let profile: Profile = try await supabase
            .from("profiles")
            .select()
            .eq("id", value: user.id)
            .single()
            .execute()
            .value

        return profile
    }

    func updateProfile(
        displayName: String,
        about: String,
        avatarPath: String?
    ) async throws {
        let user = try await supabase.auth.session.user

        let update = ProfileUpdate(
            displayName: displayName,
            about: about,
            avatarPath: avatarPath
        )

        try await supabase
            .from("profiles")
            .update(update)
            .eq("id", value: user.id)
            .execute()
    }

    func uploadAvatar(_ imageData: Data) async throws -> String {
        let user = try await supabase.auth.session.user

        let path = "\(user.id.uuidString)/\(UUID().uuidString).jpg"

        try await supabase.storage
            .from("avatars")
            .upload(
                path,
                data: imageData,
                options: FileOptions(contentType: "image/jpeg")
            )

        return path
    }

    func downloadAvatar(path: String) async throws -> Data {
        try await supabase.storage
            .from("avatars")
            .download(path: path)
    }

    func deleteAvatar(path: String) async throws {
        try await supabase.storage
            .from("avatars")
            .remove(paths: [path])
    }
}

private struct ProfileUpdate: Encodable {
    let displayName: String
    let about: String
    let avatarPath: String?

    enum CodingKeys: String, CodingKey {
        case displayName = "display_name"
        case about
        case avatarPath = "avatar_path"
    }
}
