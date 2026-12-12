//
//  settings_screen.swift
//  max_improved
//
//  Created by Stas on 11/17/26.
//


import SwiftUI
import Supabase

struct SettingsScreen: View {
    @State private var profile: Profile?
    @State private var userEmail = ""
    @State private var avatarData: Data?

    private let profileService = ProfileService()

    @AppStorage("appAppearance")
    private var appearance = AppAppearance.system.rawValue

    @State private var showAppearanceDialog = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        ProfileScreen()
                    } label: {
                        HStack(spacing: 16) {
                            Group {
                                if let avatarData,
                                   let image = UIImage(data: avatarData) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    Image(systemName: "person.crop.circle.fill")
                                        .resizable()
                                        .foregroundStyle(.tint)
                                }
                            }
                            .frame(width: 56, height: 56)
                            .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 3) {
                                Text(
                                    profile?.displayName.isEmpty == false
                                    ? profile?.displayName ?? "Your profile"
                                    : "Your profile"
                                )
                                .font(.headline)

                                Text(userEmail)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Your privacy") {
                    NavigationLink {
                        PrivacyScreen()
                    } label: {
                        Label("Privacy", systemImage: "lock.shield")
                    }
                }

                Section("Notifications") {
                    NavigationLink {
                        NotificationsScreen()
                    } label: {
                        Label("Notifications", systemImage: "bell")
                    }
                }

                Section("Appearance") {
                    Button {
                        showAppearanceDialog = true
                    } label: {
                        HStack {
                            Label("Appearance", systemImage: "paintbrush")

                            Spacer()

                            Text(
                                AppAppearance(rawValue: appearance)?.title ?? "System"
                            )
                            .foregroundStyle(.secondary)
                        }
                    }
                    .confirmationDialog(
                        "Appearance",
                        isPresented: $showAppearanceDialog,
                        titleVisibility: .visible
                    ) {
                        ForEach(AppAppearance.allCases) { item in
                            Button(item.title) {
                                appearance = item.rawValue
                            }
                        }

                        Button("Cancel", role: .cancel) {}
                    }
                }

                Section("Storage") {
                    NavigationLink {
                        StorageScreen()
                    } label: {
                        Label("Storage & Data", systemImage: "externaldrive")
                    }
                }

                Section("About app") {
                    NavigationLink {
                        HelpAboutScreen()
                    } label: {
                        Label("Help & About", systemImage: "questionmark.circle")
                    }
                }

                Section {
                    Button(role: .destructive) {
                        Task {
                            try? await supabase.auth.signOut()
                        }
                    } label: {
                        Text("Sign out")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle("Settings")
        }
        .task {
            await loadProfile()
        }
    }

    @MainActor
    private func loadProfile() async {
        do {
            let loadedProfile = try await profileService.fetchProfile()
            profile = loadedProfile

            let user = try await supabase.auth.session.user
            userEmail = user.email ?? ""

            if let path = loadedProfile.avatarPath {
                avatarData = try? await profileService.downloadAvatar(path: path)
            } else {
                avatarData = nil
            }

        } catch {
            print("Failed to load profile: \(error.localizedDescription)")
        }
    }
}

#Preview {
    SettingsScreen()
}

