//
//  message.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//

import Foundation

struct Message: Identifiable, Codable, Hashable {
    let id: UUID
    let chatId: UUID
    let senderId: UUID
    let text: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case chatId = "chat_id"
        case senderId = "sender_id"
        case text
        case createdAt = "created_at"
    }
}
