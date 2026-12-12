
import SwiftUI
import Supabase
import Auth

struct ChatDetailScreen: View {
    let chatID: UUID
    let chatName: String
    let isGroup: Bool

    @State private var messages: [Message] = []
    @State private var messageText = ""

    @State private var currentUserID: UUID?
    @State private var isLoading = true
    @State private var isSending = false
    @State private var errorMessage: String?

    private let chatService = ChatService()

    var body: some View {
        ScrollViewReader { proxy in
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                Group {
                    if isLoading {
                        ProgressView("Loading messages...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                    } else if let errorMessage, messages.isEmpty {
                        ContentUnavailableView(
                            "Couldn't load messages",
                            systemImage: "exclamationmark.triangle",
                            description: Text(errorMessage)
                        )

                    } else {
                        messageList(proxy: proxy)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                messageComposer
            }
            .toolbar(.hidden, for: .tabBar)
            .navigationTitle(chatName)
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await loadMessages()
            }
            .alert(
                "Something went wrong",
                isPresented: Binding(
                    get: { errorMessage != nil && !messages.isEmpty },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func messageList(proxy: ScrollViewProxy) -> some View {
        ScrollView {
            LazyVStack(spacing: 15) {
                ForEach(Array(messages.enumerated()), id: \.element.id) { index, message in

                    if index == 0 ||
                        !Calendar.current.isDate(
                            message.createdAt,
                            inSameDayAs: messages[index - 1].createdAt
                        ) {
                        DateSeparator(date: message.createdAt)
                    }

                    MessageBubble(
                        message: message,
                        isMine: message.senderId == currentUserID,
                        senderName: nil
                    )
                    .id(message.id)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 18)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: messages.count) { _, _ in
            scrollToLastMessage(proxy)
        }
        .onAppear {
            scrollToLastMessage(proxy)
        }
    }

    private func scrollToLastMessage(_ proxy: ScrollViewProxy) {
        guard let lastMessage = messages.last else { return }

        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.25)) {
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }

    private var messageComposer: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Message...", text: $messageText, axis: .vertical)
                .lineLimit(1...5)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .font(.system(size: 15))
                .submitLabel(.send)
                .onSubmit {
                    Task {
                        await sendMessage()
                    }
                }

            Button {
                Task {
                    await sendMessage()
                }
            } label: {
                Group {
                    if isSending {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 17, weight: .bold))
                    }
                }
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(
                    canSendMessage ? Color.accentColor : Color.secondary.opacity(0.35),
                    in: Circle()
                )
            }
            .disabled(!canSendMessage || isSending)
        }
        .padding(8)
        .background {
            RoundedRectangle(cornerRadius: 27)
                .fill(.regularMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 27)
                        .strokeBorder(
                            Color.primary.opacity(0.07),
                            lineWidth: 1
                        )
                }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(.ultraThinMaterial)
    }

    private var canSendMessage: Bool {
        !messageText.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    @MainActor
    private func loadMessages() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let user = try await supabase.auth.session.user
            currentUserID = user.id

            messages = try await chatService.fetchMessages(
                chatId: chatID
            )

            try await chatService.markChatAsRead(chatId: chatID)

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func sendMessage() async {
        let text = messageText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !text.isEmpty, !isSending else { return }

        isSending = true
        defer { isSending = false }

        do {
            let message = try await chatService.sendMessage(
                chatId: chatID,
                text: text
            )

            messages.append(message)
            messageText = ""

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct MessageBubble: View {
    let message: Message
    let isMine: Bool
    let senderName: String?

    var body: some View {
        HStack {
            if isMine {
                Spacer(minLength: 55)
            }

            VStack(alignment: .leading, spacing: 5) {
                if let senderName, !isMine {
                    Text(senderName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tint)
                }

                Text(message.text)
                    .font(.system(size: 15))
                    .foregroundStyle(isMine ? .white : .primary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack {
                    Spacer(minLength: 15)

                    Text(
                        message.createdAt.formatted(
                            date: .omitted,
                            time: .shortened
                        )
                    )
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(
                        isMine
                        ? .white.opacity(0.7)
                        : .secondary
                    )
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
            .background {
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        isMine
                        ? Color.accentColor
                        : Color(uiColor: .secondarySystemGroupedBackground)
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(
                        isMine
                        ? Color.clear
                        : Color.primary.opacity(0.045),
                        lineWidth: 1
                    )
            }
            .frame(maxWidth: 285, alignment: isMine ? .trailing : .leading)

            if !isMine {
                Spacer(minLength: 55)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct DateSeparator: View {
    let date: Date

    private var title: String {
        if Calendar.current.isDateInToday(date) {
            return "Today"
        } else if Calendar.current.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            return date.formatted(date: .abbreviated, time: .omitted)
        }
    }

    var body: some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                Color(uiColor: .tertiarySystemGroupedBackground),
                in: Capsule()
            )
            .padding(.vertical, 5)
    }
}
