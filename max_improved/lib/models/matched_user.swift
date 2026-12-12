//
//  matched_user.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//


import Foundation

struct MatchedUser: Codable, Identifiable, Hashable {
    let id: UUID
    let displayName: String
    let about: String
    let avatarPath: String?

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case about
        case avatarPath = "avatar_path"
    }
}
