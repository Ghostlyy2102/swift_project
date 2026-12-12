//
//  chat_service.swift
//  max_improved
//
//  Created by Stas on 11/18/26.
//


import Foundation
import Supabase
import Auth

private struct NewMessage: Encodable {
    let chatId: UUID
    let senderId: UUID
    let text: String

    enum CodingKeys: String, CodingKey {
        case chatId = "chat_id"
        case senderId = "sender_id"
        case text
    }
}

private struct ChatMemberRecord: Decodable {
    let chatId: UUID
    let lastReadAt: Date?

    enum CodingKeys: String, CodingKey {
        case chatId = "chat_id"
        case lastReadAt = "last_read_at"
    }
}

private struct ChatRecord: Decodable {
    let id: UUID
    let isGroup: Bool
    let user1Id: UUID?
    let user2Id: UUID?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case isGroup = "is_group"
        case user1Id = "user1_id"
        case user2Id = "user2_id"
        case createdAt = "created_at"
    }
}

private struct ChatProfileRecord: Decodable {
    let id: UUID
    let displayName: String
    let avatarPath: String?

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case avatarPath = "avatar_path"
    }
}

struct ChatListItem: Identifiable {
    let id: UUID
    let name: String
    let lastMessage: String
    let lastMessageAt: Date?
    let unreadCount: Int
    let isGroup: Bool
    let initials: String
}

struct ChatService {
    func getOrCreateDirectChat(with userId: UUID) async throws -> UUID {
        let chatId: UUID = try await supabase
            .rpc(
                "get_or_create_direct_chat",
                params: ["p_other_user_id": userId]
            )
            .execute()
            .value

        return chatId
    }

    func fetchChats() async throws -> [ChatListItem] {
        let user = try await supabase.auth.session.user

        let members: [ChatMemberRecord] = try await supabase
            .from("chat_members")
            .select("chat_id, last_read_at")
            .eq("user_id", value: user.id)
            .execute()
            .value

        let chatIDs = Array(Set(members.map { $0.chatId }))

        guard !chatIDs.isEmpty else {
            return []
        }

        let chats: [ChatRecord] = try await supabase
            .from("chats")
            .select("id, is_group, user1_id, user2_id, created_at")
            .in("id", values: chatIDs)
            .execute()
            .value

        guard !chats.isEmpty else {
            return []
        }

        let profileIDs = Set(
            chats.compactMap { chat -> UUID? in
                guard !chat.isGroup else { return nil }

                if chat.user1Id == user.id {
                    return chat.user2Id
                } else {
                    return chat.user1Id
                }
            }
        )

        var profiles: [ChatProfileRecord] = []

        if !profileIDs.isEmpty {
            profiles = try await supabase
                .from("profiles")
                .select("id, display_name, avatar_path")
                .in("id", values: Array(profileIDs))
                .execute()
                .value
        }

        let profilesByID = Dictionary(
            uniqueKeysWithValues: profiles.map { ($0.id, $0) }
        )
        
        let messages: [Message] = try await supabase
            .from("messages")
            .select()
            .in("chat_id", values: chatIDs)
            .order("created_at", ascending: false)
            .limit(500)
            .execute()
            .value

        let messagesByChat = Dictionary(
            grouping: messages,
            by: { $0.chatId }
        )

        let membersByChat = Dictionary(
            uniqueKeysWithValues: members.map { ($0.chatId, $0) }
        )

        let result = chats.map { chat -> ChatListItem in

            let otherUserID: UUID? = {
                guard !chat.isGroup else { return nil }

                if chat.user1Id == user.id {
                    return chat.user2Id
                } else {
                    return chat.user1Id
                }
            }()

            let profile = otherUserID.flatMap {
                profilesByID[$0]
            }

            let name: String

            if chat.isGroup {
                name = "Group chat"
            } else {
                let displayName = profile?.displayName
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                name = displayName.isEmpty ? "Unknown user" : displayName
            }

            let chatMessages = messagesByChat[chat.id] ?? []
            let lastMessage = chatMessages.first

            let lastReadAt = membersByChat[chat.id]?.lastReadAt

            let unreadCount = chatMessages.filter { message in
                guard message.senderId != user.id else {
                    return false
                }

                guard let lastReadAt else {
                    return true
                }

                return message.createdAt > lastReadAt
            }.count

            let initials = name
                .split(separator: " ")
                .prefix(2)
                .compactMap { $0.first }
                .map { String($0) }
                .joined()
                .uppercased()

            return ChatListItem(
                id: chat.id,
                name: name,
                lastMessage: lastMessage?.text ?? "No messages yet",
                lastMessageAt: lastMessage?.createdAt,
                unreadCount: unreadCount,
                isGroup: chat.isGroup,
                initials: initials.isEmpty ? "?" : initials
            )
        }

        return result.sorted {
            ($0.lastMessageAt ?? .distantPast) >
            ($1.lastMessageAt ?? .distantPast)
        }
    }

    func fetchMessages(chatId: UUID) async throws -> [Message] {
        let messages: [Message] = try await supabase
            .from("messages")
            .select()
            .eq("chat_id", value: chatId)
            .order("created_at", ascending: true)
            .execute()
            .value

        return messages
    }
    
    func markChatAsRead(chatId: UUID) async throws {
        try await supabase
            .rpc(
                "mark_chat_as_read",
                params: ["p_chat_id": chatId]
            )
            .execute()
    }

    func sendMessage(chatId: UUID, text: String) async throws -> Message {
        let user = try await supabase.auth.session.user

        let newMessage = NewMessage(
            chatId: chatId,
            senderId: user.id,
            text: text
        )

        let message: Message = try await supabase
            .from("messages")
            .insert(newMessage)
            .select()
            .single()
            .execute()
            .value

        return message
    }
}
