//
//  chat.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import Foundation

enum ChatType: String, Codable {
    case personal
    case group
}

struct Chat: Identifiable, Codable, Hashable {
    let id: UUID
    var type: ChatType
    var name: String?
    var lastMessage: String?
    var lastMessageDate: Date?
    var unreadCount: Int

    init(
        id: UUID = UUID(),
        type: ChatType,
        name: String? = nil,
        lastMessage: String? = nil,
        lastMessageDate: Date? = nil,
        unreadCount: Int = 0
    ) {
        self.id = id
        self.type = type
        self.name = name
        self.lastMessage = lastMessage
        self.lastMessageDate = lastMessageDate
        self.unreadCount = unreadCount
    }
}
