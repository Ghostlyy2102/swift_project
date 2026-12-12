//
//  public_profile_screen.swift
//  max_improved
//

import SwiftUI
import UIKit

struct PublicProfileScreen: View {
    let user: MatchedUser
    let onMessage: () async -> Void

    @State private var avatarImage: UIImage?
    @State private var isLoadingAvatar = false
    @State private var isOpeningChat = false

    private let profileService = ProfileService()

    private var displayName: String {
        let value = user.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "MAX user" : value
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                avatar
                    .frame(width: 116, height: 116)
                    .clipShape(Circle())
                    .padding(.top, 32)

                VStack(spacing: 8) {
                    Text(displayName)
                        .font(.title2.weight(.semibold))
                        .multilineTextAlignment(.center)

                    if !user.about.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(user.about)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal)

                Button {
                    Task {
                        isOpeningChat = true
                        await onMessage()
                        isOpeningChat = false
                    }
                } label: {
                    HStack(spacing: 8) {
                        if isOpeningChat {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "message.fill")
                        }

                        Text("Message")
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
                }
                .disabled(isOpeningChat)
                .padding(.horizontal, 24)

                Spacer(minLength: 20)
            }
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: user.avatarPath) {
            await loadAvatar()
        }
    }

    @ViewBuilder
    private var avatar: some View {
        if let avatarImage {
            Image(uiImage: avatarImage)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.12))

                if isLoadingAvatar {
                    ProgressView()
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }

    @MainActor
    private func loadAvatar() async {
        guard let path = user.avatarPath, !path.isEmpty else {
            avatarImage = nil
            return
        }

        isLoadingAvatar = true
        defer { isLoadingAvatar = false }

        do {
            let data = try await profileService.downloadAvatar(path: path)
            avatarImage = UIImage(data: data)
        } catch {
            // Аватар необязателен: профиль остаётся доступен и без него.
            avatarImage = nil
        }
    }
}

#Preview {
    NavigationStack {
        PublicProfileScreen(
            user: MatchedUser(
                id: UUID(),
                displayName: "Alex",
                about: "Hello!",
                avatarPath: nil
            ),
            onMessage: {}
        )
    }
}
