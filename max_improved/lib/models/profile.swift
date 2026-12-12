//
//  profile.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//

import Foundation

struct Profile: Codable, Identifiable {
    let id: UUID
    var displayName: String
    var about: String
    var avatarPath: String?

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case about
        case avatarPath = "avatar_path"
    }
}

