
import SwiftUI

struct ChatsScreen: View {

    @State private var chats: [ChatListItem] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let chatService = ChatService()

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                Group {
                    if isLoading && chats.isEmpty {
                        loadingView

                    } else if let errorMessage, chats.isEmpty {
                        errorView(errorMessage)

                    } else if chats.isEmpty {
                        emptyView

                    } else {
                        chatList
                    }
                }
            }
            .navigationTitle("Chats")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadChats()
            }
            .refreshable {
                await loadChats()
            }
        }
    }

    private var loadingView: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)

            Text("Loading chats...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ message: String) -> some View {
        ContentUnavailableView(
            "Couldn't load chats",
            systemImage: "exclamationmark.triangle",
            description: Text(message)
        )
    }

    private var emptyView: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.10))
                    .frame(width: 104, height: 104)

                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 38, weight: .medium))
                    .foregroundStyle(Color.accentColor)
            }

            VStack(spacing: 7) {
                Text("No chats yet")
                    .font(.title3.weight(.semibold))

                Text("Start a conversation with someone from your contacts.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 260)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var chatList: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(chats) { chat in
                    NavigationLink {
                        ChatDetailScreen(
                            chatID: chat.id,
                            chatName: chat.name,
                            isGroup: chat.isGroup
                        )
                        .onDisappear {
                            Task {
                                await loadChats()
                            }
                        }
                    } label: {
                        ChatRow(chat: chat)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
    }

    @MainActor
    private func loadChats() async {
        do {
            errorMessage = nil
            chats = try await chatService.fetchChats()
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}

private struct ChatRow: View {

    let chat: ChatListItem

    var body: some View {
        HStack(spacing: 13) {

            avatar

            VStack(alignment: .leading, spacing: 7) {

                HStack(spacing: 8) {
                    Text(chat.name)
                        .font(.system(size: 16, weight: chat.unreadCount > 0 ? .bold : .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if let date = chat.lastMessageAt {
                        Text(date, style: .time)
                            .font(.system(size: 12, weight: chat.unreadCount > 0 ? .medium : .regular))
                            .foregroundStyle(chat.unreadCount > 0 ? Color.accentColor : .secondary)
                    }
                }

                HStack(spacing: 8) {
                    Text(chat.lastMessage.isEmpty ? "No messages yet" : chat.lastMessage)
                        .font(.system(size: 14, weight: chat.unreadCount > 0 ? .medium : .regular))
                        .foregroundStyle(chat.unreadCount > 0 ? .primary : .secondary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if chat.unreadCount > 0 {
                        Text(chat.unreadCount > 99 ? "99+" : "\(chat.unreadCount)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, chat.unreadCount > 9 ? 6 : 0)
                            .frame(minWidth: 21, minHeight: 21)
                            .background(Color.accentColor, in: Capsule())
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        }
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var avatar: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.accentColor.opacity(0.20),
                            Color.accentColor.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 54, height: 54)

            if chat.isGroup {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            } else {
                Text(chat.initials)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.accentColor)
                    .lineLimit(1)
            }
        }
    }
}
