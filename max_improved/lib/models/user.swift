//
//  user.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//

import Foundation

struct User: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var email: String
    var about: String
    var avatarData: Data?

    init(
        id: UUID = UUID(),
        name: String,
        email: String,
        about: String = "",
        avatarData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.about = about
        self.avatarData = avatarData
    }
}
