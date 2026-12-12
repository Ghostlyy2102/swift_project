
import SwiftUI

private struct ChatDestination: Hashable {
    let id: UUID
    let name: String
}

private struct ProfileDestination: Hashable {
    let user: MatchedUser
}

struct ContactsScreen: View {

    @State private var selectedPhoneContacts: [PhoneContact] = []
    @State private var matchedUsers: [MatchedUser] = []
    @State private var searchResults: [MatchedUser] = []

    @State private var savedContactIDs: Set<UUID> = []
    @State private var addingContactIDs: Set<UUID> = []

    @State private var isSearchingContacts = false
    @State private var isSearchingUsers = false
    @State private var isLoadingContacts = false

    @State private var searchError: String?
    @State private var actionError: String?

    @State private var searchText = ""
    @State private var isSearchPresented = false
    @State private var navigationPath = NavigationPath()
    @State private var savedContacts: [MatchedUser] = []

    private let contactSearchService = ContactSearchService()
    private let contactsService = ContactsService()
    private let chatService = ChatService()

    private var displayedUsers: [MatchedUser] {
        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return searchResults
        }

        var users = savedContacts

        for user in matchedUsers where !users.contains(where: { $0.id == user.id }) {
            users.append(user)
        }

        return users
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                content
            }
            .navigationTitle("Contacts")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: ProfileDestination.self) { destination in
                PublicProfileScreen(user: destination.user) {
                    await openChat(with: destination.user)
                }
            }
            .navigationDestination(for: ChatDestination.self) { destination in
                ChatDetailScreen(
                    chatID: destination.id,
                    chatName: destination.name,
                    isGroup: false
                )
            }
            .searchable(
                text: $searchText,
                isPresented: $isSearchPresented,
                prompt: "Name or phone number"
            )
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink {
                        ContactsPickerScreen { selected in
                            selectedPhoneContacts = selected

                            Task {
                                await searchSelectedContacts()
                            }
                        }
                    } label: {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 17, weight: .medium))
                    }
                }

                ToolbarItem {
                    Button {
                        isSearchPresented = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 17, weight: .medium))
                    }
                }
            }
            .onChange(of: isSearchPresented) { _, newValue in
                if !newValue {
                    searchText = ""
                }
            }
            .task {
                await loadSavedContacts()
            }
            .task(id: searchText) {
                await searchUsers()
            }
            .alert(
                "Something went wrong",
                isPresented: Binding(
                    get: { actionError != nil },
                    set: { if !$0 { actionError = nil } }
                )
            ) {
                Button("OK", role: .cancel) {
                    actionError = nil
                }
            } message: {
                Text(actionError ?? "")
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if isSearchingContacts || isSearchingUsers {
            VStack(spacing: 12) {
                ProgressView()
                    .controlSize(.large)

                Text(
                    isSearchingUsers
                        ? "Searching MAX users..."
                        : "Searching contacts..."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        } else if let searchError {
            ContentUnavailableView(
                "Search failed",
                systemImage: "exclamationmark.triangle",
                description: Text(searchError)
            )

        } else if displayedUsers.isEmpty {
            emptyState

        } else {
            userList
        }
    }

    private var userList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(searchText.isEmpty ? "Your people" : "Search results")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text("\(displayedUsers.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 2)

                ForEach(displayedUsers) { user in
                    MatchedUserRow(
                        user: user,
                        isContact: savedContactIDs.contains(user.id),
                        isAdding: addingContactIDs.contains(user.id),
                        onAdd: {
                            await addContact(user)
                        },
                        onMessage: {
                            await openChat(with: user)
                        },
                        onOpenProfile: {
                            navigationPath.append(ProfileDestination(user: user))
                        }
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ContentUnavailableView.search(text: searchText)
        } else {
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(Color.accentColor.opacity(0.10))
                        .frame(width: 104, height: 104)

                    Image(systemName: "person.2.fill")
                        .font(.system(size: 36, weight: .medium))
                        .foregroundStyle(Color.accentColor)
                }

                VStack(spacing: 7) {
                    Text("No MAX users found")
                        .font(.title3.weight(.semibold))

                    Text(
                        selectedPhoneContacts.isEmpty
                            ? "Select contacts to find people using MAX."
                            : "None of the selected contacts are registered in MAX yet."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 270)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
    }

    @MainActor
    private func loadSavedContacts() async {
        isLoadingContacts = true
        defer { isLoadingContacts = false }

        do {
            savedContacts = try await contactsService.fetchSavedContacts()
            savedContactIDs = Set(savedContacts.map(\.id))
        } catch {
            actionError = error.localizedDescription
        }
    }

    @MainActor
    private func addContact(_ user: MatchedUser) async {
        guard !savedContactIDs.contains(user.id) else { return }

        addingContactIDs.insert(user.id)
        defer { addingContactIDs.remove(user.id) }

        do {
            try await contactsService.addContact(user.id)

            savedContactIDs.insert(user.id)

            if !savedContacts.contains(where: { $0.id == user.id }) {
                savedContacts.append(user)
            }
        } catch {
            actionError = error.localizedDescription
        }
    }

    @MainActor
    private func openChat(with user: MatchedUser) async {
        do {
            let chatID = try await chatService.getOrCreateDirectChat(
                with: user.id
            )

            navigationPath.append(
                ChatDestination(
                    id: chatID,
                    name: user.displayName.isEmpty
                        ? "MAX user"
                        : user.displayName
                )
            )

        } catch {
            actionError = error.localizedDescription
        }
    }

    @MainActor
    private func searchUsers() async {
        let query = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !query.isEmpty else {
            searchResults = []
            searchError = nil
            isSearchingUsers = false
            return
        }

        let containsLetters = query.rangeOfCharacter(
            from: .letters
        ) != nil

        let digitsCount = query.filter(\.isNumber).count

        if containsLetters && query.count < 2 {
            searchResults = []
            isSearchingUsers = false
            return
        }

        if !containsLetters && digitsCount < 5 {
            searchResults = []
            isSearchingUsers = false
            return
        }

        isSearchingUsers = true
        searchError = nil

        do {
            try await Task.sleep(for: .milliseconds(400))
            try Task.checkCancellation()

            let results = try await contactSearchService.search(
                query: query
            )

            try Task.checkCancellation()
            searchResults = results

        } catch is CancellationError {
            return

        } catch {
            searchError = error.localizedDescription
            searchResults = []
        }

        isSearchingUsers = false
    }

    @MainActor
    private func searchSelectedContacts() async {
        isSearchingContacts = true
        searchError = nil

        defer {
            isSearchingContacts = false
        }

        do {
            matchedUsers = try await contactSearchService.searchContacts(
                selectedPhoneContacts
            )
        } catch {
            searchError = error.localizedDescription
        }
    }
}

private struct MatchedUserRow: View {

    let user: MatchedUser
    let isContact: Bool
    let isAdding: Bool

    let onAdd: () async -> Void
    let onMessage: () async -> Void
    let onOpenProfile: () -> Void

    var body: some View {
        HStack(spacing: 12) {

            Button(action: onOpenProfile) {
                HStack(spacing: 12) {
                    avatar

                    VStack(alignment: .leading, spacing: 5) {
                        Text(user.displayName.isEmpty ? "MAX user" : user.displayName)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        Text(
                            user.about.isEmpty
                                ? "MAX user"
                                : user.about
                        )
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Spacer(minLength: 4)

            if !isContact {
                Button {
                    Task {
                        await onAdd()
                    }
                } label: {
                    if isAdding {
                        ProgressView()
                            .frame(width: 64, height: 34)
                    } else {
                        Text("Add")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 64, height: 34)
                    }
                }
                .buttonStyle(.bordered)
                .tint(Color.accentColor)
                .disabled(isAdding)

            } else {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.green)
                    .frame(width: 34, height: 34)
                    .accessibilityLabel("Already added")
            }

            Button {
                Task {
                    await onMessage()
                }
            } label: {
                Image(systemName: "message.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Color.accentColor, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Message \(user.displayName)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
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

            Image(systemName: "person.fill")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color.accentColor)
        }
        .frame(width: 54, height: 54)
    }
}

#Preview {
    ContactsScreen()
}
